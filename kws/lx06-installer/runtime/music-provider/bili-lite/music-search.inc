/* Native search for the configured 汽水 route, and the shared first-ready race. */
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stdint.h>
#include <sys/prctl.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

enum { SEARCH_TRACKS = 5 };
static volatile sig_atomic_t race_interrupted;

static void race_stop(int signo) {
    (void)signo;
    race_interrupted = 1;
}

static int64_t monotonic_ms(void) {
    struct timespec stamp;
    if (clock_gettime(CLOCK_BOOTTIME, &stamp)) return -1;
    return (int64_t)stamp.tv_sec * 1000 + stamp.tv_nsec / 1000000;
}

static int race_current(const char *path, const char *expected) {
    char data[128], ticket[37];
    long owner;
    long long until;
    int fd = open(path, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK);
    if (fd < 0) return 0;
    ssize_t n = read(fd, data, sizeof(data) - 1);
    close(fd);
    if (n <= 0) return 0;
    data[n] = 0;
    int64_t now = monotonic_ms();
    return now >= 0 && sscanf(data, "%36s %ld %lld", ticket, &owner, &until) == 3 &&
        !strcmp(ticket, expected) && owner > 1 && owner <= INT32_MAX &&
        until > now / 1000 && !kill((pid_t)owner, 0);
}


enum { RACE_CAP = 1024, RACE_LIMIT = 14, RACE_TIMEOUT_MS = 11000 };
struct candidate {
    const char *route, *key;
    int corrected, fallback;
    pid_t pid;
    int input;
    int finished, started, reaped, metadata_ready;
    size_t size;
    unsigned ready_order;
    char result[RACE_CAP];
};

static const char *const route_names[RACE_LIMIT] = {
    "bilibili", "qs", "wy", "tx", "kg", "kw", "mg",
    "alias-bilibili", "alias-qs", "alias-wy", "alias-kw", "alias-mg", "alias-tx", "alias-kg"
};

static int race_routes(char *routes, struct candidate *jobs) {
    int count = 0;
    char *save = NULL;
    for (char *route = strtok_r(routes, ",", &save); route; route = strtok_r(NULL, ",", &save)) {
        size_t i = 0;
        while (i < RACE_LIMIT && strcmp(route, route_names[i])) ++i;
        if (i == RACE_LIMIT || count == RACE_LIMIT) return 0;
        const char *key = route_names[i];
        int corrected = !strncmp(key, "alias-", 6);
        for (int previous = 0; previous < count; ++previous)
            if (jobs[previous].key == key) return 0;
        jobs[count++] = (struct candidate){.key = key, .route = key + (corrected ? 6 : 0),
                                          .corrected = corrected, .fallback = corrected, .input = -1};
    }
    return count;
}

static void race_worker(struct candidate *job, char **args) {
    int pipefd[2];
    job->started = 1;
    if (pipe(pipefd)) { job->finished = 1; return; }
    if (fcntl(pipefd[0], F_SETFD, FD_CLOEXEC) ||
        fcntl(pipefd[0], F_SETFL, O_NONBLOCK)) {
        close(pipefd[0]);
        close(pipefd[1]);
        job->finished = 1;
        return;
    }
    job->pid = fork();
    if (job->pid == 0) {
        if (setpgid(0, 0) || dup2(pipefd[1], STDOUT_FILENO) < 0) _exit(126);
        close(pipefd[0]);
        close(pipefd[1]);
        close(7);
        close(9);
        execl("/bin/sh", "sh", args[4], "--music-race-worker", job->key,
            args[3], args[5], args[7], args[job->corrected ? 13 : 8],
            args[job->corrected ? 14 : 9], args[10], (char *)NULL);
        _exit(126);
    }
    close(pipefd[1]);
    if (job->pid < 0) {
        close(pipefd[0]);
        job->finished = 1;
    } else {
        (void)setpgid(job->pid, job->pid);
        job->input = pipefd[0];
    }
}

static int race_worker_active(struct candidate *job) {
    if (job->input >= 0) return 1;
    if (job->pid <= 0 || job->reaped) return 0;
    pid_t reaped = waitpid(job->pid, NULL, WNOHANG);
    if (!reaped || (reaped < 0 && errno == EINTR)) return 1;
    job->reaped = 1;
    return 0;
}

static void race_close(struct candidate *job) {
    if (job->input >= 0) close(job->input);
    job->input = -1;
    job->finished = 1;
}

static int race_result(struct candidate *job) {
    ssize_t n = read(job->input, job->result + job->size, sizeof(job->result) - job->size);
    if (n < 0 && (errno == EAGAIN || errno == EINTR)) return 0;
    if (n <= 0) { race_close(job); return 0; }
    job->size += (size_t)n;
    char *end = memchr(job->result, '\n', job->size);
    if (!end && job->size < sizeof(job->result)) return 0;
    race_close(job);
    if (!end || end == job->result || memchr(job->result, '\0', (size_t)(end - job->result))) return 0;
    job->size = (size_t)(end - job->result) + 1;
    return 1;
}

static void race_dispose(struct candidate *jobs, int count) {
    for (int i = 0; i < count; ++i) {
        race_close(&jobs[i]);
        if (jobs[i].pid > 0) (void)kill(-jobs[i].pid, SIGTERM);
    }
    const struct timespec grace = {.tv_nsec = 25000000};
    nanosleep(&grace, NULL);
    for (int i = 0; i < count; ++i)
        if (jobs[i].pid > 0) (void)kill(-jobs[i].pid, SIGKILL);
    for (;;) {
        pid_t child = waitpid(-1, NULL, 0);
        if (child > 0 || (child < 0 && errno == EINTR)) continue;
        break;
    }
}

