/* Offline socketpair driver. Never call webd_main or maintenance/device APIs.
 * Receive/framing, routing, expiry and ownership all belong to webd.c. */
#include "../hooks/webd/webd.c"
#include <assert.h>

/* reqlog normally reads CONF: redirect that read, never touch host /data. */
FILE *__real_fopen(const char *, const char *);
FILE *__wrap_fopen(const char *path, const char *mode) {
    if (!strcmp(path, CONF)) path = RUNLOGDIR "/synthetic-missing-config";
    assert(strncmp(path, "/data/", 6) != 0);
    return __real_fopen(path, mode);
}

static size_t max_alloc, max_buffer, calloc_calls, heap_requested;
void *__real_malloc(size_t);
void *__real_calloc(size_t, size_t);
void *__real_realloc(void *, size_t);
void *__wrap_malloc(size_t n) {
    heap_requested += n;
    if (n > max_alloc) max_alloc = n;
    return __real_malloc(n);
}
void *__wrap_calloc(size_t n, size_t s) {
    ++calloc_calls;
    if (n && s > SIZE_MAX / n) return NULL;
    heap_requested += n*s;
    if (n*s > max_alloc) max_alloc = n*s;
    return __real_calloc(n, s);
}
void *__wrap_realloc(void *p, size_t n) {
    heap_requested += n;
    if (n > max_alloc) max_alloc = n;
    return __real_realloc(p, n);
}
static int pair_open(int slot) {
    int fds[2];
    assert(conns[slot].fd == -1);
    assert(socketpair(AF_UNIX, SOCK_STREAM, 0, fds) == 0);
    conn_reset(&conns[slot]);
    conns[slot].fd = fds[0];
    conns[slot].last_act = time(NULL);
    strcpy(conns[slot].cip, "127.0.0.1");
    return fds[1];
}
static void step(int slot) {
    conn_t *c = &conns[slot];
    fd_set rf;
    struct timeval tv = {2, 0};
    assert(c->fd >= 0);
    FD_ZERO(&rf); FD_SET(c->fd, &rf);
    assert(select(c->fd+1, &rf, NULL, NULL, &tv) == 1);
    conn_receive_ready(c);
    if (c->bufcap > max_buffer) max_buffer = c->bufcap;
    assert(c->bufcap <= MAXHDR);
    assert(max_alloc <= MAXHDR + 1);
    assert(ota_stream_storage() <= 8192);
}
static void put(int fd, const void *p, size_t n) {
    const char *b = p;
    while (n) {
        ssize_t r = write(fd, b, n);
        assert(r > 0); b += r; n -= (size_t)r;
    }
}
static int header(char *buf, size_t size, size_t length, const char *cookie) {
    int n = snprintf(buf, size,
        "POST /api/upgrade/verify HTTP/1.1\r\nHost: speaker\r\n"
        "Cookie: webd=%s\r\nOrigin: http://speaker\r\n"
        "X-LX06-Upgrade: verify-v1\r\nContent-Type: application/octet-stream\r\n"
        "Content-Length: %lu\r\n\r\n", cookie, (unsigned long)length);
    assert(n > 0 && (size_t)n < size);
    return n;
}
static void finish_body(FILE *f, int client, int slot) {
    char buf[4096]; size_t n;
    while ((n = fread(buf, 1, sizeof(buf), f)) != 0) {
        put(client, buf, n); step(slot);
    }
    assert(!ferror(f));
    assert(conns[slot].fd == -1 && ota_active == NULL);
}
static void response(int fd, int expected, int emit) {
    char buf[4096], first[64]; size_t n = 0; ssize_t r;
    while ((r = read(fd, buf+n, sizeof(buf)-1-n)) > 0) {
        n += (size_t)r; assert(n < sizeof(buf)-1);
    }
    assert(r == 0); buf[n] = 0;
    snprintf(first, sizeof(first), "HTTP/1.1 %d ", expected);
    assert(strncmp(buf, first, strlen(first)) == 0);
    if (emit) assert(fwrite(buf, 1, n, stdout) == n);
    close(fd);
}
int main(int argc, char **argv) {
    char buf[4096]; FILE *f; long length; int client, n;
    assert(argc == 3);
    assert(!strcmp(argv[1], "combined") || !strcmp(argv[1], "split") ||
           !strcmp(argv[1], "idle") || !strcmp(argv[1], "disconnect") ||
           !strcmp(argv[1], "concurrent") || !strcmp(argv[1], "revoke") ||
           !strcmp(argv[1], "auth") || !strcmp(argv[1], "long-header"));
    signal(SIGPIPE, SIG_IGN);
    alarm(60);
    /* 与 webd.c main 同款初始化：静态数组零初始化 fd=0，须显式置 -1，
     * 否则 conn_reset 会 close(ota_fd=0) 把 stdin 关掉。 */
    for (int i=0; i<MAXCONN; ++i) { conns[i].fd = conns[i].ota_fd = conns[i].ota_lock_fd = -1; }
    http_budget_init();
    f = fopen(argv[2], "rb"); assert(f);
    assert(fseek(f, 0, SEEK_END) == 0); length = ftell(f); rewind(f);
    assert(length > 4096);
    client = pair_open(0);
    n = header(buf, sizeof(buf), (size_t)length, "test-session");
    if (!strcmp(argv[1], "split")) {
        /* Every header byte, including CRLFCRLF, crosses a read boundary. */
        for (int j=0; j<n; ++j) {
            put(client, buf+j, 1); step(0);
            assert(conns[0].fd >= 0);
            if (j < n-1) assert(!conns[0].have_head && !conns[0].ota);
        }
        assert(conns[0].ota && conns[0].ota_received == 0);
    } else if (!strcmp(argv[1], "long-header")) {
        /* Grow a legal header past both 4K and 8K without dropping bytes. */
        char big[MAXHDR];
        memcpy(big, buf, (size_t)n-2);
        memcpy(big+n-2, "X-Padding: ", 11);
        memset(big+n+9, 'x', 10000);
        memcpy(big+n+10009, "\r\n\r\n", 4);
        size_t total = (size_t)n+10013, sent = 0;
        while (sent < total) {
            size_t chunk = total-sent > 1024 ? 1024 : total-sent;
            put(client, big+sent, chunk); step(0); sent += chunk;
        }
        assert(conns[0].ota && conns[0].ota_received == 0);
        assert(conns[0].bufcap == MAXHDR);
    } else {
        /* One write followed by one production read consumes body bytes too. */
        assert(fread(buf+n, 1, 256, f) == 256);
        put(client, buf, (size_t)n+256); step(0);
        assert(conns[0].ota && conns[0].ota_received == 256);
    }
    if (!strcmp(argv[1], "auth") || !strcmp(argv[1], "concurrent")) {
        int second = pair_open(1);
        size_t before = calloc_calls;
        n = header(buf, sizeof(buf), 40UL*1024*1024, "wrong-session");
        put(second, buf, (size_t)n); step(1); response(second, 401, 0);
        assert(calloc_calls == before);
        assert(ota_active == &conns[0] && conns[0].ota);
        second = pair_open(1);
        n = header(buf, sizeof(buf), (size_t)length, "test-session");
        put(second, buf, (size_t)n); step(1); response(second, 409, 0);
        assert(calloc_calls == before);
        assert(ota_active == &conns[0] && conns[0].ota);
    }
    if (!strcmp(argv[1], "concurrent")) {
        int ordinary = pair_open(2);
        const char health[] = "GET /api/health HTTP/1.1\r\nHost: speaker\r\nContent-Length: 5000\r\n\r\n";
        put(ordinary, health, sizeof(health)-1); step(2);
        assert(conns[2].have_head && conns[2].fd >= 0);
        memset(buf, 'b', sizeof(buf));
        put(ordinary, buf, 3000); step(2);
        assert(conns[2].fd >= 0 && ota_active == &conns[0]);
        put(ordinary, buf, 2000); step(2); response(ordinary, 200, 0);
        assert(ota_active == &conns[0]);
    }
    if (!strcmp(argv[1], "disconnect")) {
        close(client); step(0); /* Real socket EOF, not direct conn_close. */
        assert(conns[0].fd == -1 && !conns[0].buf && !ota_active);
        rewind(f); client = pair_open(0);
        n = header(buf, sizeof(buf), (size_t)length, "test-session");
        put(client, buf, (size_t)n); step(0);
        assert(ota_active == &conns[0]);
    }
    if (!strcmp(argv[1], "revoke")) {
        int logout = pair_open(1);
        const char request[] = "POST /api/logout HTTP/1.1\r\nHost: speaker\r\nCookie: webd=test-session\r\nContent-Length: 0\r\n\r\n";
        put(logout, request, sizeof(request)-1); step(1); response(logout, 200, 0);
        assert(ota_active == &conns[0]);
        finish_body(f, client, 0); response(client, 401, 0);
        client = pair_open(0);
        n = header(buf, sizeof(buf), (size_t)length, "test-session");
        put(client, buf, (size_t)n); step(0); response(client, 401, 0);
        assert(!ota_active);
        /* Only the nominated synthetic session fixture is restored. */
        FILE *session = fopen(SESSFILE, "w"); assert(session);
        assert(fputs("test-session\n", session) >= 0); assert(fclose(session) == 0);
        rewind(f); client = pair_open(0);
        put(client, buf, (size_t)n); step(0);
        assert(ota_active == &conns[0]);
    }
    if (!strcmp(argv[1], "idle")) {
        int ordinary = pair_open(1);
        long now = time(NULL);
        conns[0].last_act = now - CONN_IDLE_TIMEOUT;
        conns[1].last_act = now;
        conn_expire_idle(now);
        assert(conns[0].ota && ota_active == &conns[0]);
        assert(fread(buf, 1, 16, f) == 16);
        put(client, buf, 16); step(0);
        assert(conns[0].last_act >= now); /* real body progress refreshes idle */
        conn_expire_idle(now + 1);
        assert(ota_active == &conns[0]);
        now = conns[0].last_act + CONN_IDLE_TIMEOUT;
        conns[1].last_act = now;
        conn_expire_idle(now);
        assert(ota_active == &conns[0]);
        conn_expire_idle(now + 1);
        assert(conns[0].fd == -1 && !conns[0].buf && !ota_active);
        assert(conns[1].fd >= 0);
        assert(read(client, buf, sizeof(buf)) == 0); close(client);
        conn_close(&conns[1]); close(ordinary);
        rewind(f); client = pair_open(0);
        n = header(buf, sizeof(buf), (size_t)length, "test-session");
        put(client, buf, (size_t)n); step(0);
        assert(ota_active == &conns[0]);
    }
    finish_body(f, client, 0);
    response(client, 200, 1);
    fclose(f);
    fprintf(stderr, "METRICS max_alloc=%lu max_buffer=%lu stream=%lu heap_requested=%lu\n",
        (unsigned long)max_alloc, (unsigned long)max_buffer,
        (unsigned long)ota_stream_storage(), (unsigned long)heap_requested);
    return 0;
}
