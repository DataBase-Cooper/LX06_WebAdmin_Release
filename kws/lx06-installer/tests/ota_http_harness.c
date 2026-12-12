/* Exercise the production webd OTA receiver, without starting services/ports. */
static const char *stream_fixture;
static int test_bad_blocks_hook(int mtd_num);
#define OTA_TEST_BAD_BLOCKS_HOOK(num) test_bad_blocks_hook(num)
#include "../hooks/webd/webd.c"
#include <assert.h>

static int test_bad_blocks_hook(int mtd_num) {
    if (stream_fixture && !strcmp(stream_fixture, "bad-blocks-reject") && mtd_num == 5) return 2;
    return -1;
}
static const char *boot_fixture;
#define TEST_BOOT RUNLOGDIR "/boot1.bin"
#define TEST_SYSTEM RUNLOGDIR "/system1.bin"
#define TEST_ENV RUNLOGDIR "/committed"
#define TEST_ENV_TRY RUNLOGDIR "/commit-try"
#define TEST_REBOOT RUNLOGDIR "/rebooted"

#ifdef __USE_FILE_OFFSET64
#define __real_fopen __real_fopen64
#define __wrap_fopen __wrap_fopen64
#endif
FILE *__real_fopen(const char *, const char *);
FILE *__wrap_fopen(const char *path, const char *mode) {
    static const char partitions[] = "mtd2: 00600000 00020000 \"boot0\"\n"
                                     "mtd3: 00600000 00020000 \"boot1\"\n"
                                     "mtd4: 02800000 00020000 \"system0\"\n"
                                     "mtd5: 02800000 00020000 \"system1\"\n";
    static const char source[] = "/dev/mtdblock4 / squashfs ro 0 0\n";
    static const char other[] = "/dev/mtdblock5 / squashfs ro 0 0\n";
    if (!strcmp(path, "/proc/mtd")) {
        static const char smaller_system[] = "mtd2: 00600000 00020000 \"boot0\"\n"
                                             "mtd3: 00600000 00020000 \"boot1\"\n"
                                             "mtd4: 02800000 00020000 \"system0\"\n"
                                             "mtd5: 02700000 00020000 \"system1\"\n";
        static const char smaller_boot[] = "mtd2: 00600000 00020000 \"boot0\"\n"
                                           "mtd3: 005e0000 00020000 \"boot1\"\n"
                                           "mtd4: 02800000 00020000 \"system0\"\n"
                                           "mtd5: 02800000 00020000 \"system1\"\n";
        static const char unequal_boot[] = "mtd2: 00600000 00020000 \"boot0\"\n"
                                            "mtd3: 00640000 00020000 \"boot1\"\n"
                                            "mtd4: 02840000 00020000 \"system0\"\n"
                                            "mtd5: 02800000 00020000 \"system1\"\n";
        const char *layout = partitions;
        if (stream_fixture && !strcmp(stream_fixture, "slot-boot-unequal")) layout = unequal_boot;
        if (stream_fixture && (!strcmp(stream_fixture, "slot-root-too-small") ||
            (!strcmp(stream_fixture, "slot-shrinks") && ota_verified.token[0])))
            layout = smaller_system;
        if (stream_fixture && !strcmp(stream_fixture, "slot-boot-geometry")) layout = smaller_boot;
        return fmemopen((void *)layout, strlen(layout), "r");
    }
    if (!strcmp(path, "/proc/mounts")) {
        int altered = stream_fixture && (!strcmp(stream_fixture, "slot-before") ||
                      (!strcmp(stream_fixture, "slot-after") && access(TEST_SYSTEM, F_OK) == 0));
        if (boot_fixture && !strcmp(boot_fixture, "boot1")) altered = 1;
        return fmemopen((void *)(altered ? other : source), sizeof(source)-1, "r");
    }
    if (!strcmp(path, "/proc/sys/kernel/random/boot_id")) {
        static const char valid[] = "11111111-1111-1111-1111-111111111111\n";
        static const char invalid[] = "11111111-1111-1111-1111-11111111111x\n";
        int malformed = (boot_fixture && !strcmp(boot_fixture, "invalid")) ||
                        (stream_fixture && !strcmp(stream_fixture, "boot-id"));
        return fmemopen((void *)(malformed ? invalid : valid), sizeof(valid)-1, "r");
    }
    return __real_fopen(path, mode);
}