#include "music-search-http.inc"

static int migu_recording_identity(const char *workspace, const char *title, char artist[161]);

enum { RACE_RESOLVE_SECOND_KIB = 28672, RACE_RESOLVE_THIRD_KIB = 33792 };

static unsigned race_memory_field(const char *info, const char *field) {
    const char *value = strstr(info, field);
    unsigned amount = 0;
    if (value) (void)sscanf(value + strlen(field), "%u", &amount);
    return amount;
}

static int race_resolve_headroom(int active) {
    char info[3072];
    int fd = open("/proc/meminfo", O_RDONLY | O_CLOEXEC);
    if (fd < 0) return 0;
    ssize_t size = read(fd, info, sizeof(info) - 1);
    close(fd);
    if (size <= 0) return 0;
    info[size] = '\0';
    unsigned memory = race_memory_field(info, "\nMemAvailable:");
    unsigned swap = race_memory_field(info, "\nSwapFree:");
    unsigned free_pages = race_memory_field(info, "MemFree:");
    unsigned cma = race_memory_field(info, "\nCmaFree:");
    if (cma > free_pages) return 0;
    unsigned free_non_cma = free_pages - cma;
    if (active == 2)
        return memory >= RACE_RESOLVE_THIRD_KIB && swap >= 8192 && free_non_cma >= 11264;
    return memory >= RACE_RESOLVE_SECOND_KIB && swap >= 8192 && free_non_cma >= 8192;
}

/* Interleave the two texts before adding handles to the shared curl
 * connection budget so a full set of slow exact searches cannot queue the
 * entire correction branch behind itself. */
static void race_interleave(struct candidate *jobs, int count) {
    struct candidate ordered[RACE_LIMIT];
    int output = 0;
    for (int i = 0; i < count; ++i) {
        if (jobs[i].corrected) continue;
        ordered[output++] = jobs[i];
        for (int j = 0; j < count; ++j)
            if (jobs[j].corrected && !strcmp(jobs[i].route, jobs[j].route)) {
                ordered[output++] = jobs[j];
                break;
            }
    }
    memcpy(jobs, ordered, (size_t)count * sizeof(*jobs));
}

static int race_read_identity(const char *workspace, struct candidate *jobs, int count, int corrected) {
    for (int i = 0; i < count; ++i) {
        if (jobs[i].corrected != corrected || !jobs[i].started) continue;
        char path[448];
        int size = snprintf(path, sizeof(path), "%s/%s.identity", workspace, jobs[i].key);
        if (size > 0 && (size_t)size < sizeof(path) && !access(path, F_OK)) return 1;
    }
    return 0;
}

