/* Local loopback only. Never call webd_main or real maintenance/audio functions.
 * The included production listen/accept/select step owns ALL HTTP scheduling.
 * Callbacks attest dispatch ordering/cadence only, not device side effects. */
#ifndef OTA_TCP_SOURCE
#define OTA_TCP_SOURCE "../hooks/webd/webd.c"
#endif
#include OTA_TCP_SOURCE
#include <assert.h>
#ifdef NDEBUG
#error "OTA TCP acceptance requires assertions"
#endif

/* glibc redirects these symbols for 32-bit time64/large-file builds. */
#if defined(__USE_TIME_BITS64) && __TIMESIZE == 32
#define __real_select __real___select64
#define __wrap_select __wrap___select64
#endif
#ifdef __USE_FILE_OFFSET64
#define __real_fopen __real_fopen64
#define __wrap_fopen __wrap_fopen64
#define __real_open __real_open64
#define __wrap_open __wrap_open64
#endif

static int lfd, server_port, inject_bad_fd = -1, last_select_result;
static unsigned audio, watchdog, sweep, reap, steps, ready, interrupted, select_errors;
static unsigned socket_reads, reset_reads, path_checks, config_redirects;
static unsigned long idle_ms, busy_ms;
static int64_t audio_last, audio_gap, reap_last, reap_gap;
static time_t maintenance_last;
static volatile sig_atomic_t signals_seen;

/* Only fixture paths and the read-only memory-budget input are reachable.
 * CONF is remapped BEFORE it can be opened; no real /data config is read. */