static void record(const char *path) {
    int fd = open(path, O_CREAT | O_EXCL | O_WRONLY, 0600);
    assert(fd >= 0);
    close(fd);
}

int __wrap_system(const char *cmd) {
    assert(!strcmp(cmd, "echo 3 > /proc/sys/vm/drop_caches 2>/dev/null"));
    return 0;
}
void __wrap_sync(void) {}
unsigned __wrap_sleep(unsigned seconds) { (void)seconds; return 0; }

int __wrap_execv(const char *path, char *const argv[]) {
    const char *image;
    int fd, dst;
    ssize_t n;
    char bytes[4096];
    assert(stream_fixture && !strcmp(path, "/sbin/mtd"));
    if (!strcmp(argv[1], "write")) {
        assert(!strcmp(argv[2], "-"));
        if (!strcmp(argv[3], "/dev/mtd3")) image = TEST_BOOT;
        else { assert(!strcmp(argv[3], "/dev/mtd5")); image = TEST_SYSTEM; }
        fd = STDIN_FILENO;
        dst = open(image, O_CREAT | O_EXCL | O_WRONLY, 0600);
    } else {
        assert(!strcmp(argv[1], "-q") && !strcmp(argv[2], "-l") && !strcmp(argv[4], "dump"));
        if (!strcmp(argv[5], "boot1")) image = TEST_BOOT;
        else { assert(!strcmp(argv[5], "system1")); image = TEST_SYSTEM; }
        fd = open(image, O_RDONLY);
        dst = STDOUT_FILENO;
    }
    assert(fd >= 0 && dst >= 0);
    for (int first = 1; (n = read(fd, bytes, sizeof(bytes))) > 0; first = 0) {
        if (first && dst == STDOUT_FILENO && !strcmp(stream_fixture, "readback")) bytes[0] ^= 1;
        assert(write_all(dst, bytes, n) == 0);
    }
    _exit(n < 0);
}

/* Only the vendor child command is substituted; fork/pipe/read/wait and the
 * production fw_env validation run unchanged. This never touches a device. */
int __wrap_execl(const char *path, const char *arg, ...) {
    const char *fixture = getenv("OTA_TEST_FW_ENV");
    const char *payload;
    size_t size;
    if (boot_fixture) { record(RUNLOGDIR "/unexpected-exec"); _exit(1); }
    if (stream_fixture) {
        if (!strcmp(path, "/sbin/reboot")) { record(TEST_REBOOT); _exit(0); }
        va_list ap;
        va_start(ap, arg);
        const char *action = va_arg(ap, const char *);
        const char *key = va_arg(ap, const char *);
        assert(!strcmp(path, "/usr/bin/fw_env") && !strcmp(arg, "fw_env"));
        if (!strcmp(action, "-s")) {
            assert(!strcmp(key, "boot_part") && !strcmp(va_arg(ap, const char *), "boot1"));
            if (!strcmp(stream_fixture, "commit-silent-fail-retry") && access(TEST_ENV_TRY, F_OK) != 0) {
                static const char diag[] = "[ubootenv] write error\nCannot write /dev/nand_env: -5\n";
                record(TEST_ENV_TRY);
                (void)!write(STDOUT_FILENO, diag, sizeof(diag) - 1);
                _exit(0); /* vendor fw_env exits 0 despite write error! */
            }
            if (!strcmp(stream_fixture, "commit-readback-retry") && access(TEST_ENV_TRY, F_OK) != 0) {
                record(TEST_ENV_TRY);
                _exit(0); /* silently fails without writing TEST_ENV; readback catches it */
            }
            record(TEST_ENV);
            _exit(0);
        }
        va_end(ap);
        assert(!strcmp(action, "-g"));
        if (!strcmp(key, "board_id")) payload = "10";
        else {
            assert(!strcmp(key, "boot_part"));
            payload = access(TEST_ENV, F_OK) == 0 ? "boot1" : "boot0";
        }
        _exit(write(STDOUT_FILENO, payload, strlen(payload)) != (ssize_t)strlen(payload));
    }
    if (!fixture || strcmp(path, "/usr/bin/fw_env") || strcmp(arg, "fw_env")) _exit(97);
    if (!strcmp(fixture, "board")) {
        payload = "10";
        size = 2;
    } else if (!strcmp(fixture, "slot")) {
        payload = "boot1\r\n";
        size = 7;
    } else if (!strcmp(fixture, "diagnostic")) {
        payload = "[ubootenv] read error\r\nCannot read /dev/nand_env: -5\r\n(null)\n";
        size = strlen(payload);
    } else if (!strcmp(fixture, "nul")) {
        payload = "3\0rest";
        size = 6;
    } else if (!strcmp(fixture, "failed")) {
        (void)!write(STDOUT_FILENO, "3", 1);
        _exit(1);
    } else _exit(98);
    _exit(write(STDOUT_FILENO, payload, size) == (ssize_t)size ? 0 : 99);
}