static int catalog_race(char **args, int live, int correction) {
    if (strlen(args[3]) != 36 || !race_current(args[2], args[3])) return 5;
    int first_ready = !strcmp(args[6], "first_ready");
    int bili_first = !strcmp(args[6], "bili_first");
    if (!first_ready && !bili_first && strcmp(args[6], "lx_first")) return 2;
    struct candidate jobs[RACE_LIMIT];
    int count = race_routes(args[11], jobs);
    if (!count) return 2;
    int corrected_jobs = 0;
    for (int i = 0; i < count; ++i) {
        if (!jobs[i].corrected) continue;
        int declared = 0;
        for (int j = 0; j < count; ++j)
            if (!jobs[j].corrected && !strcmp(jobs[i].route, jobs[j].route)) declared = 1;
        if (!declared) return 2;
        ++corrected_jobs;
    }
    if (corrected_jobs && (!correction ||
        (strcmp(args[7], "song") && strcmp(args[7], "search") && strcmp(args[7], "album-song")) ||
        (*args[10] && (strcmp(args[7], "album-song") || !*args[14])) ||
        !*args[13] || strlen(args[13]) > 160 || strlen(args[14]) > 160 ||
        (!strcmp(args[8], args[13]) && !strcmp(args[9], args[14])))) return 2;
    int fast = live == 2;
    if (fast) {
        const struct fast_asr_pair *pair = fast_asr_find(args[8], args[9]);
        if (!first_ready || strcmp(args[7], "song") || *args[10] || !corrected_jobs ||
            !pair || strcmp(pair->title, args[13]) || strcmp(pair->artist, args[14])) return 2;
        race_interleave(jobs, count);
    }
    int literal_title = corrected_jobs && !*args[14];
    if (literal_title) {
        char combined[161];
        int n = snprintf(combined, sizeof(combined), "%s的%s", args[9], args[8]);
        if (strcmp(args[7], "song") || !*args[9] || n < 0 ||
            (size_t)n >= sizeof(combined) || strcmp(combined, args[13])) return 2;
        /* The whole spoken title is just as exact as a verified artist/title
         * split. Its workers may compete for the same single decoder. */
        for (int i = 0; i < count; ++i) jobs[i].fallback = 0;
        corrected_jobs = 0;
    }

    /* Reap failing grandchildren here when losing workers are cancelled. */
    race_interrupted = 0;
    if (prctl(PR_SET_CHILD_SUBREAPER, 1, 0, 0, 0)) return 6;
    struct sigaction stop = {.sa_handler = race_stop};
    sigemptyset(&stop.sa_mask);
    sigaction(SIGTERM, &stop, NULL);
    sigaction(SIGINT, &stop, NULL);
    sigaction(SIGHUP, &stop, NULL);

    struct race_network net = {0};
    if (live && (strlen(args[8]) > 160 || strlen(args[9]) > 160 ||
                 !race_fetch_begin(&net, jobs, count, args))) return 6;
    int winner = -1, backup = -1, ranked_backup = -1, ambiguous = 0, use_correction = 0;
    int correction_ready = -1, last_branch = -1;
    int64_t correction_until = 0;
    static const char backup_prefix[] = "@ranked-backup\t";
    char inferred_artist[161];
    int identity_index = -1, lyric_index = -1;
    char lyric_base[161], lyric_hint[161];
    if (live && *args[9] && qishui_lyric_request(args[8], lyric_base, lyric_hint))
        for (int i = 0; i < count; ++i)
            if (!jobs[i].corrected && !strcmp(jobs[i].route, "qs")) lyric_index = i;
    int64_t started_at = monotonic_ms();
    int64_t deadline = started_at + RACE_TIMEOUT_MS, next_headroom_check = started_at;
    int64_t last_launch = started_at;
    if (!live) {
        for (int i = 0; i < count; ++i)
            if (!jobs[i].fallback) race_worker(&jobs[i], args);
    } else if (!first_ready && !*args[9]) {
        for (int i = 0; i < count; ++i)
            if (!strcmp(jobs[i].route, "mg")) identity_index = i;
    }

    while (!race_interrupted && race_current(args[2], args[3])) {
        int64_t now = monotonic_ms();
        if (fast && race_read_identity(args[5], jobs, count, 0) &&
            race_read_identity(args[5], jobs, count, 1)) {
            ambiguous = 1;
            break;
        }
        if (correction_ready >= 0 && now >= correction_until) {
            winner = correction_ready;
            break;
        }
        int64_t remaining = deadline - now;
        if (remaining <= 0) {
            for (int i = 0; i < count; ++i)
                if (!jobs[i].finished) fprintf(stderr, "music-search %s timeout stage=%s\n",
                    jobs[i].key, jobs[i].started ? "preflight" : jobs[i].metadata_ready ? "queued" : "search");
            winner = correction_ready >= 0 ? correction_ready : backup >= 0 ? backup : ranked_backup;
            break;
        }
        if (live) {
            race_fetch_step(&net, jobs, count);
            if (identity_index >= 0) {
                struct candidate *identity = &jobs[identity_index];
                if (identity->metadata_ready) {
                    int found = migu_recording_identity(args[5], args[8], inferred_artist);
                    if (found == 2) { ambiguous = 1; break; }
                    if (found == 1) args[9] = inferred_artist;
                    identity_index = -1;
                } else if (identity->finished) {
                    identity_index = -1;
                }
            }
            /* At most three lightweight resolvers. The shared PCM lock
             * still admits only one decoder preflight. */
            int active = 0;
            for (int i = 0; i < count; ++i) active += race_worker_active(&jobs[i]);
            if (!active && lyric_index >= 0 && !jobs[lyric_index].finished &&
                !jobs[lyric_index].started && jobs[lyric_index].metadata_ready) {
                race_worker(&jobs[lyric_index], args);
                active = race_worker_active(&jobs[lyric_index]);
            }
            int ready = -1;
            int want_parallel = active > 0 && active < 3 && first_ready &&
                (fast || !use_correction) && identity_index < 0 && lyric_index < 0 &&
                (active < 2 || now - last_launch >= 150);
            int reserve_other_text = 0;
            if (fast && active == 1 && correction_ready < 0 && now - last_launch < 180)
                for (int i = 0; i < count; ++i)
                    if (!jobs[i].finished && !jobs[i].started && jobs[i].corrected != last_branch) {
                        reserve_other_text = 1;
                        break;
                    }
            for (int i = 0; i < count; ++i) {
                if (reserve_other_text && jobs[i].corrected == last_branch) continue;
                if ((!fast && jobs[i].fallback != use_correction) || jobs[i].finished ||
                    jobs[i].started || !jobs[i].metadata_ready ||
                    (correction_ready >= 0 && jobs[i].corrected)) continue;
                const char *route = jobs[i].route;
                if ((!active || want_parallel) && identity_index < 0) {
                    /* The Bilibili worker may wait for the Qishui lyric
                     * answer. Never let it occupy the only worker first. */
                    if (!jobs[i].corrected && !strcmp(route, "bilibili") && lyric_index >= 0 &&
                        !jobs[lyric_index].finished) continue;
                    int different = fast && jobs[i].corrected != last_branch;
                    int current_different = ready >= 0 && fast && jobs[ready].corrected != last_branch;
                    if (ready < 0 || different > current_different ||
                        (different == current_different && first_ready &&
                         jobs[i].ready_order < jobs[ready].ready_order))
                        ready = i;
                }
            }
            if (ready >= 0 && want_parallel) {
                int64_t tick = monotonic_ms();
                if (tick < next_headroom_check) ready = -1;
                else {
                    next_headroom_check = tick + 250;
                    if (!race_resolve_headroom(active)) ready = -1;
                }
            }
            if (ready >= 0) {
                fprintf(stderr, "music-search %s worker-start ms=%lld active=%d\n", jobs[ready].key,
                        (long long)(monotonic_ms() - started_at), active + 1);
                race_worker(&jobs[ready], args);
                last_branch = jobs[ready].corrected;
                last_launch = monotonic_ms();
            }
        }
        struct pollfd poll_jobs[RACE_LIMIT];
        int pending = 0, primary = 0;
        for (int i = 0; i < count; ++i) {
            int in_tier = fast || jobs[i].fallback == use_correction;
            poll_jobs[i] = (struct pollfd){.fd = in_tier ? jobs[i].input : -1, .events = POLLIN};
            if (in_tier && !jobs[i].finished) {
                ++pending;
                if ((!strcmp(jobs[i].route, "bilibili")) == bili_first) ++primary;
            }
        }
        if (!pending && !fast && !use_correction && corrected_jobs && backup < 0) {
            /* Corrected metadata is fetched early but cannot reserve a
             * decoder until every exact recording has failed. */
            use_correction = 1;
                    if (!live)
                for (int i = 0; i < count; ++i)
                    if (jobs[i].fallback) race_worker(&jobs[i], args);
            continue;
        }
        if (!pending || (!primary && backup >= 0)) {
            winner = correction_ready >= 0 ? correction_ready : backup >= 0 ? backup : ranked_backup;
            break;
        }
        int event = poll(poll_jobs, (nfds_t)count, remaining < 15 ? (int)remaining : 15);
        if (event < 0 && errno == EINTR) continue;
        if (event < 0) break;
        for (int i = 0; i < count; ++i) {
            if (!poll_jobs[i].revents) continue;
            int preferred = (!strcmp(jobs[i].route, "bilibili")) == bili_first;
            if (race_result(&jobs[i])) {
                const size_t prefix_size = sizeof(backup_prefix) - 1;
                if (jobs[i].size > prefix_size &&
                    !memcmp(jobs[i].result, backup_prefix, prefix_size)) {
                    jobs[i].size -= prefix_size;
                    memmove(jobs[i].result, jobs[i].result + prefix_size, jobs[i].size);
                    if (ranked_backup < 0) ranked_backup = i;
                    continue;
                }
                if (jobs[i].size == sizeof("@ambiguous\n") - 1 &&
                    !memcmp(jobs[i].result, "@ambiguous\n", sizeof("@ambiguous\n") - 1)) {
                    ambiguous = 1;
                    break;
                }
                if (fast) {
                    if (race_read_identity(args[5], jobs, count, !jobs[i].corrected)) {
                        ambiguous = 1;
                        break;
                    }
                    if (jobs[i].corrected) {
                        correction_ready = i;
                        correction_until = monotonic_ms() + 300;
                        continue;
                    }
                }
                if (first_ready || preferred) { winner = i; break; }
                if (backup < 0) backup = i;
            }
        }
        if (winner >= 0 || ambiguous) break;
    }
    race_fetch_end(&net, count);
    race_dispose(jobs, count);
    if (race_interrupted || !race_current(args[2], args[3])) return 5;
    if (ambiguous) return 13;
    if (winner < 0) return 1;
    const struct candidate *source = &jobs[winner];
    if (printf("%s\t", source->key) < 0 ||
        fwrite(source->result, 1, source->size, stdout) != source->size) return 6;
    return 0;
}

