/* One ALSA handle per music session. A decoder owns at most one in-flight
 * audio packet while it waits for the lane to acknowledge the write. */
enum { LANE_BEGIN = 1, LANE_BLOCK, LANE_END };
#define LANE_SOCKET "pcm-output.sock"
#define LANE_TICKET "pcm-output.ticket"
#define LANE_ACCEPTED "pcm-output.accepted"
#define LANE_UNDERRUNS "pcm-output.underruns"

struct lane_packet {
    uint32_t operation, rate, channels, count;
    char token[37];
    int16_t pcm[PCM_BLOCK_FRAMES * 2];
};

static int lane_client = -1, lane_started, lane_retired;
static char lane_token[37];

static int lane_address(struct sockaddr_un *address, const char *path)
{
    memset(address, 0, sizeof(*address));
    address->sun_family = AF_UNIX;
    int n = snprintf(address->sun_path, sizeof(address->sun_path), "%s/" LANE_SOCKET, path);
    return n > 0 && (size_t)n < sizeof(address->sun_path);
}

static int lane_valid_token(const char *token)
{
    for (unsigned i = 0; i < 36; ++i) {
        unsigned char c = (unsigned char)token[i];
        if (i == 8 || i == 13 || i == 18 || i == 23) {
            if (c != '-') return 0;
        } else if (!((c >= 'a' && c <= 'f') || (c >= '0' && c <= '9'))) {
            return 0;
        }
    }
    return token[36] == '\0';
}

static void lane_timeout(int fd)
{
    const struct timeval timeout = {2, 0};
    (void)setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &timeout, sizeof(timeout));
    (void)setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &timeout, sizeof(timeout));
}

static int lane_connect(const char *directory)
{
    struct sockaddr_un address;
    if (!lane_address(&address, directory)) return -1;
    int fd = socket(AF_UNIX, SOCK_SEQPACKET | SOCK_CLOEXEC, 0);
    if (fd < 0) return -1;
    lane_timeout(fd);
    if (connect(fd, (struct sockaddr *)&address, sizeof(address))) {
        close(fd);
        return -1;
    }
    return fd;
}

static int lane_exchange(uint32_t op, const int16_t *pcm, unsigned count)
{
    struct lane_packet msg = {.operation = op, .rate = sample_rate, .channels = channels, .count = count};
    if (op == LANE_BEGIN) memcpy(msg.token, lane_token, sizeof(msg.token));
    if (count > sizeof(msg.pcm) / sizeof(*pcm)) return 0;
    if (count) memcpy(msg.pcm, pcm, count * sizeof(*pcm));
    size_t length = offsetof(struct lane_packet, pcm) + count * sizeof(*pcm);
    if (send(lane_client, &msg, length, MSG_NOSIGNAL) != (ssize_t)length) return 0;
    char ack;
    if (recv(lane_client, &ack, sizeof(ack), 0) != 1) return 0;
    if (ack == 2) lane_retired = 1;
    return ack == 1;
}

static int lane_receive(int fd, struct lane_packet *msg)
{
    ssize_t bytes = recv(fd, msg, sizeof(*msg), MSG_DONTWAIT | MSG_TRUNC);
    if (bytes < (ssize_t)offsetof(struct lane_packet, pcm) || bytes > (ssize_t)sizeof(*msg)) return 0;
    return msg->count <= sizeof(msg->pcm) / sizeof(msg->pcm[0]) &&
           (size_t)bytes == offsetof(struct lane_packet, pcm) + msg->count * sizeof(msg->pcm[0]);
}

static int lane_ticket_matches(int dir, const char token[37])
{
    char line[96], *saved;
    if (!lane_valid_token(token) || !read_owned_line(dir, LANE_TICKET, line, sizeof(line))) return 0;
    char *ticket = strtok_r(line, " \n", &saved);
    char *request = strtok_r(NULL, " \n", &saved);
    return ticket && request && !strtok_r(NULL, " \n", &saved) && !strcmp(ticket, token) &&
           candidate_request_current(dir, !strcmp(request, "-") ? "" : request, millis());
}