static int check_vendor_env(const char *fixture) {
    char value[16];
    size_t cap = !strcmp(fixture, "slot") ? 8 : sizeof(value);
    memset(value, 0x5a, sizeof(value));
    int rc = ota_parent_fw_env_get(cap == 8 ? "boot_part" : "board_id", value, cap);
    if (!strcmp(fixture, "board")) return rc || strcmp(value, "10");
    if (!strcmp(fixture, "slot")) return rc || strcmp(value, "boot1");
    return rc >= 0 || value[0] != '\0';
}

static int check_staging_memory_drop(void) {
    char path[] = RUNLOGDIR "/ota-memory-drop-XXXXXX";
    conn_t c = {0};
    c.ota_fd = mkstemp(path);
    c.ota_lock_fd = -1;
    c.ota_install = 1;
    c.ota = ota_stream_new();
    c.fd = dup(STDOUT_FILENO);
    if (c.ota_fd < 0 || !c.ota || c.fd < 0) return 2;
    snprintf(c.ota_file, sizeof(c.ota_file), "%s", path);
    c.bodywant = OTA_MEMORY_RECHECK_BYTES * 2;
    c.ota_received = OTA_MEMORY_RECHECK_BYTES - 1;
    ota_active = &c;
    ota_http_data(&c, "x", 1);
    return c.fd >= 0 || c.ota_fd >= 0 || ota_active || access(path, F_OK) == 0;
}

static int connected_peer(conn_t *c, const char *operation, const char *session,
                          const char *receipt, size_t length, int wipe) {
    struct sockaddr_in sa = {0};
    socklen_t sa_len = sizeof(sa);
    sa.sin_family = AF_INET;
    sa.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    memset(c, 0, sizeof(*c));
    c->ota_fd = c->ota_lock_fd = -1;
    int listener = socket(AF_INET, SOCK_STREAM, 0);
    int peer = socket(AF_INET, SOCK_STREAM, 0);
    assert(listener >= 0 && peer >= 0);
    assert(bind(listener, (struct sockaddr *)&sa, sa_len) == 0);
    assert(listen(listener, 1) == 0 && getsockname(listener, (struct sockaddr *)&sa, &sa_len) == 0);
    assert(connect(peer, (struct sockaddr *)&sa, sa_len) == 0);
    c->fd = accept(listener, NULL, NULL);
    assert(c->fd >= 0);
    close(listener);

    char header[768];
    int n = snprintf(header, sizeof(header),
        "POST /api/upgrade/%s HTTP/1.1\r\nHost: speaker\r\nOrigin: http://speaker\r\n"
        "Cookie: webd=%s\r\nX-LX06-Upgrade: %s-v2\r\nContent-Type: application/octet-stream\r\n"
        "X-LX06-Receipt: %s\r\nX-LX06-Wipe: %d\r\nContent-Length: %zu\r\n\r\n",
        operation, session, operation, receipt, wipe, length);
    assert(n > 0 && (size_t)n < sizeof(header));
    assert(write_all(peer, header, (size_t)n) == 0);
    return peer;
}