static int read_catalogue(const char *const options[], int timeout, const char *config) {
    int pipefd[2], config_fd[2] = {-1, -1};
    if (pipe(pipefd)) return 0;
    if (config) {
        size_t bytes = strlen(config);
        if (pipe(config_fd) || write(config_fd[1], config, bytes) != (ssize_t)bytes) {
            close(pipefd[0]);
            close(pipefd[1]);
            if (config_fd[0] >= 0) { close(config_fd[0]); close(config_fd[1]); }
            return 0;
        }
        close(config_fd[1]);
    }
    pid_t pid = fork();
    if (pid == 0) {
        if (dup2(pipefd[1], STDOUT_FILENO) < 0) _exit(126);
        close(pipefd[0]);
        close(pipefd[1]);
        if (config_fd[0] >= 0) {
            if (dup2(config_fd[0], STDIN_FILENO) < 0) _exit(126);
            if (config_fd[0] != STDIN_FILENO) close(config_fd[0]);
        }
        const char *args[28] = {
            "curl", "-qfsS", "--proto", "=https", "--connect-timeout", "1",
            "--max-time", timeout == 1 ? "1" : timeout == 2 ? "2" : "4", "--max-filesize", "131072", "-A", "Mozilla/5.0", "-G"
        };
        size_t pos = 13;
        while (*options && pos + 1 < sizeof(args) / sizeof(args[0])) args[pos++] = *options++;
        args[pos] = NULL;
        execv("/usr/bin/curl", (char *const *)args);
        _exit(126);
    }
    close(pipefd[1]);
    if (config_fd[0] >= 0) close(config_fd[0]);
    size_t size = 0;
    while (pid > 0 && size < sizeof(input)) {
        ssize_t got = read(pipefd[0], input + size, sizeof(input) - size);
        if (got < 0 && errno == EINTR) continue;
        if (got <= 0) break;
        size += (size_t)got;
    }
    close(pipefd[0]);
    if (pid < 0) return 0;
    if (size > INPUT_LIMIT) (void)kill(pid, SIGKILL);
    int status = 0;
    pid_t done;
    do { done = waitpid(pid, &status, 0); } while (done < 0 && errno == EINTR);
    return done == pid && WIFEXITED(status) && WEXITSTATUS(status) == 0 ? (int)size : 0;
}

static int node_child(const xz_json_doc *json, int parent, xz_json_type type) {
    return parent >= 0 && json->tokens[parent].type == type ? json->tokens[parent].first_child : -1;
}

static int unpack_number(const xz_json_doc *json, int node, char *out, size_t capacity) {
    if (node < 0) return 0;
    const xz_json_token *value = &json->tokens[node];
    if (value->type == XZ_JSON_STRING) {
        if (xz_json_decode_token(json, node, out, capacity)) return 0;
    } else if (value->type == XZ_JSON_PRIMITIVE) {
        size_t bytes = value->end - value->start;
        if (bytes >= capacity) return 0;
        memcpy(out, json->source + value->start, bytes);
        out[bytes] = 0;
    } else return 0;
    return *out && strspn(out, "0123456789") == strlen(out);
}