static const char *safe_path(const char *p) {
    ++path_checks;
    if (!strcmp(p, CONF)) {
        ++config_redirects; p = RUNLOGDIR "/synthetic-missing-config";
    }
    assert((!strncmp(p, RUNLOGDIR "/", strlen(RUNLOGDIR)+1)) ||
           !strcmp(p, "/proc/meminfo"));
    return p;
}
FILE *__real_fopen(const char *, const char *);
FILE *__wrap_fopen(const char *p, const char *m) {
    p = safe_path(p);
    if (!strcmp(p, "/proc/meminfo")) assert(!strcmp(m, "r"));
    return __real_fopen(p, m);
}
int __real_open(const char *, int, ...);
int __wrap_open(const char *p, int flags, ...) {
    mode_t mode = 0;
    if (flags & O_CREAT) {
        va_list ap; va_start(ap, flags); mode = (mode_t)va_arg(ap, int); va_end(ap);
    }
    p = safe_path(p);
    if (!strcmp(p, "/proc/meminfo")) assert((flags & O_ACCMODE) == O_RDONLY);
    return __real_open(p, flags, mode);
}
int __real_bind(int, const struct sockaddr *, socklen_t);
int __wrap_bind(int fd, const struct sockaddr *sa, socklen_t n) {
    const struct sockaddr_in *s = (const struct sockaddr_in *)sa;
    assert(n == sizeof(*s) && s->sin_family == AF_INET);
    assert(s->sin_addr.s_addr == htonl(INADDR_LOOPBACK) && s->sin_port == 0);
    return __real_bind(fd, sa, n);
}
int __real_connect(int, const struct sockaddr *, socklen_t);
int __wrap_connect(int fd, const struct sockaddr *sa, socklen_t n) {
    const struct sockaddr_in *s = (const struct sockaddr_in *)sa;
    assert(n == sizeof(*s) && s->sin_family == AF_INET);
    assert(s->sin_addr.s_addr == htonl(INADDR_LOOPBACK));
    assert(server_port > 0 && s->sin_port == htons(server_port));
    return __real_connect(fd, sa, n);
}
int __real_select(int, fd_set *, fd_set *, fd_set *, struct timeval *);
int __wrap_select(int n, fd_set *r, fd_set *w, fd_set *e, struct timeval *tv) {
    if (inject_bad_fd >= 0) {
        FD_SET(inject_bad_fd, r);
        if (n <= inject_bad_fd) n = inject_bad_fd+1;
        inject_bad_fd = -1;
    }
    int rc = __real_select(n, r, w, e, tv), saved = errno;
    last_select_result = rc;
    if (rc > 0) ++ready;
    if (rc < 0) { ++select_errors; if (saved == EINTR) ++interrupted; }
    errno = saved;
    return rc;
}
ssize_t __real_read(int, void *, size_t);
ssize_t __wrap_read(int fd, void *p, size_t n) {
    int server = 0;
    for (int i=0; i<MAXCONN; ++i) if (conns[i].fd == fd) server = 1;
    /* A failed select must not dispatch this idle blocking socket. */
    if (server && last_select_result < 0)
        fprintf(stderr, "TRACE server_read_after_select_error=%u\n", select_errors);
    ssize_t rc = __real_read(fd, p, n); int saved = errno;
    if (server) {
        ++socket_reads;
        if (rc < 0 && saved == ECONNRESET) ++reset_reads;
    }
    errno = saved;
    return rc;
}
static void cb_reap(void) {
    int64_t now = lk_now_ms();
    if (reap_last) {
        assert(now-reap_last >= 5000);
        if (now-reap_last > reap_gap) reap_gap = now-reap_last;
    }
    reap_last = now; ++reap;
}
static void cb_watchdog(void) {
    time_t now = time(NULL);
    assert(!maintenance_last || now != maintenance_last);
    maintenance_last = now; ++watchdog;
}
static void cb_sweep(void) { assert(watchdog == sweep+1); ++sweep; }
static void cb_audio(void) {
    int64_t now = lk_now_ms();
    assert(watchdog == sweep);
    if (audio_last && now-audio_last > audio_gap) audio_gap = now-audio_last;
    audio_last = now; ++audio;
}
static const webd_loop_callbacks callbacks = {
    cb_reap, cb_watchdog, cb_sweep, cb_audio
};
static void step(void) {
    unsigned before = audio;
    webd_loop_step(lfd, &callbacks); ++steps;
    assert(audio == before+1);
    for (int i=0; i<MAXCONN; ++i) assert(conns[i].bufcap <= MAXHDR);
}
static int client_open(int slot) {
    struct sockaddr_in sa = {0};
    assert(conns[slot].fd == -1);
    sa.sin_family = AF_INET; sa.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    sa.sin_port = htons(server_port);
    int fd = socket(AF_INET, SOCK_STREAM, 0), one = 1;
    assert(fd >= 0);
    assert(setsockopt(fd, IPPROTO_TCP, TCP_NODELAY, &one, sizeof(one)) == 0);
    assert(connect(fd, (struct sockaddr *)&sa, sizeof(sa)) == 0);
    step();
    assert(conns[slot].fd >= 0);
    assert(!strcmp(conns[slot].cip, "127.0.0.1"));
    return fd;
}
static void put(int fd, const void *p, size_t n) {
    assert(write_all(fd, p, n) == 0);
}
static int header(char *p, size_t n, size_t length) {
    int r = snprintf(p, n,
        "POST /api/upgrade/verify HTTP/1.1\r\nHost: speaker\r\n"
        "Cookie: webd=test-session\r\nOrigin: http://speaker\r\n"
        "X-LX06-Upgrade: verify-v1\r\nContent-Type: application/octet-stream\r\n"
        "Content-Length: %lu\r\n\r\n", (unsigned long)length);
    assert(r > 0 && (size_t)r < n); return r;
}
static void response(int fd, int status, int emit) {
    char b[4096], prefix[64]; size_t n = 0; ssize_t r;
    while ((r = read(fd, b+n, sizeof(b)-1-n)) > 0) {
        n += (size_t)r; assert(n < sizeof(b)-1);
    }
    assert(r == 0); b[n] = 0;
    snprintf(prefix, sizeof(prefix), "HTTP/1.1 %d ", status);
    assert(!strncmp(b, prefix, strlen(prefix)));
    if (emit) assert(fwrite(b, 1, n, stdout) == n);
    close(fd);
}
static void interrupted_signal(int sig) { (void)sig; ++signals_seen; }