static void receive_reply(int peer, char *reply, size_t capacity) {
    size_t used = 0;
    ssize_t n;
    while ((n = read(peer, reply + used, capacity - used - 1)) > 0) {
        used += n;
        assert(used < capacity - 1);
    }
    reply[used] = 0;
    close(peer);
}

static void start_stream(conn_t *c) {
    size_t length;
    char *end;
    c->buf = calloc(1, MAXHDR + 1);
    assert(c->buf);
    c->bufcap = MAXHDR;
    while (!(end = strstr(c->buf, "\r\n\r\n"))) {
        ssize_t n = read(c->fd, c->buf + c->buflen, c->bufcap - c->buflen);
        assert(n > 0);
        c->buflen += (size_t)n;
    }
    assert(!http_content_length(c->buf, &length));
    c->head_end = end + 4 - c->buf;
    c->bodyorig = c->bodywant = (long)length;
    c->have_head = 1;
    assert(ota_http_begin(c));
}

static int check_stream_install(const char *path) {
    conn_t c;
    char chunk[12283], result[2048], receipt[33], attempt[33], reported[33];
    FILE *package = fopen(path, "rb");
    assert(package && !fseek(package, 0, SEEK_END));
    long length = ftell(package);
    assert(length > 65536);
    rewind(package);
    signal(SIGPIPE, SIG_IGN);
    int peer = connected_peer(&c, "verify", "test-session", "", length, 0);
    start_stream(&c);
    assert(c.ota && c.ota_prepare && !c.ota_install);
    size_t n;
    while ((n = fread(chunk, 1, sizeof(chunk), package)) > 0) ota_http_data(&c, chunk, n);
    assert(!ferror(package) && c.fd == -1 && !ota_active);
    receive_reply(peer, result, sizeof(result));
    if (!strcmp(stream_fixture, "slot-root-too-small") || !strcmp(stream_fixture, "slot-boot-geometry") ||
        !strcmp(stream_fixture, "bad-blocks-reject")) {
        int small_root = !strcmp(stream_fixture, "slot-root-too-small") || !strcmp(stream_fixture, "bad-blocks-reject");
        assert(strstr(result, small_root ? "HTTP/1.1 413 " : "HTTP/1.1 422 "));
        assert(strstr(result, small_root ? "rootfs_too_large_for_slot" : "boot_geometry_unexpected"));
        assert(strstr(result, "\"source\":\"boot0\",\"target\":\"boot1\",\"system_partition\":\"system1\""));
        if (!strcmp(stream_fixture, "bad-blocks-reject")) {
            /* mtd5 raw 40 MiB (41943040) - 2*128 KiB bad blocks (262144) = 41680896 */
            assert(strstr(result, "\"rootfs_slot_bytes\":41680896"));
            assert(strstr(result, "\"rootfs_bad_blocks\":2"));
        } else {
            assert(strstr(result, small_root ? "\"rootfs_slot_bytes\":40894464" : "\"boot1_bytes\":6160384"));
            assert(strstr(result, "\"kernel_size\":6291456") && strstr(result, "\"rootfs_size\":41349120"));
        }
        assert(!strstr(result, "\"receipt\":") && !ota_verified.token[0]);
        assert(access(TEST_BOOT, F_OK) && access(TEST_SYSTEM, F_OK) && access(TEST_ENV, F_OK));
        assert(!fclose(package));
        puts(stream_fixture);
        return 0;
    }
    char *token = strstr(result, "\"receipt\":\"");
    assert(!strncmp(result, "HTTP/1.1 200 ", 13) && token);
    assert(sscanf(token, "\"receipt\":\"%32[0-9a-f]", receipt) == 1 && strlen(receipt) == 32);
    ota_status_json_get(result, "attempt", attempt, sizeof(attempt));
    assert(strlen(attempt) == 32 && strspn(attempt, "0123456789abcdef") == 32);
    assert(strcmp(attempt, receipt));
    if (strcmp(stream_fixture, "boot-id"))
        assert(strstr(result, "\"source_boot_id\":\"11111111-1111-1111-1111-111111111111\""));
    if (!strcmp(stream_fixture, "success") || !strcmp(stream_fixture, "slot-boot-unequal")) assert(strstr(result, "\"source\":\"boot0\""));
    assert(access(TEST_BOOT, F_OK) != 0 && access(TEST_SYSTEM, F_OK) != 0 && access(TEST_ENV, F_OK) != 0);

    if (!strcmp(stream_fixture, "slot-shrinks")) {
        peer = connected_peer(&c, "install", "test-session", receipt, length, 0);
        start_stream(&c);
        receive_reply(peer, result, sizeof(result));
        assert(strstr(result, "HTTP/1.1 413 ") && strstr(result, "rootfs_too_large_for_slot"));
        assert(strstr(result, "\"rootfs_size\":41349120") && strstr(result, "\"rootfs_slot_bytes\":40894464"));
        assert(access(TEST_BOOT, F_OK) && access(TEST_SYSTEM, F_OK) && access(TEST_ENV, F_OK));

        int status_pair[2];
        assert(!socketpair(AF_UNIX, SOCK_STREAM, 0, status_pair));
        h_upgrade_status(status_pair[0]);
        close(status_pair[0]);
        receive_reply(status_pair[1], result, sizeof(result));
        char *rejection = strstr(result, "\"rejection\":{");
        assert(rejection && strstr(rejection, "\"rootfs_size\":41349120"));
        assert(strstr(rejection, "\"rootfs_slot_bytes\":40894464") && !strstr(rejection, receipt));
        ota_status_json_get(rejection, "attempt", reported, sizeof(reported));
        assert(!strcmp(reported, attempt));
        assert(!fclose(package));
        puts(stream_fixture);
        return 0;
    }
    if (!strcmp(stream_fixture, "wrong-session")) {
        peer = connected_peer(&c, "install", "other-session", receipt, length, 0);
        start_stream(&c);
        receive_reply(peer, result, sizeof(result));
        assert(strstr(result, "receipt_invalid") && access(TEST_BOOT, F_OK) != 0 &&
               access(OTA_REJECT_FILE, F_OK) != 0);
        puts("wrong-session");
        return 0;
    }
    if (!strcmp(stream_fixture, "expired")) {
        ota_verified.expires_ms = lk_now_ms();
        peer = connected_peer(&c, "install", "test-session", receipt, length, 0);
        start_stream(&c);
        receive_reply(peer, result, sizeof(result));
        assert(strstr(result, "receipt_invalid") && access(TEST_BOOT, F_OK) != 0);
        puts("expired");
        return 0;
    }
    if (!strcmp(stream_fixture, "preflight-memory") || !strcmp(stream_fixture, "graceful-reject-no-rst")) {
        FILE *mem = fopen(OTA_MEMINFO_PATH, "w");
        assert(mem && fputs("MemAvailable: 8000 kB\n", mem) >= 0 && !fclose(mem));
        rewind(package);
        peer = connected_peer(&c, "install", "test-session", receipt, length, 0);
        if (!strcmp(stream_fixture, "graceful-reject-no-rst")) {
            /* Push 16 KiB of unread body before rejection: graceful close must NOT RST */
            char extra_body[16384];
            memset(extra_body, 'A', sizeof(extra_body));
            assert(!write_all(peer, extra_body, sizeof(extra_body)));
        } else {
            assert(fread(chunk, 1, 113, package) == 113 && !write_all(peer, chunk, 113));
        }
        start_stream(&c);
        receive_reply(peer, result, sizeof(result));
        assert(!strncmp(result, "HTTP/1.1 503 ", 13) && strstr(result, "insufficient_memory"));
        assert(access(TEST_BOOT, F_OK) != 0 && access(TEST_SYSTEM, F_OK) != 0 && access(TEST_ENV, F_OK) != 0);

        int status_pair[2];
        assert(socketpair(AF_UNIX, SOCK_STREAM, 0, status_pair) == 0);
        h_upgrade_status(status_pair[0]);
        close(status_pair[0]);
        receive_reply(status_pair[1], result, sizeof(result));
        assert(!strncmp(result, "HTTP/1.1 200 ", 13) && !strstr(result, receipt));
        assert(strstr(result, "\"ota\":{\"state\":\"idle\"") && strstr(result, "\"running_slot\":\"boot0\""));
        char *rejection = strstr(result, "\"rejection\":{");
        assert(rejection && strstr(rejection, "\"phase\":\"preflight\"") && strstr(rejection, "\"error\":\"insufficient_memory\""));
        assert(strstr(rejection, "\"source\":\"boot0\",\"target\":\"boot1\""));
        assert(strstr(rejection, "\"http_status\":503") && strstr(rejection, "\"mem_available_kb\":8000") &&
               strstr(rejection, "\"mem_required_kb\":10304"));
        ota_status_json_get(rejection, "attempt", reported, sizeof(reported));
        assert(!strcmp(reported, attempt));
        assert(!fclose(package));
        puts(stream_fixture);
        return 0;
    }

    rewind(package);
    peer = connected_peer(&c, "install", "test-session", receipt, length, !strcmp(stream_fixture, "cancel"));
    assert(fread(chunk, 1, 113, package) == 113 && !write_all(peer, chunk, 113));
    start_stream(&c);
    assert(c.fd == -1 && !ota_verified.token[0]);
    if (!strcmp(stream_fixture, "revoke")) assert(unlink(SESSFILE) == 0);
    size_t sent = 113;
    while ((n = fread(chunk, 1, sizeof(chunk), package)) > 0) {
        int tamper = !strcmp(stream_fixture, "tamper");
        if (tamper && sent >= 65536) chunk[0] ^= 1;
        if (write_all(peer, chunk, n)) break;
        sent += n;
        if (!strcmp(stream_fixture, "cancel") && sent > 65536) {
            assert(shutdown(peer, SHUT_WR) == 0);
            break;
        }
    }
    if (!strcmp(stream_fixture, "post-upload-halfclose")) {
        /* Client sends 100% of verified bytes then immediately half-closes TCP */
        assert(shutdown(peer, SHUT_WR) == 0);
    }
    fclose(package);
    receive_reply(peer, result, sizeof(result));
    int status;
    assert(wait(&status) > 0 && WIFEXITED(status));
    if (!strcmp(stream_fixture, "success") || !strcmp(stream_fixture, "slot-boot-unequal") ||
        !strcmp(stream_fixture, "post-upload-halfclose") ||
        !strcmp(stream_fixture, "commit-silent-fail-retry") ||
        !strcmp(stream_fixture, "commit-readback-retry")) {
        assert(WEXITSTATUS(status) == 0 && strstr(result, "\"install_accepted\":true"));
        assert(strstr(result, "\"source_boot_id\":\"11111111-1111-1111-1111-111111111111\""));
        assert(access(TEST_ENV, F_OK) == 0 && access(TEST_REBOOT, F_OK) == 0);
        if (!strcmp(stream_fixture, "commit-silent-fail-retry") ||
            !strcmp(stream_fixture, "commit-readback-retry"))
            assert(access(TEST_ENV_TRY, F_OK) == 0);
    } else {
        assert(WEXITSTATUS(status) == 1 && access(TEST_ENV, F_OK) != 0 && access(TEST_REBOOT, F_OK) != 0);
        const char *reason = !strcmp(stream_fixture, "tamper") ? "upload_changed" :
                             !strcmp(stream_fixture, "cancel") ? "upload_cancelled" :
                             !strcmp(stream_fixture, "revoke") ? "session_expired" :
                             !strcmp(stream_fixture, "readback") ? "kernel_readback_mismatch" :
                             !strcmp(stream_fixture, "boot-id") ? "boot_identity_unavailable" :
                             "source_slot_changed";
        assert(strstr(result, reason));
        if (!strcmp(stream_fixture, "boot-id"))
            assert(access(TEST_BOOT, F_OK) != 0 && access(TEST_SYSTEM, F_OK) != 0);
    }
    int status_pair[2];
    assert(socketpair(AF_UNIX, SOCK_STREAM, 0, status_pair) == 0);
    h_upgrade_status(status_pair[0]);
    close(status_pair[0]);
    receive_reply(status_pair[1], result, sizeof(result));
    assert(!strncmp(result, "HTTP/1.1 200 ", 13) && !strstr(result, receipt));
    ota_status_json_get(result, "attempt", reported, sizeof(reported));
    assert(!strcmp(reported, attempt));
    assert(strstr(result, WEXITSTATUS(status) == 0 ? "\"state\":\"succeeded\"" : "\"state\":\"failed\""));
    if (strcmp(stream_fixture, "revoke")) {
        peer = connected_peer(&c, "install", "test-session", receipt, length, 0);
        start_stream(&c);
        receive_reply(peer, result, sizeof(result));
        assert(strstr(result, "receipt_invalid"));
    }
    puts(stream_fixture);
    return 0;
}