static int name_field(const xz_json_doc *json, int node, const char *key, char out[161]) {
    if (xz_json_get_string(json, node, key, out, 161) || !*out) return 0;
    for (const unsigned char *c = (const unsigned char *)out; *c; ++c)
        if (*c < 32 || *c == 127) return 0;
    return 1;
}

static void qishui_title_key(const char *name, char out[161]) {
    while (*name) {
        if (!strncmp(name, "（", 3) || !strncmp(name, "）", 3)) { name += 3; continue; }
        unsigned char c = (unsigned char)*name++;
        if (!isspace(c) && c != '(' && c != ')') *out++ = (char)tolower(c);
    }
    *out = 0;
}

static int qishui_cdn(const char *url) {
    if (strncmp(url, "https://", 8) || strpbrk(url, " \r\n\t\"\\")) return 0;
    const char *host = url + 8, *end = strchr(host, '/');
    if (!end || end == host || (size_t)(end - host) != strspn(host, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.-"))
        return 0;
    static const char *const domains[] = {".douyinvod.com", ".douyin.com", ".qishui.com", ".bytecdn.cn"};
    for (size_t i = 0; i < sizeof(domains) / sizeof(domains[0]); i++) {
        size_t n = strlen(domains[i]);
        if ((size_t)(end - host) > n && !strncasecmp(end - n, domains[i], n)) return 1;
    }
    return 0;
}

static int qishui_unprotected(const xz_json_doc *json, int node) {
    /* The public response sometimes represents absent fields with null or "". */
    static const char *const fields[] = {"play_auth", "spade_a"};
    for (size_t i = 0; i < sizeof(fields) / sizeof(fields[0]); i++) {
        int pos = xz_json_object_get(json, node, fields[i]);
        if (pos < 0) continue;
        const xz_json_token *tok = &json->tokens[pos];
        size_t len = tok->end - tok->start;
        const char *value = json->source + tok->start;
        if ((len == 4 && !memcmp(value, "null", 4)) ||
            (len == 2 && !memcmp(value, "\"\"", 2))) continue;
        return 0;
    }
    return 1;
}

static int qishui_duration(const xz_json_doc *json, int root, int expected) {
    int node = xz_json_object_get(json, root, "video_duration");
    if (node < 0 || json->tokens[node].type != XZ_JSON_PRIMITIVE) return 0;
    const xz_json_token *value = &json->tokens[node];
    size_t bytes = value->end - value->start;
    char text[17], *end;
    if (!bytes || bytes >= sizeof(text)) return 0;
    memcpy(text, json->source + value->start, bytes);
    text[bytes] = 0;
    if (strspn(text, "0123456789.") != bytes) return 0;
    double seconds = strtod(text, &end);
    return *end == 0 && seconds * 1000 >= expected - 2500 && seconds * 1000 <= expected + 2500;
}

/* Split a spoken lyric cue only at a known title boundary; the cue must
 * still be present in the identified track's own lyric before any playback. */
static int qishui_lyric_request(const char *title, char base[161], char hint[161]) {
    char normalized[NUMBER_TITLE_CAP], key[161];
    const char *source = number_title(title, normalized) ? normalized : title;
    qishui_title_key(source, key);
    const char *boundary = strstr(key, "万字");
    if (!boundary) return 0;
    boundary += strlen("万字");
    size_t tail = strlen(boundary), bytes = (size_t)(boundary - key);
    if (bytes < strlen("一万字") || tail < 9 || tail > 96 ||
        strstr(boundary, "现场") || strstr(boundary, "合唱") || strstr(boundary, "改编") ||
        strstr(boundary, "伴奏") || strstr(boundary, "纯音") || strstr(boundary, "版") ||
        strstr(boundary, "live") || strstr(boundary, "dj")) return 0;
    memcpy(base, key, bytes);
    base[bytes] = 0;
    strcpy(hint, boundary);
    return 1;
}


/* Suggestions carry an ID and a display string, but generally no structured
 * credit. Use only anchored credits to rank details, then verify the
 * complete recording metadata before any playback. */
static int qishui_suggestion_rank(char label[161], const char *title, const char *artist) {
    if (!*artist) return 1;
    if (artist_title_pair(label, artist, title)) return 3;
    char *start = label, *end = label + strlen(label);
    size_t artist_bytes = strlen(artist);
    int has_credit = 0;
    if ((size_t)(end - start) > artist_bytes &&
        credit_matches(start, start + artist_bytes, artist) && start[artist_bytes] == ' ') {
        start += artist_bytes + 1;
        start += strspn(start, " -");
        has_credit = 1;
    } else {
        char *split = strstr(start, " - ");
        if (split && credit_matches(split + 3, end, artist)) {
            end = split;
            has_credit = 1;
        }
        char *paren = strstr(start, "(");
        size_t open = 1, close = 1;
        if (!paren) { paren = strstr(start, "（"); open = close = 3; }
        if (!has_credit && paren && (size_t)(end - paren) > open + close &&
            !memcmp(end - close, close == 1 ? ")" : "）", close) &&
            credit_matches(paren + open, end - close, artist)) {
            end = paren;
            has_credit = 1;
        }
    }
    while (end > start && end[-1] == ' ') --end;
    *end = 0;
    char actual[161], desired[161], base[161], hint[161];
    qishui_title_key(start, actual);
    qishui_title_key(title, desired);
    if (!*actual) return 1;
    if (equivalent_title(actual, desired)) return 3;
    if (same_title_sound(actual, desired) ||
        (qishui_lyric_request(title, base, hint) && equivalent_title(actual, base))) return 2;
    return has_credit ? 0 : 1;
}

struct qishui_suggestion { char id[21]; int rank; };

static int lookup_qishui_ids(size_t size, const char *title, const char *artist,
                             struct qishui_suggestion candidates[SEARCH_TRACKS]) {
    if (!size || size > INPUT_LIMIT || xz_json_parse(&doc, input, size)) return 0;
    int list = xz_json_object_get(&doc, doc.root, "sugs"), count = 0;
    for (int i = node_child(&doc, list, XZ_JSON_ARRAY); i >= 0 && count < SEARCH_TRACKS;
         i = doc.tokens[i].next_sibling) {
        int entity = xz_json_object_get(&doc, i, "entity");
        int track = xz_json_object_get(&doc, entity, "track");
        char id[21], label[161];
        if (!unpack_number(&doc, xz_json_object_get(&doc, track, "id"), id, sizeof(id)) ||
            id[0] == '0') continue;
        int j = 0;
        while (j < count && strcmp(candidates[j].id, id)) ++j;
        int rank = name_field(&doc, i, "suggestion", label)
            ? qishui_suggestion_rank(label, title, artist) : 1;
        if (j < count && candidates[j].rank >= rank) continue;
        if (j == count) ++count;
        while (j > 0 && candidates[j - 1].rank < rank) {
            candidates[j] = candidates[j - 1];
            --j;
        }
        strcpy(candidates[j].id, id);
        candidates[j].rank = rank;
    }
    return count;
}

static int qishui_has_lyric(const char *hint) {
    char lyric[8193];
    int node = xz_json_object_get(&doc, doc.root, "lyric");
    if (xz_json_get_string(&doc, node, "content", lyric, sizeof(lyric))) return 0;
    const char *read = lyric;
    char *write = lyric;
    static const char *const skips[] = {"，", "。", "！", "？", "、", "（", "）"};
    while (*read) {
        if (*read == '[' || *read == '<') {
            size_t length = strspn(read + 1, "0123456789:.,");
            if (length && read[length + 1] == (*read == '[' ? ']' : '>')) {
                read += length + 2;
                continue;
            }
        }
        if (isspace((unsigned char)*read)) { ++read; continue; }
        size_t skip = 0;
        for (size_t i = 0; i < sizeof(skips)/sizeof(skips[0]); ++i)
            if (!strncmp(read, skips[i], strlen(skips[i]))) { skip = strlen(skips[i]); break; }
        if (skip) { read += skip; continue; }
        *write++ = *read++;
    }
    *write = 0;
    return strstr(lyric, hint) != NULL;
}

struct qishui_match {
    char id[21], title[161], artist[161], endpoint[10], url[3501];
    int duration;
};

static int qishui_match_track(size_t size, const char *id, const char *endpoint,
                             const char *title, const char *artist, const char *album,
                             struct qishui_match *match, int phonetic) {
    /* 0: no useful metadata; -1: verified unrelated; 1..3: matched identity.
     * A matched identity can still have an empty URL because only a trial exists. */
    if (!size || size > INPUT_LIMIT || strlen(title) > 160 || xz_json_parse(&doc, input, size)) return 0;
    int status = xz_json_object_get(&doc, doc.root, "status_code");
    char code[12];
    if (status >= 0 && (!unpack_number(&doc, status, code, sizeof(code)) || strcmp(code, "0"))) return 0;
    int track_node = xz_json_object_get(&doc, doc.root, "track"), duration;
    char actual_id[21], actual_title[161], actual_artist[161] = "", name[161], left[161], right[161];
    if (!unpack_number(&doc, xz_json_object_get(&doc, track_node, "id"), actual_id, sizeof(actual_id)) ||
        strcmp(id, actual_id) || !name_field(&doc, track_node, "name", actual_title) ||
        xz_json_get_int(&doc, track_node, "duration", &duration) || duration < 5000 || duration > 900000)
        return 0;
    qishui_title_key(actual_title, left);
    qishui_title_key(title, right);
    if (!*right && !*artist && !*album) return 0;
    int exact = !*right || equivalent_title(left, right);
    int strength = exact ? 1 : 0;
    if (!exact && phonetic && *artist) {
        char base[161], hint[161];
        if (qishui_lyric_request(title, base, hint) && equivalent_title(left, base) &&
            qishui_has_lyric(hint)) strength = 3;
        else if (phonetic == 1 && same_title_sound(right, left)) strength = 2;
    }
    if (!strength) return -1;
    if (*album && (!name_field(&doc, xz_json_object_get(&doc, track_node, "album"), "name", name)
                   || strcmp(name, album))) return -1;
    int credits = xz_json_object_get(&doc, track_node, "artists");
    int matched = 0, performers = 0;
    for (int i = node_child(&doc, credits, XZ_JSON_ARRAY); i >= 0; i = doc.tokens[i].next_sibling) {
        if (!name_field(&doc, i, "name", name)) return 0;
        performers++;
        if (!*actual_artist || !strcmp(name, artist)) strcpy(actual_artist, name);
        if (!strcmp(name, artist)) matched = 1;
    }
    if (!*actual_artist || (*artist && !matched) || performers != 1) return -1;
    *match = (struct qishui_match){.duration = duration};
    strcpy(match->id, id);
    strcpy(match->title, actual_title);
    strcpy(match->artist, actual_artist);
    strcpy(match->endpoint, endpoint);

    static char media[12289];
    int player = xz_json_object_get(&doc, doc.root, "track_player");
    if (xz_json_get_string(&doc, player, "video_model", media, sizeof(media)) ||
        xz_json_parse(&doc, media, strlen(media)) ||
        !qishui_unprotected(&doc, doc.root) || !qishui_duration(&doc, doc.root, duration)) return strength;
    int list = xz_json_object_get(&doc, doc.root, "video_list"), best_rate = -1;
    char best[3501] = "", url[3501];
    for (int i = node_child(&doc, list, XZ_JSON_ARRAY); i >= 0; i = doc.tokens[i].next_sibling) {
        int meta = xz_json_object_get(&doc, i, "video_meta"), rate = 0;
        if (!qishui_unprotected(&doc, i) || !qishui_unprotected(&doc, meta) ||
            xz_json_get_string(&doc, i, "main_url", url, sizeof(url)) || !qishui_cdn(url)) continue;
        if (xz_json_get_int(&doc, meta, "bitrate", &rate) || rate < 0) rate = 0;
        if (rate > best_rate) { best_rate = rate; strcpy(best, url); }
    }
    strcpy(match->url, best);
    return strength;
}

static int qishui_print_match(const struct qishui_match *match) {
    return printf("qishui:%s\t%d\t洛雪·汽水音乐\t%s\t%s\tfull\t%s\n%s\n",
                  match->id, match->duration, match->title, match->artist, match->endpoint,
                  match->url) > 0;
}

static int emit_qishui_track(size_t size, const char *id, const char *endpoint,
                             const char *title, const char *artist, const char *album) {
    struct qishui_match match;
    return qishui_match_track(size, id, endpoint, title, artist, album, &match, 0) == 1 &&
        *match.url && qishui_print_match(&match);
}

static int cached_catalogue(const char *path) {
    int fd = open(path, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK);
    if (fd < 0) return 0;
    size_t total = 0;
    while (total < sizeof(input)) {
        ssize_t count = read(fd, input + total, sizeof(input)-total);
        if (count < 0 && errno == EINTR) continue;
        if (count <= 0) break;
        total += (size_t)count;
    }
    close(fd);
    return total <= INPUT_LIMIT ? (int)total : 0;
}

struct identity_projection {
    char title[161], artist[161], key[161];
    size_t offset;
    int row, list, ambiguous, incomplete;
};

static int identity_token(void *opaque, int index, xz_json_type type,
                          size_t start, size_t end, int parent) {
    struct identity_projection *identity = opaque;
    (void)end;
    if (!parent && type == XZ_JSON_ARRAY) identity->list = index;
    if (identity->list > 0 && parent == identity->list && type == XZ_JSON_OBJECT) {
        identity->row = index;
        identity->offset = start;
    }
    return 0;
}

static int identity_close(void *opaque, int index, size_t end) {
    struct identity_projection *identity = opaque;
    if (index != identity->row) return 0;
    identity->row = -1;
    size_t start = identity->offset;
    /* A search response can contain thousands of unrelated metadata tokens.
     * Keep only the current track's working JSON document. */
    if (end <= start || xz_json_parse(&doc, input + start, end - start)) {
        identity->incomplete = 1;
        return 0;
    }
    char name[161], key[161];
    if (!name_field(&doc, doc.root, "songName", name)) return 0;
    qishui_title_key(name, key);
    if (!equivalent_title(key, identity->title)) return 0;
    int singer = node_child(&doc, xz_json_object_get(&doc, doc.root, "singerList"), XZ_JSON_ARRAY);
    if (singer < 0 || !name_field(&doc, singer, "name", name)) { identity->incomplete = 1; return 0; }
    if (doc.tokens[singer].next_sibling >= 0) { identity->ambiguous = 1; return 0; }
    track_key(name, key);
    if (!*key) { identity->incomplete = 1; return 0; }
    if (*identity->key && strcmp(identity->key, key)) { identity->ambiguous = 1; return 0; }
    strcpy(identity->key, key);
    strcpy(identity->artist, name);
    return 0;
}

/* Establish the recording before checking whether its stream is playable. */
static int migu_identity_rows(size_t size, const char *title, char artist[161]) {
    static const char prefix[] = "{\"songs\":";
    if (!size || size > INPUT_LIMIT - sizeof(prefix) || strlen(title) > 160) return 0;
    /* The shared visitor accepts object roots. Wrap the provider's root
     * array without losing its bounds or allocating a second response. */
    memmove(input + sizeof(prefix) - 1, input, size);
    memcpy(input, prefix, sizeof(prefix) - 1);
    input[size + sizeof(prefix) - 1] = '}';
    struct identity_projection identity = {.row = -1, .list = -1};
    qishui_title_key(title, identity.title);
    xz_json_events events = {&identity, search_byte, identity_token, identity_close};
    if (xz_json_visit(&events, size + sizeof(prefix)) || identity.list < 0) return 0;
    if (identity.ambiguous) return 2;
    if (!*identity.artist || identity.incomplete) return 0;
    strcpy(artist, identity.artist);
    return 1;
}

static int migu_recording_identity(const char *workspace, const char *title, char artist[161]) {
    char path[448];
    int n = snprintf(path, sizeof(path), "%s/mg.http", workspace);
    if (n <= 0 || (size_t)n >= sizeof(path)) return 0;
    return migu_identity_rows((size_t)cached_catalogue(path), title, artist);
}

static void publish_qishui_lyric(const char *cached, const char *title) {
    static const char root[] = "/tmp/lx06-online-music/race.";
    static const char response[] = "/qs.http";
    char path[448], pending[448];
    if (!cached || strncmp(cached, root, sizeof(root) - 1)) return;
    size_t n = strlen(cached);
    if (n != sizeof(root) - 1 + 8 + sizeof(response) - 1 ||
        strcmp(cached + n - (sizeof(response) - 1), response)) return;
    n -= sizeof(response) - 1;
    int to = snprintf(path, sizeof(path), "%.*s/qs.lyric", (int)n, cached);
    int tmp = snprintf(pending, sizeof(pending), "%.*s/qs.lyric.new", (int)n, cached);
    if (to <= 0 || (size_t)to >= sizeof(path) || tmp <= 0 || (size_t)tmp >= sizeof(pending)) return;
    int fd = open(pending, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW, 0600);
    if (fd < 0) return;
    size_t bytes = strlen(title);
    int ok = bytes <= 160 && write(fd, title, bytes) == (ssize_t)bytes && write(fd, "\n", 1) == 1;
    if (close(fd)) ok = 0;
    if (!ok || rename(pending, path)) (void)unlink(pending);
}

static int qishui_search(const char *title, const char *artist, const char *album, const char *endpoint, const char *cached, int phonetic) {
    if ((!*title && !*artist && !*album) || strlen(title) > 160 || strlen(artist) > 160 || strlen(album) > 160 ||
        (strcmp(endpoint, "track") && strcmp(endpoint, "track_v2"))) return 2;
    char query[325], normalized[NUMBER_TITLE_CAP];
    const char *qtitle = number_title(title, normalized) ? normalized : title;
    if (!*qtitle) qtitle = album;
    snprintf(query, sizeof(query), "q=%s%s%s", artist, *artist && *qtitle ? " " : "", qtitle);
    const char *suggest[] = {"--data-urlencode", query, "--data-urlencode", "sug_scene=search_sug",
                            "https://api.qishui.com/luna/sug", NULL};
    struct qishui_suggestion candidates[SEARCH_TRACKS];
    int64_t start = monotonic_ms();
    int bytes = cached ? cached_catalogue(cached) : read_catalogue(suggest, 2, NULL);
    if (bytes <= 0) return 6;
    int count = lookup_qishui_ids((size_t)bytes, title, artist, candidates);
    struct qishui_match approximate = {0};
    char near_title[161] = "";
    int near_conflict = 0, exact_seen = 0;
    for (int i = 0; i < count && monotonic_ms() - start < 6500; i++) {
        if (!candidates[i].rank && *approximate.url && !near_conflict) break;
        const char *route = endpoint;
        for (int attempt = 0; attempt < 2 && monotonic_ms() - start < 6500; attempt++) {
            char parameter[30], url[64];
            snprintf(parameter, sizeof(parameter), "track_id=%.20s", candidates[i].id);
            snprintf(url, sizeof(url), "https://api.qishui.com/luna/h5/%s", route);
            const char *detail[] = {"--data-urlencode", parameter, "--data-urlencode", "device_platform=web", url, NULL};
            bytes = read_catalogue(detail, 1, NULL);
            struct qishui_match match;
            int found = qishui_match_track((size_t)bytes, candidates[i].id, route, title, artist, album, &match, phonetic);
            /* Both endpoints describe the same ID. An explicitly unrelated
             * title or credit never warrants fetching that ID a second time. */
            if (found < 0) break;
            if (found == 1) {
                exact_seen = 1;
                /* The catalogue returned these exact-name suggestions in
                 * ranked order. Stop at its first complete recording. */
                if (*match.url) return qishui_print_match(&match) ? 0 : 6;
            } else if (found >= 2) {
                if (found == 3) publish_qishui_lyric(cached, match.title);
                char key[161];
                qishui_title_key(match.title, key);
                if (*near_title && strcmp(near_title, key)) near_conflict = 1;
                strcpy(near_title, key);
                if (*match.url) {
                    if (!*approximate.url) approximate = match;
                    break;
                }
            }
            route = !strcmp(route, "track") ? "track_v2" : "track";
        }
    }
    if (!exact_seen && !near_conflict && *approximate.url) return qishui_print_match(&approximate) ? 0 : 6;
    return exact_seen ? 12 : 1;
}

static int bili_search_config(const char *path, char config[2080]) {
    int fd = open(path, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK);
    if (fd < 0) return 0;
    struct stat info;
#ifdef __arm__
    extern int __fxstat(int, int, struct stat *);
    int ok = !__fxstat(3, fd, &info);
#else
    int ok = !fstat(fd, &info);
#endif
    char cookie[2051];
    ssize_t n = ok && S_ISREG(info.st_mode) && info.st_uid == geteuid() &&
        (info.st_mode & 07777) == 0600 ? read(fd, cookie, sizeof(cookie) - 1) : -1;
    close(fd);
    if (n > 0 && cookie[n - 1] == '\n') n--;
    if (n < 1 || n > 2048) return 0;
    cookie[n] = 0;
    static const char allowed[] = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz%_,=.+/; -";
    const char *session = strstr(cookie, "; SESSDATA=");
    if (strspn(cookie, allowed) != (size_t)n ||
        strncmp(cookie, "DedeUserID=", 11) || !session || !session[11]) return 0;
    snprintf(config, 2080, "header = \"Cookie: %.2048s\"\n", cookie);
    return 1;
}

static int bili_direct_search(const char *path, const char *mode, const char *title, const char *artist) {
    if ((strcmp(mode, "song") && strcmp(mode, "search")) || !*title ||
        strlen(title) > 160 || strlen(artist) > 160) return 2;
    char config[2080], keyword[331];
    if (!bili_search_config(path, config)) return 1;
    snprintf(keyword, sizeof(keyword), "keyword=%.160s%s%.160s", artist, *artist ? " " : "", title);
    const char *query[] = {"--config", "-", "-e", "https://www.bilibili.com/",
        "--data-urlencode", "search_type=video", "--data-urlencode", keyword,
        "https://api.bilibili.com/x/web-interface/wbi/search/type", NULL};
    int size = read_catalogue(query, 4, config);
    return size > 0 ? music_rows((size_t)size, mode, title, artist, NULL) : 6;
}