int main(int argc, char **argv) {
    struct sockaddr_in sa = {0}; socklen_t sl = sizeof(sa);
    char buf[4096]; long length; int client, n;
    assert(argc == 3);
    assert(!strcmp(argv[1], "combined") || !strcmp(argv[1], "eintr") ||
           !strcmp(argv[1], "select-error") || !strcmp(argv[1], "split") ||
           !strcmp(argv[1], "concurrent") || !strcmp(argv[1], "reset") ||
           !strcmp(argv[1], "idle") || !strcmp(argv[1], "fairness"));
    /* All file and network boundaries checked before production entry points. */
    assert(strstr(RUNLOGDIR, "hermes/cache/scratch/") != NULL);
    (void)safe_path(SESSFILE); (void)safe_path(argv[2]);
    signal(SIGPIPE, SIG_IGN);
    /* 与 webd.c main 同款初始化：静态数组零初始化 fd=0，须显式置 -1，
     * 否则 conn_reset 会 close(ota_fd=0) 把 stdin 关掉。 */
    for (int i=0; i<MAXCONN; ++i) { conns[i].fd = conns[i].ota_fd = conns[i].ota_lock_fd = -1; }
    http_budget_init();
    FILE *f = fopen(argv[2], "rb"); assert(f);
    assert(fseek(f, 0, SEEK_END) == 0); length = ftell(f); rewind(f);
    assert(length > 4096);
    sa.sin_family = AF_INET; sa.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    lfd = webd_listen(&sa); assert(lfd >= 0 && lfd < FD_SETSIZE);
    assert(getsockname(lfd, (struct sockaddr *)&sa, &sl) == 0);
    server_port = ntohs(sa.sin_port); assert(server_port > 1024);
    int listening = 0; sl = sizeof(listening);
    assert(getsockopt(lfd, SOL_SOCKET, SO_ACCEPTCONN, &listening, &sl) == 0 && listening);
    client = client_open(0);
    if (!strcmp(argv[1], "eintr") || !strcmp(argv[1], "select-error")) {
        unsigned reads_before = socket_reads, errors_before = select_errors;
        if (!strcmp(argv[1], "eintr")) {
            struct sigaction action = {0}; action.sa_handler = interrupted_signal;
            assert(sigaction(SIGALRM, &action, NULL) == 0);
            struct itimerval timer = {{0, 0}, {0, 20000}};
            assert(setitimer(ITIMER_REAL, &timer, NULL) == 0);
        } else {
            inject_bad_fd = dup(lfd); assert(inject_bad_fd >= 0);
            assert(close(inject_bad_fd) == 0);
        }
        int64_t start = lk_now_ms(); step();
        assert(lk_now_ms()-start < 500);
        assert(select_errors == errors_before+1 && socket_reads == reads_before);
        if (!strcmp(argv[1], "eintr")) assert(signals_seen == 1 && interrupted == 1);
        assert(conns[0].fd >= 0 && !ota_active);
    }
    n = header(buf, sizeof(buf), (size_t)length);
    if (!strcmp(argv[1], "split")) {
        /* TCP_NODELAY + one step per byte crosses every header boundary. */
        for (int j=0; j<n; ++j) {
            put(client, buf+j, 1); step();
            assert(conns[0].fd >= 0);
            if (j < n-1) assert(!conns[0].have_head && !conns[0].ota);
        }
        assert(conns[0].ota && conns[0].ota_received == 0);
    } else {
        assert(fread(buf+n, 1, 256, f) == 256);
        unsigned before = socket_reads;
        put(client, buf, (size_t)n+256); step();
        assert(socket_reads == before+1);
        assert(conns[0].ota && conns[0].ota_received == 256);
    }
    if (!strcmp(argv[1], "concurrent")) {
        int second = client_open(1);
        n = header(buf, sizeof(buf), (size_t)length);
        put(second, buf, (size_t)n); step(); response(second, 409, 0);
        assert(ota_active == &conns[0]);
        int ordinary = client_open(1);
        const char health[] = "GET /api/health HTTP/1.1\r\nHost: speaker\r\nContent-Length: 5000\r\n\r\n";
        put(ordinary, health, sizeof(health)-1); step();
        assert(conns[1].have_head && conns[1].fd >= 0);
        memset(buf, 'b', sizeof(buf)); put(ordinary, buf, 3000); step();
        assert(conns[1].fd >= 0 && ota_active == &conns[0]);
        assert(fread(buf, 1, 16, f) == 16); put(client, buf, 16); step();
        assert(conns[0].ota_received == 272);
        memset(buf, 'b', sizeof(buf)); put(ordinary, buf, 2000); step();
        response(ordinary, 200, 0); assert(ota_active == &conns[0]);
    }
    if (!strcmp(argv[1], "reset") || !strcmp(argv[1], "idle")) {
        if (!strcmp(argv[1], "reset")) {
            struct linger linger = {1, 0};
            assert(setsockopt(client, SOL_SOCKET, SO_LINGER, &linger, sizeof(linger)) == 0);
            close(client); step();
            assert(reset_reads == 1); /* actual TCP ECONNRESET, not EOF */
        } else {
            int64_t start = lk_now_ms();
            long last_act = conns[0].last_act;
            while (conns[0].fd >= 0) {
                step(); /* Real 100ms select waits, real unmodified 60s idle limit. */
                assert(lk_now_ms()-start < 65000);
            }
            idle_ms = (unsigned long)(lk_now_ms()-start);
            assert(idle_ms >= 60000 && time(NULL)-last_act > CONN_IDLE_TIMEOUT);
            assert(read(client, buf, sizeof(buf)) == 0); close(client);
        }
        assert(conns[0].fd == -1 && !conns[0].buf && !ota_active);
        rewind(f); client = client_open(0);
        n = header(buf, sizeof(buf), (size_t)length);
        put(client, buf, (size_t)n); step();
        assert(ota_active == &conns[0] && conns[0].ota_received == 0);
    }
    size_t got, chunk = !strcmp(argv[1], "split") ? 137 : sizeof(buf);
    int fairness = !strcmp(argv[1], "fairness");
    unsigned busy_steps = steps, busy_ready = ready, busy_audio = audio;
    int64_t busy_start = lk_now_ms();
    if (fairness) chunk = 256;
    while ((got = fread(buf, 1, chunk, f)) != 0) {
        put(client, buf, got); step();
        if (fairness) {
            assert(last_select_result > 0); /* No idle-select opportunity needed. */
            usleep(11000);
        }
    }
    if (fairness) {
        busy_ms = (unsigned long)(lk_now_ms()-busy_start);
        assert(busy_ms >= 5000);
        assert(steps-busy_steps == ready-busy_ready);
        assert(audio-busy_audio == steps-busy_steps && audio-busy_audio >= 500);
        assert(watchdog >= 5 && reap >= 2 && audio_gap < 500 && reap_gap < 5500);
    }
    assert(!ferror(f)); fclose(f);
    assert(conns[0].fd == -1 && !conns[0].buf && !ota_active);
    response(client, 200, 1);
    for (int i=0; i<MAXCONN; ++i) assert(conns[i].fd == -1);
    close(lfd);
    assert(path_checks > 2 && config_redirects > 0);
    fprintf(stderr, "METRICS steps=%u ready=%u audio=%u watchdog=%u sweep=%u reap=%u "
        "audio_gap_ms=%lu reap_gap_ms=%lu interrupted=%u select_errors=%u reset_reads=%u "
        "idle_ms=%lu busy_ms=%lu\n",
        steps, ready, audio, watchdog, sweep, reap, (unsigned long)audio_gap,
        (unsigned long)reap_gap, interrupted, select_errors, reset_reads, idle_ms, busy_ms);
    return 0;
}