int main(void) {
    conn_t c;
    int ch, start;
    char block[4096];
    size_t n, length;
    const char *vendor_fixture = getenv("OTA_TEST_FW_ENV");
    boot_fixture = getenv("OTA_TEST_BOOT_STATUS");
    if (boot_fixture) {
        h_version(STDOUT_FILENO);
        assert(access(RUNLOGDIR "/unexpected-exec", F_OK) != 0);
        return 0;
    }
    stream_fixture = getenv("OTA_TEST_STREAM");
    if (stream_fixture) return check_stream_install(getenv("OTA_TEST_PACKAGE"));
    if (vendor_fixture) return check_vendor_env(vendor_fixture);
    if (getenv("OTA_TEST_MEMORY_DROP")) return check_staging_memory_drop();
    memset(&c, 0, sizeof(c));
    /* 与 webd.c main 同款初始化：零初始化的 ota_fd/ota_lock_fd=0，
     * conn_reset 会 close(0) 把 stdin 关掉，后续 body 流只剩 stdio 缓冲残留。 */
    c.ota_fd = -1; c.ota_lock_fd = -1;
    c.fd = dup(STDOUT_FILENO);
    c.bufcap = MAXHDR;
    c.buf = calloc(1, c.bufcap + 1);
    while ((ch = getchar()) != EOF && c.buflen < c.bufcap) {
        c.buf[c.buflen++] = (char)ch;
        if (c.buflen >= 4 && !memcmp(c.buf + c.buflen - 4, "\r\n\r\n", 4)) break;
    }
    if (http_content_length(c.buf, &length)) return 2;
    c.have_head = 1; c.head_end = c.buflen;
    c.bodyorig = c.bodywant = (long)length;
    start = ota_http_begin(&c);
    if (!start) { fprintf(stderr, "missing OTA route\n"); return 3; }
    if (c.ota && getenv("OTA_TEST_CONFLICT")) {
        conn_t second = {0};
        int fds[2]; char response[1024] = {0};
        if (pipe(fds)) return 5;
        second = c; second.ota = NULL; second.buf = strdup(c.buf); second.fd = fds[1];
        if (!ota_http_begin(&second) || second.fd != -1 || ota_active != &c) return 5;
        if (read(fds[0], response, sizeof(response)-1) <= 0 || !strstr(response,"409 Conflict")) return 5;
        close(fds[0]);
    }
    if (c.ota && getenv("OTA_TEST_CANCEL")) {
        char *header = strdup(c.buf); size_t end = c.head_end;
        conn_close(&c);
        if (ota_active) return 6;
        c.fd = dup(STDOUT_FILENO); c.buf = header; c.buflen = c.bufcap = c.head_end = end;
        c.bodywant = c.bodyorig = (long)length; c.have_head = 1;
        if (!ota_http_begin(&c) || !c.ota || ota_active != &c) return 6;
    }
    if (c.ota && getenv("OTA_TEST_REVOKE")) unlink(SESSFILE);
    while (c.fd >= 0 && (n = fread(block, 1, sizeof(block), stdin)) != 0) {
        if (c.bufcap > MAXHDR || ota_stream_storage() > 8192) return 7;
        ota_http_data(&c, block, n);
    }
    if (c.fd >= 0) conn_close(&c);
    if (ota_active != NULL) return 4;
    return 0;
}