static void lane_record_underrun(int dir)
{
    static unsigned count;
    char line[48];
    int length = snprintf(line, sizeof(line), "%lld %u 0 0\n", (long long)millis(), ++count);
    int fd = openat(dir, LANE_UNDERRUNS ".new", O_CREAT | O_TRUNC | O_WRONLY | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (fd < 0) return;
    int ok = length > 0 && length < (int)sizeof(line) && write(fd, line, (size_t)length) == length;
    if (!close(fd) && ok) (void)renameat(dir, LANE_UNDERRUNS ".new", dir, LANE_UNDERRUNS);
}

static int lane_write(int dir, const struct lane_packet *msg)
{
    if (!msg->count || msg->rate != sample_rate || msg->channels != channels ||
        msg->count % channels) return 0;
    unsigned wanted = msg->count / channels, done = 0, attempts = 0;
    while (done < wanted) {
        long n = snd_pcm_writei(playback, msg->pcm + done * channels, wanted - done);
        if (n < 0) {
            if (n == -EPIPE) lane_record_underrun(dir);
            if (++attempts > 2 || snd_pcm_recover(playback, (int)n, 1) < 0) return 0;
        } else {
            if (!n || (unsigned long)n > wanted - done) return 0;
            offer_music_reference(msg->pcm + done * channels, (unsigned)n);
            done += (unsigned)n;
            attempts = 0;
        }
    }
    return 1;
}

static int lane_switch_output(int dir, const struct lane_packet *msg)
{
    unsigned old_rate = sample_rate, old_channels = channels;
    int had_output = playback != NULL;
    int same = playback && msg->rate == sample_rate && msg->channels == channels;
    if (playback) (void)snd_pcm_drop(playback);
    sample_rate = msg->rate;
    channels = msg->channels;
    if ((same ? snd_pcm_prepare(playback) >= 0 : configure_output()) && lane_write(dir, msg)) return 1;
    if (playback) (void)snd_pcm_drop(playback);
    sample_rate = old_rate;
    channels = old_channels;
    if (!had_output || !configure_output()) {
        if (playback) (void)snd_pcm_close(playback);
        playback = NULL;
    }
    return 0;
}

static void lane_record_accept(int dir, const char *token, int reused)
{
    int fd = openat(dir, LANE_ACCEPTED ".new", O_CREAT | O_TRUNC | O_WRONLY | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (fd < 0) return;
    char line[80];
    int length = snprintf(line, sizeof(line), "%s %lld %d %u %u\n", token,
                          (long long)millis(), reused, sample_rate, channels);
    int ok = length > 0 && length < (int)sizeof(line) && write(fd, line, (size_t)length) == length;
    if (!close(fd) && ok) (void)renameat(dir, LANE_ACCEPTED ".new", dir, LANE_ACCEPTED);
}

static int lane_handoff(int dir, const struct lane_packet *msg)
{
    if (msg->operation != LANE_BEGIN || msg->rate < 8000 || msg->rate > 96000 ||
        msg->channels < 1 || msg->channels > 2 || !msg->count || msg->count % msg->channels)
        return 0;
    int guard = openat(dir, "control.lock", O_RDONLY | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK);
    if (guard < 0) return 0;
    struct stat info;
    if (stock_fstat(guard, &info) || !S_ISREG(info.st_mode) || info.st_uid != geteuid()) {
        close(guard);
        return 0;
    }
    const struct timespec wait = {0, 5000000};
    int ok = 0;
    for (unsigned attempt = 0; attempt < 50; ++attempt) {
        if (!flock(guard, LOCK_SH | LOCK_NB)) {
            int reused = playback != NULL;
            ok = lane_ticket_matches(dir, msg->token) && lane_switch_output(dir, msg);
            if (ok) lane_record_accept(dir, msg->token, reused);
            break;
        }
        if (errno != EWOULDBLOCK && errno != EINTR) break;
        nanosleep(&wait, NULL);
    }
    close(guard);
    return ok;
}

static int lane_peer(int listener)
{
    int fd = accept4(listener, NULL, NULL, SOCK_CLOEXEC | SOCK_NONBLOCK);
    if (fd < 0) return -1;
    struct ucred peer;
    socklen_t size = sizeof(peer);
    if (getsockopt(fd, SOL_SOCKET, SO_PEERCRED, &peer, &size) || size != sizeof(peer) ||
        peer.uid != geteuid()) {
        close(fd);
        return -1;
    }
    return fd;
}

static int lane_listen(int dir, const char *path, struct sockaddr_un *address)
{
    struct stat info;
    if (!lane_address(address, path)) return -1;
    int old = openat(dir, LANE_SOCKET, O_PATH | O_NOFOLLOW | O_CLOEXEC);
    if (old >= 0) {
        int owned = !stock_fstat(old, &info) && S_ISSOCK(info.st_mode) && info.st_uid == geteuid();
        close(old);
        if (!owned || unlinkat(dir, LANE_SOCKET, 0)) return -1;
    } else if (errno != ENOENT) {
        return -1;
    }
    int listener = socket(AF_UNIX, SOCK_SEQPACKET | SOCK_NONBLOCK | SOCK_CLOEXEC, 0);
    if (listener < 0) return -1;
    if (bind(listener, (struct sockaddr *)address, sizeof(*address)) || listen(listener, 2)) {
        close(listener);
        return -1;
    }
    return listener;
}

/* Both direct playback and the long-lived ALSA lane use this inode. */
static int lease_pcm_output(int dir, int wait_ms)
{
    int lease = openat(dir, "pcm-output.lock",
                       O_CREAT | O_NONBLOCK | O_NOFOLLOW | O_CLOEXEC | O_WRONLY, 0600);
    struct stat info;
    if (lease < 0) return -1;
    if (stock_fstat(lease, &info) || !S_ISREG(info.st_mode) ||
        info.st_uid != geteuid() || info.st_nlink != 1 || (info.st_mode & 0777) != 0600) {
        close(lease);
        return -1;
    }
    int64_t started = millis();
    const struct timespec delay = {0, 20000000};
    while (flock(lease, LOCK_EX | LOCK_NB)) {
        const int error = errno;
        int64_t now = millis();
        if (error != EWOULDBLOCK || wait_ms <= 0 || started < 0 || now < started ||
            now - started >= wait_ms) {
            close(lease);
            return -1;
        }
        nanosleep(&delay, NULL);
    }
    return lease;
}

static int lane_ready(const char *path)
{
    int dir = owned_dir(path);
    if (dir < 0) return 0;
    int lease = openat(dir, "pcm-output.lock", O_RDONLY | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK);
    int fd = openat(dir, LANE_SOCKET, O_PATH | O_NOFOLLOW | O_CLOEXEC);
    struct stat info;
    int ok = lease >= 0 && fd >= 0 && !stock_fstat(fd, &info) && S_ISSOCK(info.st_mode) &&
             info.st_uid == geteuid() && flock(lease, LOCK_SH | LOCK_NB) < 0 && errno == EWOULDBLOCK;
    if (fd >= 0) close(fd);
    if (lease >= 0) close(lease);
    close(dir);
    return ok;
}

static int lane_run(const char *path)
{
    umask(077);
    int dir = owned_dir(path);
    if (dir < 0) return 2;
    int lease = lease_pcm_output(dir, 0);
    if (lease < 0) { close(dir); return 2; }
    struct sockaddr_un address;
    int listener = lane_listen(dir, path, &address);
    if (listener < 0) { close(lease); close(dir); return 2; }
    (void)setpriority(PRIO_PROCESS, 0, -8);
    int active = -1, pending = -1;
    for (;;) {
        struct pollfd fds[] = {{listener, POLLIN, 0}, {pending, POLLIN, 0}, {active, POLLIN, 0}};
        int ready = poll(fds, 3, active < 0 ? 4500 : 7000);
        if (ready < 0 && errno == EINTR) continue;
        if (ready <= 0) break;
        if (fds[0].revents & POLLIN) {
            int peer = lane_peer(listener);
            if (peer >= 0) {
                if (pending < 0) pending = peer;
                else close(peer);
            }
        }
        struct lane_packet message;
        if (pending >= 0 && fds[1].fd == pending && fds[1].revents) {
            char ok = lane_receive(pending, &message) && lane_handoff(dir, &message);
            int acked = send(pending, &ok, sizeof(ok), MSG_NOSIGNAL) == 1;
            if (ok && acked) {
                if (active >= 0) {
                    const char retire = 2;
                    (void)send(active, &retire, sizeof(retire), MSG_NOSIGNAL);
                    close(active);
                }
                active = pending;
            } else {
                close(pending);
            }
            pending = -1;
        }
        if (active >= 0 && fds[2].fd == active && fds[2].revents) {
            int parsed = lane_receive(active, &message);
            int end = parsed && message.operation == LANE_END && !message.count;
            char ok = 0;
            if (end && playback) {
                int result = snd_pcm_drain(playback);
                ok = result >= 0 || result == -EPIPE;
            } else if (parsed && message.operation == LANE_BLOCK && playback) {
                ok = lane_write(dir, &message);
            }
            if (send(active, &ok, sizeof(ok), MSG_NOSIGNAL) != 1 || !ok || end) {
                close(active);
                active = -1;
            }
        }
    }
    if (active >= 0) close(active);
    if (pending >= 0) close(pending);
    if (playback) snd_pcm_close(playback);
    close(listener);
    (void)unlinkat(dir, LANE_SOCKET, 0);
    close(lease);
    close(dir);
    return 0;
}
