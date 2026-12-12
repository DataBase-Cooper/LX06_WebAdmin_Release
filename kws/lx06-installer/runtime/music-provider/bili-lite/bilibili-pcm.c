/* Decode a bounded Bilibili AAC stream into LX06's independent music lane. */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <poll.h>
#include <pthread.h>
#include <sched.h>
#include <signal.h>
#include <stddef.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <sys/ioctl.h>
#include <sys/prctl.h>
#include <sys/resource.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/types.h>
#include <sys/un.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#ifdef __arm__
extern int __fxstat(int, int, struct stat *);
#define stock_fstat(fd, st) __fxstat(3, (fd), (st))
#else
#define stock_fstat(fd, st) fstat((fd), (st))
#endif

/* The worker links the stock ALSA and FDK libraries. Only the public prefix
 * of FDK's CStreamInfo is read, using the same layout on both LX06 revisions. */
typedef struct snd_pcm snd_pcm_t;
typedef struct snd_pcm_sw_params snd_pcm_sw_params_t;
typedef struct snd_ctl snd_ctl_t;
typedef struct snd_ctl_elem_id snd_ctl_elem_id_t;
typedef struct snd_ctl_elem_value snd_ctl_elem_value_t;
struct stream_info { int sample_rate, frame_size, channels; };
extern void *aacDecoder_Open(int, unsigned);
extern int aacDecoder_ConfigRaw(void *, unsigned char *[], const unsigned[]);
extern int aacDecoder_Fill(void *, unsigned char **, const unsigned *, unsigned *);
extern int aacDecoder_DecodeFrame(void *, int16_t *, int, unsigned);
extern const struct stream_info *aacDecoder_GetStreamInfo(void *);
extern void aacDecoder_Close(void *);
extern int snd_pcm_open(snd_pcm_t **, const char *, int, int);
extern int snd_pcm_set_params(snd_pcm_t *, int, int, unsigned, unsigned, int, unsigned);
extern int snd_pcm_get_params(snd_pcm_t *, unsigned long *, unsigned long *);
extern int snd_pcm_sw_params_malloc(snd_pcm_sw_params_t **);
extern void snd_pcm_sw_params_free(snd_pcm_sw_params_t *);
extern int snd_pcm_sw_params_current(snd_pcm_t *, snd_pcm_sw_params_t *);
extern int snd_pcm_sw_params_set_start_threshold(snd_pcm_t *, snd_pcm_sw_params_t *, unsigned long);
extern int snd_pcm_sw_params(snd_pcm_t *, snd_pcm_sw_params_t *);
extern long snd_pcm_writei(snd_pcm_t *, const void *, unsigned long);
extern int snd_pcm_recover(snd_pcm_t *, int, int);
extern int snd_pcm_drop(snd_pcm_t *);
extern int snd_pcm_prepare(snd_pcm_t *);
extern int snd_pcm_drain(snd_pcm_t *);
extern int snd_pcm_close(snd_pcm_t *);
extern int snd_ctl_open(snd_ctl_t **, const char *, int);
extern int snd_ctl_close(snd_ctl_t *);
extern int snd_ctl_elem_id_malloc(snd_ctl_elem_id_t **);
extern void snd_ctl_elem_id_free(snd_ctl_elem_id_t *);
extern void snd_ctl_elem_id_set_interface(snd_ctl_elem_id_t *, int);
extern void snd_ctl_elem_id_set_name(snd_ctl_elem_id_t *, const char *);
extern int snd_ctl_elem_value_malloc(snd_ctl_elem_value_t **);
extern void snd_ctl_elem_value_free(snd_ctl_elem_value_t *);
extern void snd_ctl_elem_value_set_id(snd_ctl_elem_value_t *, const snd_ctl_elem_id_t *);
extern int snd_ctl_elem_read(snd_ctl_t *, snd_ctl_elem_value_t *);
extern long snd_ctl_elem_value_get_integer(const snd_ctl_elem_value_t *, unsigned);

enum { MP4_ADTS = 2, S16_LE = 2, INTERLEAVED = 3, MIXER = 2, CTL_NONBLOCK = 1 };
enum { STREAM_PIPE_BYTES = 128 * 1024, CANDIDATE_PIPE_BYTES = 64 * 1024, STREAM_READ_BYTES = 8 * 1024,
       PCM_QUEUE_SAMPLES = 192 * 1024, LANE_QUEUE_SAMPLES = 64 * 1024,
       PCM_OUT_RATE = 48000, PCM_OUT_CHANNELS = 2,
       PCM_BLOCK_FRAMES = 960, PCM_PREFILL_MS = 320, PROBE_MAX_BYTES = 1280 * 1024,
       SIGNAL_WINDOW_MS = 20, SIGNAL_MAX_MS = 5000, SIGNAL_MIN_RMS = 40,
       PREFLIGHT_DEFAULT_SECONDS = 2, PREFLIGHT_MAX_SECONDS = 5, PROBE_PREFIX_BYTES = 256 * 1024 };

static int state = -1, parent_state = -1;
static unsigned char stream_read_buffer[STREAM_READ_BYTES];
static size_t stream_at, stream_end;
static uint64_t received_bytes, conn_bytes, decoded_frames, expected_ms;
static unsigned origin_index;
/* A quiet intro can exceed the PCM queue before producing audible samples.
 * Retain a bounded encoded prefix so that it can be replayed from byte zero. */
static unsigned char *probe_prefix;
static size_t probe_size, probe_offset;
static int probe_dropped_pcm, probe_replaying;
static int transfer_failed, transfer_code;
static unsigned reconnects, stalled_reconnects;
static uint64_t reconnect_anchor;
static void *decoder;
static snd_pcm_t *playback;
static snd_ctl_t *mixer;
static snd_ctl_elem_value_t *volume;
static unsigned sample_rate, channels;
static uint64_t frames;
static int16_t rs_hist[4][2];
static unsigned rs_primed;
static uint64_t rs_phase;
static unsigned underruns;
static pid_t download_pid;
static pthread_t sink_thread, mix_thread;
static int sink_started, mix_started, stream_done, sink_failed, activated, drain_result = -EIO;
static atomic_int mix_stop, status_error;
static const char *sink_stage = "audio";
static pthread_mutex_t pcm_lock;
static pthread_cond_t pcm_readable = PTHREAD_COND_INITIALIZER;
static pthread_cond_t pcm_writable = PTHREAD_COND_INITIALIZER;
static int16_t pcm_queue[PCM_QUEUE_SAMPLES];
static size_t pcm_read_at, pcm_write_at, pcm_count, queue_capacity = 128 * 1024;
static int gain[2], ref_gain[2], mix_ducked;
static int32_t smooth_gain_fp[2];
static int smooth_gain_init;

enum {
    DIALOGUE_HOLD_MS = 1500,
    WAKE_DUCK_HANDOFF_MS = 4000,
    FADE_DOWN_FRAMES = (PCM_OUT_RATE * 220) / 1000, /* ~220ms smooth fade-down */
    FADE_UP_FRAMES = (PCM_OUT_RATE * 650) / 1000,   /* ~650ms smooth fade-up */
    NORM_ONE = 4096,                                /* Q12 unity gain (1.0x) */
    NORM_TARGET_RMS = 6000,                         /* -14.7 dBFS uniform ReplayGain target */
    NORM_MIN_GAIN = 1638,                           /* 0.40x (-8 dB) max attenuation */
    NORM_MAX_GAIN = 8192,                           /* 2.00x (+6 dB) max boost (cached full-track only) */
    NORM_PREFILL_LOUD_RMS = 7500,                   /* First-play loud-track attenuation threshold */
    NORM_SILENCE_RMS = 300,                         /* -41 dBFS active-audio measurement gate */
    NORM_HIST_BINS = 64,                            /* 512-unit RMS histogram for EBU-R128 gating */
    NORM_MIN_REPORT_BLOCKS = 1150                   /* Require >=24.5s active audio before saving */
};

struct loudness_norm {
    int32_t track_gain_q12;         /* 100% CONSTANT per track from frame 0 to end (ZERO pumping!) */
    uint32_t hist_cnt[NORM_HIST_BINS];
    uint64_t hist_energy[NORM_HIST_BINS];
    unsigned active_blocks;
    unsigned last_reported_blocks;
    int enabled;
};
static struct loudness_norm norm_state = {
    .track_gain_q12 = NORM_ONE,
    .enabled = 1
};

struct dialogue_gain {
    int64_t stock_seen_ms;
    int64_t hold_until_ms;
    uint64_t consumed_wake_ms;
    int active;
    int ever_audible;
    long levels[2];
};
static struct dialogue_gain dialogue = { .stock_seen_ms = -1 };
static int ducked;
static const char *parent_path;
static int fast_handoff, lane_stream;
static int64_t first_input_ms, first_decoded_ms;
static unsigned silent_prefix_frames;
static int prefix_complete;
static int audible;
static uint64_t signal_energy;
static unsigned signal_frames, signal_total_frames, signal_windows;
static uint64_t live_position;
static int live_playing, live_duck;
static int64_t last_write;

static int64_t millis(void)
{
    struct timespec t;
    /* Focus and playlist timestamps are published from /proc/uptime. */
    if (clock_gettime(CLOCK_BOOTTIME, &t)) return -1;
    return (int64_t)t.tv_sec * 1000 + t.tv_nsec / 1000000;
}

static uint64_t position(void)
{
    uint64_t out_ms = frames ? frames * 1000 / PCM_OUT_RATE : 0;
    uint64_t sil_ms = (silent_prefix_frames && sample_rate) ? (uint64_t)silent_prefix_frames * 1000 / sample_rate : 0;
    return frames ? out_ms + sil_ms : 0;
}

static size_t prefill_samples(void)
{
    return (size_t)PCM_OUT_RATE * PCM_OUT_CHANNELS * (fast_handoff ? 200 : PCM_PREFILL_MS) / 1000;
}

static void elevate_audio_thread(void)
{
    struct sched_param sp = { .sched_priority = 5 };
    if (pthread_setschedparam(pthread_self(), SCHED_RR, &sp) != 0)
        (void)setpriority(PRIO_PROCESS, 0, -18);
}

static int configure_output(void);
static int owned_dir(const char *);
static int read_owned_line(int, const char *, char *, size_t);
static int candidate_request_current(int, const char *, int64_t);
#include "bili-pcm-lane.inc"

static int report(const char *phase, uint64_t played_ms, int reduced)
{
    char line[85];
    int size = snprintf(line, sizeof(line), "%s %llu %lld %ld %d\n", phase,
                        (unsigned long long)played_ms, (long long)millis(), (long)getpid(), reduced);
    int fd = openat(state, "status.new", O_WRONLY | O_CLOEXEC | O_CREAT | O_TRUNC | O_NOFOLLOW, 0600);
    if (fd < 0) return 0;
    int result = size > 0 && size < (int)sizeof(line) && write(fd, line, (size_t)size) == size;
    if (close(fd)) result = 0;
    return result && !renameat(state, "status.new", state, "status");
}

static void report_finish(const char *stage, int code)
{
    char line[64];
    int size = snprintf(line, sizeof(line), "%s %d %llu\n", stage, code,
                        (unsigned long long)position());
    int fd = openat(state, "finish", O_WRONLY | O_CLOEXEC | O_CREAT | O_TRUNC | O_NOFOLLOW, 0600);
    if (fd < 0) return;
    if (size > 0 && size < (int)sizeof(line)) (void)write(fd, line, (size_t)size);
    (void)close(fd);
}

static void report_underrun(int64_t write_started)
{
    char line[64];
    int64_t observed = millis();
    pthread_mutex_lock(&pcm_lock);
    size_t queued = pcm_count;
    pthread_mutex_unlock(&pcm_lock);
    int buffered = 0;
    (void)ioctl(STDIN_FILENO, FIONREAD, &buffered);
    int size = snprintf(line, sizeof(line), "%lld %u %zu %d\n",
                        (long long)observed, ++underruns, queued, buffered);
    int fd = openat(state, "underruns.new", O_WRONLY | O_CLOEXEC | O_CREAT | O_TRUNC | O_NOFOLLOW, 0600);
    if (fd < 0) return;
    int saved = size > 0 && size < (int)sizeof(line) && write(fd, line, (size_t)size) == size;
    if (!close(fd) && saved) (void)renameat(state, "underruns.new", state, "underruns");
    size = snprintf(line, sizeof(line), "%lld %lld %lld\n", (long long)observed,
                    (long long)(last_write ? write_started - last_write : 0),
                    (long long)(observed - write_started));
    fd = openat(state, "underrun-timing", O_WRONLY | O_CLOEXEC | O_CREAT | O_TRUNC | O_NOFOLLOW, 0600);
    if (fd >= 0) {
        if (size > 0 && size < (int)sizeof(line)) (void)write(fd, line, (size_t)size);
        close(fd);
    }
}

static int focused(const char *name, int64_t now, int max_age)
{
    char data[32];
    int fd = openat(parent_state, name, O_RDONLY | O_NONBLOCK | O_NOFOLLOW | O_CLOEXEC);
    if (fd < 0) return 0;
    ssize_t count = read(fd, data, sizeof(data) - 1);
    close(fd);
    if (count < 2 || count > 11 || data[count - 1] != '\n') return 0;
    int64_t start = 0;
    for (ssize_t i = 0; i < count - 1; i++) {
        if (data[i] < '0' || data[i] > '9') return 0;
        start = start * 10 + (data[i] - '0');
    }
    return start > 0 && start <= now / 1000 && now / 1000 - start < max_age;
}

static int start_mixer(void)
{
    snd_ctl_elem_id_t *id = NULL;
    if (snd_ctl_open(&mixer, "hw:0", CTL_NONBLOCK) < 0 || snd_ctl_elem_id_malloc(&id) < 0) return 0;
    int ok = snd_ctl_elem_value_malloc(&volume) >= 0;
    if (ok) {
        snd_ctl_elem_id_set_interface(id, MIXER);
        snd_ctl_elem_id_set_name(id, "notifyvol");
        snd_ctl_elem_value_set_id(volume, id);
        ok = snd_ctl_elem_read(mixer, volume) >= 0;
    }
    snd_ctl_elem_id_free(id);
    return ok;
}

#define LX06_SESSION_MAGIC 0x3153584cU

static int script_session_open_at(const char *path)
{
    int fd = open(path, O_RDONLY | O_NONBLOCK | O_NOFOLLOW | O_CLOEXEC);
    if (fd < 0) return 0;
    struct stat st;
    uint32_t magic = 0;
    /* Only a real assistant session (session-run) holds LOCK_EX AND writes
     * LX06_SESSION_MAGIC (>=32 bytes). Brief 0-byte LOCK_EX idle probes from
     * native-wake-bridge must NEVER trigger music ducking! */
    int held = !stock_fstat(fd, &st) && S_ISREG(st.st_mode) && st.st_uid == geteuid() &&
               st.st_size >= 32 &&
               pread(fd, &magic, sizeof(magic), 0) == (ssize_t)sizeof(magic) &&
               magic == LX06_SESSION_MAGIC &&
               flock(fd, LOCK_SH | LOCK_NB) && errno == EWOULDBLOCK;
    close(fd);
    return held;
}

static int script_session_open(void)
{
    return script_session_open_at("/tmp/lx06-session.owner");
}

#ifndef NATIVE_WAKE_RESULT
#define NATIVE_WAKE_RESULT "/tmp/lx06-native-request.result"
#endif
#ifndef NATIVE_WAKE_MARKER
#define NATIVE_WAKE_MARKER "/tmp/lx06-native-wake"
#endif
#ifndef OFFICIAL_XIAOAI_FILE
#define OFFICIAL_XIAOAI_FILE "/data/wakeword/official_xiaoai"
#endif
#ifndef MUSIC_WAKE_DUCK_FILE
#define MUSIC_WAKE_DUCK_FILE "pcm-wake-duck"
#endif

static uint64_t mono_millis(void)
{
    struct timespec now;
    if (clock_gettime(CLOCK_MONOTONIC, &now) || now.tv_sec < 0) return 0;
    return (uint64_t)now.tv_sec * 1000 + (uint64_t)now.tv_nsec / 1000000;
}

static int local_stock_wake_start(uint64_t now_ms)
{
    char line[48];
    if (!read_owned_line(AT_FDCWD, NATIVE_WAKE_RESULT, line, sizeof(line))) return 0;
    uint64_t started_ms = 0;
    const char *state_name = line;
    while (*state_name >= '0' && *state_name <= '9') {
        if (state_name - line >= 16) return 0;
        started_ms = started_ms * 10 + (*state_name++ - '0');
    }
    return !strcmp(state_name, " started\n") && started_ms &&
           started_ms <= now_ms && now_ms - started_ms < 3000;
}

static int local_stock_wake_focus(void)
{
    /* The native bridge publishes a confirmed start before the asynchronous
     * stock focus callback. Use its own clock and bound the handoff interval. */
    uint64_t now_ms = mono_millis();
    return now_ms ? local_stock_wake_start(now_ms) : 0;
}

/* Instant T=0ms wake duck marker published by webd/official-router on local
 * wakeword detection (XiaoZhi, Doubao, DeepSeek, ChatGPT, Grok, aliases). */
static uint64_t instant_wake_duck_ms(uint64_t now_ms)
{
    char line[32];
    if (parent_state < 0 || !now_ms) return 0;
    if (!read_owned_line(parent_state, MUSIC_WAKE_DUCK_FILE, line, sizeof(line))) return 0;
    uint64_t started_ms = 0;
    const char *p = line;
    while (*p >= '0' && *p <= '9') {
        if (p - line >= 16) return 0;
        started_ms = started_ms * 10 + (uint64_t)(*p++ - '0');
    }
    if (*p != '\n' || !started_ms || started_ms > now_ms) return 0;
    return now_ms - started_ms < WAKE_DUCK_HANDOFF_MS ? started_ms : 0;
}

/* Instant T=0ms wake detection for official XiaoAi via /tmp/lx06-native-wake
 * (written inside mipns-xiaomi BEFORE "在呢" or wakeup.sh even starts). */
static int native_official_wake_focus(void)
{
    char flag = '1';
    int ofd = open(OFFICIAL_XIAOAI_FILE, O_RDONLY | O_NONBLOCK | O_CLOEXEC);
    if (ofd >= 0) {
        (void)read(ofd, &flag, 1);
        close(ofd);
        if (flag == '0') return 0;
    }
    int fd = open(NATIVE_WAKE_MARKER, O_RDONLY | O_NONBLOCK | O_NOFOLLOW | O_CLOEXEC);
    if (fd < 0) return 0;
    struct stat st;
    char prefix[10] = {0};
    ssize_t n = !stock_fstat(fd, &st) && S_ISREG(st.st_mode) && st.st_uid == geteuid()
        ? read(fd, prefix, 9) : -1;
    close(fd);
    if (n != 9 || memcmp(prefix, "official ", 9) != 0) return 0;
    struct timespec rt;
    if (clock_gettime(CLOCK_REALTIME, &rt) != 0) return 0;
    if (rt.tv_sec < st.st_mtime || rt.tv_sec - st.st_mtime > 3) return 0;
    /* If wakeup.sh already recorded a newer stop after this wake, do not re-duck. */
    if (parent_state >= 0) {
        int sfd = openat(parent_state, "pcm-stock-focus-order", O_RDONLY | O_NONBLOCK | O_NOFOLLOW | O_CLOEXEC);
        if (sfd >= 0) {
            struct stat ost;
            char obuf[64] = {0};
            ssize_t on = !stock_fstat(sfd, &ost) ? read(sfd, obuf, sizeof(obuf) - 1) : -1;
            close(sfd);
            if (on > 0 && strstr(obuf, " stop ") &&
                (ost.st_mtime > st.st_mtime ||
                 (ost.st_mtime == st.st_mtime && ost.st_mtim.tv_nsec >= st.st_mtim.tv_nsec))) {
                return 0;
            }
        }
    }
    return 1;
}

static int hold_dialogue_gain(struct dialogue_gain *state, int64_t now_ms,
                              int stock, int script, long levels[2])
{
    /* Hold attenuation continuously through all assistant/dialogue phases.
     * Keep the 1.5s post-dialogue hold when resuming an ALREADY-AUDIBLE track
     * interrupted by a wakeword; for a brand-new track just started by an
     * assistant, un-mute immediately (80ms) once the dialogue closes! */
    if (stock) state->stock_seen_ms = now_ms;
    if (stock || script) {
        int64_t hold = state->ever_audible ? DIALOGUE_HOLD_MS : 80;
        if (now_ms + hold > state->hold_until_ms)
            state->hold_until_ms = now_ms + hold;
    }
    int reduce = script || stock ||
        (state->hold_until_ms > 0 && now_ms >= 0 && now_ms < state->hold_until_ms);
    if (!reduce) state->ever_audible = 1;
    if (!state->active || !reduce) {
        state->levels[0] = levels[0];
        state->levels[1] = levels[1];
    }
    state->active = reduce;
    levels[0] = state->levels[0];
    levels[1] = state->levels[1];
    return reduce;
}

static void update_gain(int read_mixer)
{
    static long cached_steps[2];
    static int have_steps;
    if (read_mixer || !have_steps) {
        if (snd_ctl_elem_read(mixer, volume) < 0) {
            if (!have_steps) return;
        } else {
            cached_steps[0] = snd_ctl_elem_value_get_integer(volume, 0);
            cached_steps[1] = snd_ctl_elem_value_get_integer(volume, 1);
            have_steps = 1;
        }
    }
    int64_t now = millis();
    uint64_t mono = mono_millis();
    int script = script_session_open();
    uint64_t wake_ms = instant_wake_duck_ms(mono);
    if (script && wake_ms) dialogue.consumed_wake_ms = wake_ms;
    int wake_handoff = (wake_ms != 0 && wake_ms != dialogue.consumed_wake_ms);
    int stock = focused("pcm-stock-focus", now, 120) ||
                focused("pcm-stock-effects", now, 3) ||
                local_stock_wake_focus() ||
                native_official_wake_focus();
    long steps[2] = { cached_steps[0], cached_steps[1] };
    int reduce = hold_dialogue_gain(&dialogue, now, stock, script || wake_handoff, steps);
    int levels[2], full_levels[2];
    for (unsigned i = 0; i < 2; ++i) {
        long step = steps[i];
        if (step > 255) step = 255;
        double level = step > 0 ? 32768.0 : 0.0;
        if (step > 0) for (long j = step; j < 255; ++j) level *= 0.97723722096;
        full_levels[i] = (int)level;
        /* Uniform dialogue silence-duck (Plan B) across all 6 assistants
         * (XiaoAi, Doubao, Xiaozhi, ChatGPT, Grok, DeepSeek). */
        levels[i] = reduce ? 0 : full_levels[i];
    }
    pthread_mutex_lock(&pcm_lock);
    gain[0] = levels[0];
    gain[1] = levels[1];
    ref_gain[0] = full_levels[0];
    ref_gain[1] = full_levels[1];
    mix_ducked = reduce;
    pthread_mutex_unlock(&pcm_lock);
}

static void *watch_gain(void *unused)
{
    (void)unused;
    const struct timespec interval = {0, 20000000}; /* 20ms fast wake-duck detection */
    int64_t last_report_ms = 0;
    int last_reduced = -1;
    unsigned tick = 0;
    while (!atomic_load(&mix_stop)) {
        pthread_mutex_lock(&pcm_lock);
        uint64_t played = live_position;
        int active = live_playing, reduced = live_duck;
        pthread_mutex_unlock(&pcm_lock);
        int64_t now = millis();
        if (active && (reduced != last_reduced || now - last_report_ms >= 400)) {
            if (!report("live", played, reduced))
                atomic_store(&status_error, 1);
            last_report_ms = now;
            last_reduced = reduced;
        }
        update_gain((tick++ & 3u) == 0);
        nanosleep(&interval, NULL);
    }
    return NULL;
}

static int wait_activation(void)
{
    struct timespec delay = {0, 25000000};
    int64_t deadline = millis() + 20000;
    if (lane_stream) {
        char line[84];
        int size = snprintf(line, sizeof(line), "%lld %lld %lld %u\n",
                            (long long)first_input_ms, (long long)first_decoded_ms,
                            (long long)millis(), silent_prefix_frames * 1000 / sample_rate);
        int fd = openat(state, "startup", O_WRONLY | O_CLOEXEC | O_CREAT | O_TRUNC | O_NOFOLLOW, 0600);
        if (fd >= 0) {
            if (size > 0 && size < (int)sizeof(line)) (void)write(fd, line, (size_t)size);
            close(fd);
        }
    }
    if (!report("ready", 0, 0)) return 0;
    while (millis() < deadline) {
        struct stat st;
        int fd = openat(state, "activate", O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK);
        if (fd >= 0) {
            int ok = !stock_fstat(fd, &st) && S_ISREG(st.st_mode) && st.st_uid == geteuid();
            close(fd);
            char line[39];
            if (ok && read_owned_line(state, "activate", line, sizeof(line))) {
                line[strlen(line) - 1] = '\0';
                if (!lane_valid_token(line)) return 0;
                memcpy(lane_token, line, sizeof(lane_token));
            }
            return ok;
        }
        nanosleep(&delay, NULL);
    }
    return 0;
}

static int publish_audio_proof(void)
{
    char line[16];
    int size = snprintf(line, sizeof(line), "%u\n", silent_prefix_frames * 1000 / sample_rate);
    int fd = openat(state, "audible.new", O_WRONLY | O_CLOEXEC | O_CREAT | O_TRUNC | O_NOFOLLOW, 0600);
    if (fd < 0) return 0;
    int ok = size > 0 && size < (int)sizeof(line) && write(fd, line, (size_t)size) == size;
    if (close(fd)) ok = 0;
    return ok && !renameat(state, "audible.new", state, "audible");
}

static size_t read_pcm(int16_t *output, size_t limit, int levels[2], int refs[2])
{
    pthread_mutex_lock(&pcm_lock);
    while (!pcm_count && !stream_done) pthread_cond_wait(&pcm_readable, &pcm_lock);
    size_t samples = pcm_count < limit ? pcm_count : limit;
    size_t first = queue_capacity - pcm_read_at;
    if (first > samples) first = samples;
    memcpy(output, pcm_queue + pcm_read_at, first * sizeof(*output));
    memcpy(output + first, pcm_queue, (samples - first) * sizeof(*output));
    pcm_read_at = (pcm_read_at + samples) % queue_capacity;
    pcm_count -= samples;
    levels[0] = gain[0];
    levels[1] = gain[1];
    refs[0] = ref_gain[0] > 0 ? ref_gain[0] : (gain[0] > 0 ? gain[0] : 32768);
    refs[1] = ref_gain[1] > 0 ? ref_gain[1] : (gain[1] > 0 ? gain[1] : 32768);
    ducked = mix_ducked;
    pthread_cond_signal(&pcm_writable);
    pthread_mutex_unlock(&pcm_lock);
    return samples;
}

static uint32_t fast_isqrt64(uint64_t x)
{
    uint64_t r = 0, bit = 1ULL << 62;
    while (bit > x) bit >>= 2;
    while (bit) {
        if (x >= r + bit) {
            x -= r + bit;
            r = (r >> 1) + bit;
        } else {
            r >>= 1;
        }
        bit >>= 2;
    }
    return (uint32_t)r;
}

static int32_t norm_clamp_gain(int32_t g)
{
    if (g < NORM_MIN_GAIN) return NORM_MIN_GAIN;
    if (g > NORM_MAX_GAIN) return NORM_MAX_GAIN;
    return g;
}

static int32_t norm_gain_for_rms(uint32_t rms)
{
    if (!rms) return NORM_ONE;
    uint64_t g = ((uint64_t)NORM_TARGET_RMS * NORM_ONE) / rms;
    return norm_clamp_gain(g > (uint64_t)NORM_MAX_GAIN ? NORM_MAX_GAIN : (int32_t)g);
}

/* Compute exact two-pass EBU-R128-style (-10 dB relative gated) integrated RMS
 * from the 64-bin active-audio loudness histogram. */
static uint32_t norm_integrated_rms(const struct loudness_norm *ns)
{
    uint64_t total_e = 0, total_n = 0;
    for (unsigned b = 0; b < NORM_HIST_BINS; ++b) {
        total_e += ns->hist_energy[b];
        total_n += ns->hist_cnt[b];
    }
    if (!total_n) return 0;
    uint64_t gate_e = (total_e / total_n) / 10u; /* -10 dB relative gate */
    uint64_t gated_e = 0, gated_n = 0;
    for (unsigned b = 0; b < NORM_HIST_BINS; ++b) {
        if (ns->hist_cnt[b] && (ns->hist_energy[b] / ns->hist_cnt[b]) >= gate_e) {
            gated_e += ns->hist_energy[b];
            gated_n += ns->hist_cnt[b];
        }
    }
    if (!gated_n) return fast_isqrt64(total_e / total_n);
    return fast_isqrt64(gated_e / gated_n);
}

static void norm_publish_loudness(struct loudness_norm *ns, int force)
{
    if (state < 0 || ns->active_blocks < NORM_MIN_REPORT_BLOCKS) return;
    if (!force && ns->active_blocks - ns->last_reported_blocks < 700) return;
    uint32_t rms = norm_integrated_rms(ns);
    if (rms < 500 || rms > 32768) return;
    char buf[24];
    int len = snprintf(buf, sizeof(buf), "%u\n", (unsigned)rms);
    if (len <= 0 || len >= (int)sizeof(buf)) return;
    int fd = openat(state, "loudness.new", O_WRONLY | O_CLOEXEC | O_CREAT | O_TRUNC | O_NOFOLLOW, 0600);
    if (fd < 0) return;
    int ok = write(fd, buf, (size_t)len) == len;
    if (close(fd)) ok = 0;
    if (ok && !renameat(state, "loudness.new", state, "loudness"))
        ns->last_reported_blocks = ns->active_blocks;
}

static uint32_t norm_read_cached_rms(void)
{
    char line[32];
    if (state < 0 || !read_owned_line(state, "loudness-in", line, sizeof(line))) return 0;
    unsigned long v = 0;
    const char *p = line;
    while (*p >= '0' && *p <= '9') {
        if (p - line >= 8) return 0;
        v = v * 10ul + (unsigned long)(*p++ - '0');
    }
    return (*p == '\n' && v >= 500 && v <= 32768) ? (uint32_t)v : 0;
}

/* Choose ONE 100% constant track gain BEFORE frame 0 plays (NEVER modified mid-song!):
 * 1) If cached full-track EBU-R128 RMS exists in state/loudness-in -> exact ReplayGain.
 * 2) On first play -> only attenuate clearly loud pre-roll (>7500 RMS); NEVER blind-boost
 *    quiet intros (avoiding intro-loud / chorus-drop fluctuation on ballads). */
static void norm_seed_from_queue(struct loudness_norm *ns, const int16_t *pcm, size_t samples,
                                 uint32_t cached_rms)
{
    const char *env = getenv("LX06_LOUDNESS_NORM");
    memset(ns, 0, sizeof(*ns));
    ns->enabled = !(env && !strcmp(env, "0"));
    ns->track_gain_q12 = NORM_ONE;
    if (!ns->enabled) return;
    if (cached_rms >= 500 && cached_rms <= 32768) {
        ns->track_gain_q12 = norm_gain_for_rms(cached_rms);
        return;
    }
    if (!samples) return;
    size_t step = PCM_BLOCK_FRAMES * PCM_OUT_CHANNELS;
    uint64_t rms_sum = 0;
    unsigned active = 0;
    for (size_t off = 0; off < samples; off += step) {
        size_t n = samples - off;
        if (n > step) n = step;
        uint64_t sum_sq = 0;
        for (size_t i = 0; i < n; ++i) {
            int32_t s = pcm[off + i];
            sum_sq += (uint64_t)((int64_t)s * s);
        }
        uint32_t brms = fast_isqrt64(sum_sq / n);
        if (brms >= NORM_SILENCE_RMS) {
            rms_sum += brms;
            ++active;
        }
    }
    if (!active) return;
    uint32_t prefill_rms = (uint32_t)(rms_sum / active);
    if (prefill_rms > NORM_PREFILL_LOUD_RMS) {
        int32_t g = norm_gain_for_rms(prefill_rms);
        if (g < 2048) g = 2048; /* Cap first-play attenuation at 0.50x (-6 dB) */
        if (g > NORM_ONE) g = NORM_ONE;
        ns->track_gain_q12 = g;
    }
}

/* Measure raw pre-gain loudness for cache learning and apply CONSTANT track_gain_q12. */
static void norm_apply_block(struct loudness_norm *ns, int16_t *pcm, unsigned count)
{
    if (!ns->enabled || !count) return;
    uint64_t sum_sq = 0;
    for (unsigned i = 0; i < count; ++i) {
        int32_t s = pcm[i];
        sum_sq += (uint64_t)((int64_t)s * s);
    }
    uint64_t mean_sq = sum_sq / count;
    uint32_t block_rms = fast_isqrt64(mean_sq);
    if (block_rms >= NORM_SILENCE_RMS) {
        unsigned bin = block_rms >> 9;
        if (bin >= NORM_HIST_BINS) bin = NORM_HIST_BINS - 1;
        ns->hist_cnt[bin]++;
        ns->hist_energy[bin] += mean_sq;
        ns->active_blocks++;
        norm_publish_loudness(ns, 0);
    }
    int32_t g_q12 = ns->track_gain_q12;
    if (g_q12 == NORM_ONE) return;
    for (unsigned i = 0; i < count; ++i) {
        int32_t v = (int32_t)(((int64_t)pcm[i] * g_q12) >> 12);
        /* Stateless soft-knee ceiling above 30000 prevents clipping with ZERO pumping */
        if (v > 30000) v = 30000 + (v - 30000) / 4;
        else if (v < -30000) v = -30000 + (v + 30000) / 4;
        if (v > 32767) v = 32767;
        else if (v < -32768) v = -32768;
        pcm[i] = (int16_t)v;
    }
}

static int submit_pcm(int16_t *pcm, unsigned count, const int levels[2], const int refs[2])
{
    if (!smooth_gain_init) {
        smooth_gain_fp[0] = (int32_t)levels[0] << 8;
        smooth_gain_fp[1] = (int32_t)levels[1] << 8;
        smooth_gain_init = 1;
    }
    /* Normalize track loudness to uniform -13 dBFS with lookahead peak limiting
     * BEFORE applying master volume and wake-ducking ramps. */
    norm_apply_block(&norm_state, pcm, count);
    /* Proportional smooth ramp: ~220ms fade-down, ~650ms fade-up at ANY volume
     * level so attenuation and recovery are always gradual, never cliff-like. */
    int32_t step_down[2], step_up[2];
    for (unsigned ch = 0; ch < PCM_OUT_CHANNELS; ++ch) {
        int32_t ref_fp = (int32_t)(refs[ch] > 0 ? refs[ch] : 32768) << 8;
        step_down[ch] = (ref_fp + FADE_DOWN_FRAMES - 1) / FADE_DOWN_FRAMES;
        step_up[ch] = (ref_fp + FADE_UP_FRAMES - 1) / FADE_UP_FRAMES;
        if (step_down[ch] < 1) step_down[ch] = 1;
        if (step_up[ch] < 1) step_up[ch] = 1;
    }
    unsigned frame_count = count / PCM_OUT_CHANNELS;
    for (unsigned f = 0; f < frame_count; ++f) {
        for (unsigned ch = 0; ch < PCM_OUT_CHANNELS; ++ch) {
            int32_t target_fp = (int32_t)levels[ch] << 8;
            int32_t cur_fp = smooth_gain_fp[ch];
            if (cur_fp < target_fp) {
                cur_fp += step_up[ch];
                if (cur_fp > target_fp) cur_fp = target_fp;
            } else if (cur_fp > target_fp) {
                cur_fp -= step_down[ch];
                if (cur_fp < target_fp) cur_fp = target_fp;
            }
            smooth_gain_fp[ch] = cur_fp;
            int32_t cur = cur_fp >> 8;
            unsigned idx = f * PCM_OUT_CHANNELS + ch;
            pcm[idx] = (int16_t)((int32_t)pcm[idx] * cur / 32768);
        }
    }
    unsigned left = count / PCM_OUT_CHANNELS, offset = 0, recoveries = 0;
    if (lane_client >= 0) {
        if (!lane_exchange(lane_started ? LANE_BLOCK : LANE_BEGIN, pcm, count)) return 0;
        lane_started = 1;
        frames += left;
        left = 0;
    }
    while (left) {
        int64_t started = millis();
        long written = snd_pcm_writei(playback, pcm + offset * PCM_OUT_CHANNELS, left);
        if (written < 0) {
            int err = (int)written;
            if (++recoveries > 2 || snd_pcm_recover(playback, err, 1) < 0) {
                if (err == -EPIPE) report_underrun(started);
                return 0;
            }
            if (err == -EPIPE) report_underrun(started);
            continue;
        }
        if (!written || (unsigned long)written > left) return 0;
        offset += (unsigned)written;
        left -= (unsigned)written;
        frames += (unsigned)written;
        last_write = millis();
        recoveries = 0;
    }
    pthread_mutex_lock(&pcm_lock);
    live_position = position();
    live_duck = ducked;
    live_playing = 1;
    pthread_mutex_unlock(&pcm_lock);
    return !atomic_load(&status_error);
}

static int configure_output(void)
{
    /* Open dmixer directly at native 48kHz stereo S16_LE (zero ALSA plug/speexrate CPU overhead),
     * falling back to plug:dmixer only if direct open fails. */
    if (!playback && snd_pcm_open(&playback, "dmixer", 0, 0) < 0 &&
        snd_pcm_open(&playback, "plug:dmixer", 0, 0) < 0) return 0;
    if (snd_pcm_set_params(playback, S16_LE, INTERLEAVED, PCM_OUT_CHANNELS, PCM_OUT_RATE, 0, 160000) < 0 &&
        snd_pcm_set_params(playback, S16_LE, INTERLEAVED, PCM_OUT_CHANNELS, PCM_OUT_RATE, 1, 160000) < 0) return 0;
    unsigned long buffer, period;
    snd_pcm_sw_params_t *params;
    if (!snd_pcm_get_params(playback, &buffer, &period) && period > 0 &&
        !snd_pcm_sw_params_malloc(&params)) {
        /* Prefill 3/4 of the 160ms hardware ring (120ms) before starting DMA so
         * playback never starts half-starved. */
        unsigned long thresh = period * 3;
        if (thresh > buffer) thresh = buffer;
        if (!snd_pcm_sw_params_current(playback, params) &&
            !snd_pcm_sw_params_set_start_threshold(playback, params, thresh))
            (void)snd_pcm_sw_params(playback, params);
        snd_pcm_sw_params_free(params);
    }
    return 1;
}

static void *play_pcm(void *unused)
{
    (void)unused;
    int ok;
    if (*lane_token) {
        lane_client = lane_connect(parent_path);
        ok = lane_client >= 0;
    } else {
        ok = configure_output();
    }
    if (ok) {
        /* Real-time SCHED_RR priority 5 keeps ALSA delivery above mipns-xiaomi (-10)
         * and ledserver (-10), while staying well below kernel audio IRQ (-51). */
        elevate_audio_thread();
    }
    int16_t block[PCM_BLOCK_FRAMES * PCM_OUT_CHANNELS];
    while (ok) {
        int levels[2], refs[2];
        size_t count = read_pcm(block, PCM_BLOCK_FRAMES * PCM_OUT_CHANNELS, levels, refs);
        if (!count) break;
        ok = submit_pcm(block, (unsigned)count, levels, refs);
    }
    if (ok) {
        sink_stage = "drain";
        drain_result = lane_client >= 0 ? (lane_exchange(LANE_END, NULL, 0) ? 0 : -EIO) : snd_pcm_drain(playback);
        /* A playback XRUN at drain follows consumption of the queued PCM. */
        ok = drain_result >= 0 || drain_result == -EPIPE;
    }
    if (!ok) {
        pthread_mutex_lock(&pcm_lock);
        if (!stream_done && download_pid > 0) (void)kill(download_pid, SIGTERM);
        sink_failed = 1;
        pthread_cond_signal(&pcm_writable);
        pthread_mutex_unlock(&pcm_lock);
    }
    if (lane_client >= 0) close(lane_client);
    return NULL;
}

static int resize_download_pipe(int fd, int limit)
{
    int capacity = fcntl(fd, F_GETPIPE_SZ);
    if (capacity > 0 && capacity != limit) {
        int resized = fcntl(fd, F_SETPIPE_SZ, limit);
        if (resized > 0) capacity = resized;
    }
    return capacity > 0 && capacity <= limit;
}

static int start_playback(void)
{
    if (!audible || !publish_audio_proof() || !wait_activation()) return 0;
    /* Only the decoder thread owns the pipe descriptor, including reconnects. */
    if (download_pid > 0) (void)resize_download_pipe(STDIN_FILENO, STREAM_PIPE_BYTES);
    if (!start_mixer()) return 0;
    update_gain(1);
    /* Pick ONE constant ReplayGain before frame 0 (cached full-track RMS or loud pre-roll) */
    norm_seed_from_queue(&norm_state, (pcm_count > 0 && pcm_read_at == 0) ? pcm_queue : NULL,
                         (pcm_count > 0 && pcm_read_at == 0) ? pcm_count : 0,
                         norm_read_cached_rms());
    pthread_attr_t attr;
    if (pthread_attr_init(&attr)) return 0;
    int error = pthread_attr_setstacksize(&attr, 48 * 1024);
    if (!error) error = pthread_create(&mix_thread, &attr, watch_gain, NULL);
    if (!error) {
        mix_started = 1;
        error = pthread_attr_setstacksize(&attr, 96 * 1024);
    }
    if (!error) error = pthread_create(&sink_thread, &attr, play_pcm, NULL);
    pthread_attr_destroy(&attr);
    if (error) return 0;
    sink_started = 1;
    activated = 1;
    return 1;
}

static int queue_pcm(const int16_t *pcm, size_t samples)
{
    pthread_mutex_lock(&pcm_lock);
    if (!activated && samples > queue_capacity - pcm_count &&
        !audible && pcm_count + samples <= PCM_QUEUE_SAMPLES) {
        queue_capacity = PCM_QUEUE_SAMPLES;
        /* Before the first read, a full smaller queue has a wrapped cursor. */
        pcm_write_at = pcm_count;
    }
    if (!activated && samples > queue_capacity - pcm_count) {
        pthread_mutex_unlock(&pcm_lock);
        if (!audible || !start_playback()) return 0;
        pthread_mutex_lock(&pcm_lock);
    }
    while (!sink_failed && samples > queue_capacity - pcm_count)
        pthread_cond_wait(&pcm_writable, &pcm_lock);
    if (sink_failed) { pthread_mutex_unlock(&pcm_lock); return 0; }
    size_t first = queue_capacity - pcm_write_at;
    if (first > samples) first = samples;
    memcpy(pcm_queue + pcm_write_at, pcm, first * sizeof(*pcm));
    memcpy(pcm_queue, pcm + first, (samples - first) * sizeof(*pcm));
    pcm_write_at = (pcm_write_at + samples) % queue_capacity;
    pcm_count += samples;
    int primed = !activated && audible && pcm_count >= prefill_samples();
    pthread_cond_signal(&pcm_readable);
    pthread_mutex_unlock(&pcm_lock);
    /* At most one track owns ALSA, mixer and delivery threads. A candidate
     * allocates only its startup PCM and a capped compressed-data pipe. */
    return !primed || start_playback();
}

/* Require two adjacent short windows with real signal. Quiet nonzero data
 * stays intact for playback. The check accumulates only counters and energy. */
static int check_audio_signal(const int16_t *pcm, unsigned count)
{
    unsigned window = sample_rate * SIGNAL_WINDOW_MS / 1000;
    /* The request timer bounds wall time separately from decoded media time. */
    unsigned limit = sample_rate * SIGNAL_MAX_MS / 1000;
    for (unsigned i = 0; !audible && i < count && signal_total_frames < limit; ++i) {
        for (unsigned ch = 0; ch < channels; ++ch) {
            int value = pcm[i * channels + ch];
            signal_energy += (uint64_t)(value * value);
        }
        ++signal_total_frames;
        if (++signal_frames != window) continue;
        if (signal_energy >= (uint64_t)window * channels * SIGNAL_MIN_RMS * SIGNAL_MIN_RMS)
            audible = ++signal_windows == 2;
        else
            signal_windows = 0;
        signal_energy = 0;
        signal_frames = 0;
    }
    return audible || signal_total_frames < limit;
}

static unsigned skip_digital_silence(const int16_t *pcm, unsigned frames_in_packet)
{
    if (prefix_complete) return 0;
    unsigned limit = sample_rate * 20 - silent_prefix_frames;
    if (limit > frames_in_packet) limit = frames_in_packet;
    unsigned silent = 0;
    while (silent < limit && pcm[silent * channels] == 0 &&
           (channels == 1 || pcm[silent * channels + 1] == 0)) ++silent;
    silent_prefix_frames += silent;
    prefix_complete = silent != frames_in_packet || silent_prefix_frames == sample_rate * 20;
    return silent;
}

static int switch_raw_decoder(const unsigned char *asc, unsigned asc_len)
{
    if (!asc || !asc_len || asc_len > 16) return 0;
    if (decoder) aacDecoder_Close(decoder);
    decoder = aacDecoder_Open(0, 1);
    if (!decoder) return 0;
    unsigned char conf[16];
    memcpy(conf, asc, asc_len);
    unsigned char *p = conf;
    unsigned len = asc_len;
    return aacDecoder_ConfigRaw(decoder, &p, &len) == 0;
}

static inline int16_t clamp_s16(int32_t v)
{
    return v > 32767 ? 32767 : v < -32768 ? -32768 : (int16_t)v;
}

/* Fast 4-point Catmull-Rom cubic stereo resampler to native 48 kHz S16_LE.
 * Runs in the decoder thread ahead of the 2s PCM ring so play_pcm writes
 * zero-overhead native 48 kHz frames straight into dmixer. */
static int queue_resampled_pcm(const int16_t *in, unsigned in_frames)
{
    if (sample_rate == PCM_OUT_RATE && channels == PCM_OUT_CHANNELS)
        return queue_pcm(in, (size_t)in_frames * PCM_OUT_CHANNELS);
    int16_t out[4096 * PCM_OUT_CHANNELS];
    unsigned out_frames = 0;
    uint64_t step = ((uint64_t)sample_rate << 32) / PCM_OUT_RATE;
    for (unsigned i = 0; i < in_frames; ++i) {
        int16_t s0 = in[i * channels];
        int16_t s1 = channels == 2 ? in[i * channels + 1] : s0;
        if (!rs_primed) {
            for (int k = 0; k < 4; ++k) { rs_hist[k][0] = s0; rs_hist[k][1] = s1; }
            rs_primed = 1;
            rs_phase = 0;
        } else {
            rs_hist[0][0] = rs_hist[1][0]; rs_hist[0][1] = rs_hist[1][1];
            rs_hist[1][0] = rs_hist[2][0]; rs_hist[1][1] = rs_hist[2][1];
            rs_hist[2][0] = rs_hist[3][0]; rs_hist[2][1] = rs_hist[3][1];
            rs_hist[3][0] = s0;            rs_hist[3][1] = s1;
        }
        while (rs_phase < (1ULL << 32)) {
            float t = (float)(rs_phase >> 16) * (1.0f / 65536.0f);
            float t2 = t * t, t3 = t2 * t;
            for (int ch = 0; ch < 2; ++ch) {
                float y0 = (float)rs_hist[0][ch];
                float y1 = (float)rs_hist[1][ch];
                float y2 = (float)rs_hist[2][ch];
                float y3 = (float)rs_hist[3][ch];
                float a = -0.5f * y0 + 1.5f * y1 - 1.5f * y2 + 0.5f * y3;
                float b = y0 - 2.5f * y1 + 2.0f * y2 - 0.5f * y3;
                float c = -0.5f * y0 + 0.5f * y2;
                int32_t v = (int32_t)(a * t3 + b * t2 + c * t + y1 + (y1 >= 0 ? 0.5f : -0.5f));
                out[out_frames * 2 + ch] = clamp_s16(v);
            }
            ++out_frames;
            if (out_frames == 4096) {
                if (!queue_pcm(out, (size_t)out_frames * PCM_OUT_CHANNELS)) return 0;
                out_frames = 0;
            }
            rs_phase += step;
        }
        rs_phase -= (1ULL << 32);
    }
    return !out_frames || queue_pcm(out, (size_t)out_frames * PCM_OUT_CHANNELS);
}

static int submit_decoded_pcm(const struct stream_info *info, int16_t *pcm)
{
    if (!info || info->channels < 1 || info->channels > 2 || info->sample_rate < 8000 ||
        info->sample_rate > 96000 || info->frame_size < 1 || info->frame_size > 2048) return 0;
    if (lane_stream && !first_decoded_ms) first_decoded_ms = millis();
    if (!sample_rate) {
        sample_rate = (unsigned)info->sample_rate;
        channels = (unsigned)info->channels;
    }
    if (sample_rate != (unsigned)info->sample_rate || channels != (unsigned)info->channels) return 0;
    decoded_frames += (unsigned)info->frame_size;
    unsigned skipped = skip_digital_silence(pcm, (unsigned)info->frame_size);
    unsigned remaining = (unsigned)info->frame_size - skipped;
    if (!remaining) return 1;
    const int16_t *signal = pcm + skipped * channels;
    if (!activated) {
        if (!check_audio_signal(signal, remaining)) return 0;
        if (probe_dropped_pcm ||
            (!audible && (size_t)remaining * PCM_OUT_CHANNELS * 2 > PCM_QUEUE_SAMPLES - pcm_count)) {
            probe_dropped_pcm = 1;
            /* End this pass once the quiet opening is proven to lead to audio. */
            return !audible && probe_prefix != NULL;
        }
        if (audible && !probe_replaying) {
            free(probe_prefix);
            probe_prefix = NULL;
        }
    }
    return queue_resampled_pcm(signal, remaining);
}

static int decode_packet(const unsigned char *header, const unsigned char *data, unsigned size)
{
    unsigned char adts[8191];
    int16_t pcm[8192];
    unsigned hlen = header ? 7u : 0u;
    if (size > sizeof(adts) - hlen) return 0;
    if (header) memcpy(adts, header, 7);
    memcpy(adts + hlen, data, size);
    unsigned char *input = adts;
    unsigned total = size + hlen, valid = total;
    if (aacDecoder_Fill(decoder, &input, &total, &valid) || valid ||
        aacDecoder_DecodeFrame(decoder, pcm, sizeof(pcm) / sizeof(*pcm), 0)) return 0;
    const struct stream_info *info = aacDecoder_GetStreamInfo(decoder);
    return submit_decoded_pcm(info, pcm);
}

static size_t stream_read(void *dst, size_t size, int required);

#include "bili-mp3.inc"
#include "bili-fmp4.inc"

static pid_t start_download(uint64_t offset)
{
    char resume[24], origin_name[24];
    int pipes[2];
    int origin = -1;
    /* Try selected mirror (origin, origin.1, origin.2), falling back to origin. */
    if (origin_index > 0) {
        snprintf(origin_name, sizeof(origin_name), "origin.%u", origin_index);
        origin = openat(state, origin_name, O_RDONLY | O_CLOEXEC | O_NOFOLLOW);
    }
    if (origin < 0) {
        origin_index = 0;
        /* The parent renames the candidate directory when activating it. */
        origin = openat(state, "origin", O_RDONLY | O_CLOEXEC | O_NOFOLLOW);
    }
    if (origin < 0) return -1;
    if (pipe(pipes)) { close(origin); return -1; }
    snprintf(resume, sizeof(resume), "%llu", (unsigned long long)offset);
    /* Follow HTTPS 302 CDN redirects (e.g. upos-sz-mirrorhw) and enforce Range resume. */
    char *args[] = {"curl", "-qfsSL", "--max-redirs", "3", "--config", "-",
                    "--proto", "=https", "--proto-redir", "=https",
                    "--connect-timeout", "4", "--max-time", "1080", "-o", "-", NULL, NULL, NULL};
    if (offset) { args[16] = "--continue-at"; args[17] = resume; }
    if (!resize_download_pipe(pipes[0], activated ? STREAM_PIPE_BYTES : CANDIDATE_PIPE_BYTES)) {
        close(origin);
        close(pipes[0]);
        close(pipes[1]);
        return -1;
    }
    pid_t parent = getpid(), child = fork();
    if (!child) {
        if (prctl(PR_SET_PDEATHSIG, SIGKILL) || getppid() != parent || dup2(pipes[1], STDOUT_FILENO) < 0) _exit(127);
        if (dup2(origin, STDIN_FILENO) < 0 || fcntl(STDIN_FILENO, F_SETFD, 0) < 0) _exit(127);
        if (origin != STDIN_FILENO) close(origin);
        close(pipes[0]);
        close(pipes[1]);
        int null = open("/dev/null", O_WRONLY);
        if (null >= 0) { dup2(null, STDERR_FILENO); close(null); }
        (void)setpriority(PRIO_PROCESS, 0, -4);
        execv("/usr/bin/curl", args);
        _exit(127);
    }
    close(origin);
    close(pipes[1]);
    if (child < 0 || dup2(pipes[0], STDIN_FILENO) < 0) {
        if (child > 0) { kill(child, SIGTERM); while (waitpid(child, NULL, 0) < 0 && errno == EINTR) {} }
        child = -1;
    }
    if (child < 0 || pipes[0] != STDIN_FILENO) close(pipes[0]);
    if (child > 0) conn_bytes = 0;
    return child;
}

static int reaper(int cancel)
{
    pthread_mutex_lock(&pcm_lock);
    pid_t child = download_pid;
    download_pid = 0;
    pthread_mutex_unlock(&pcm_lock);
    if (child <= 0) return 0;
    if (cancel) (void)kill(child, SIGKILL);
    close(STDIN_FILENO);
    int status;
    pid_t result;
    do { result = waitpid(child, &status, 0); } while (result < 0 && errno == EINTR);
    if (result < 0) return -errno;
    if (WIFEXITED(status)) return WEXITSTATUS(status);
    return WIFSIGNALED(status) ? -WTERMSIG(status) : -EIO;
}

static void rotate_origin_mirror(void)
{
    char name[16];
    for (unsigned step = 1; step <= 3; ++step) {
        unsigned cand = (origin_index + step) % 3;
        if (cand == 0) { origin_index = 0; return; }
        snprintf(name, sizeof(name), "origin.%u", cand);
        if (faccessat(state, name, R_OK, 0) == 0) {
            origin_index = cand;
            return;
        }
    }
    origin_index = 0;
}

static int reconnect_stream(int rotate_mirror, int backoff_ms)
{
    enum { MAX_RESUMES = 40, MAX_STALLED = 6, MIN_PROGRESS = 32 * 1024 };
    if (!received_bytes || reconnects >= MAX_RESUMES) return 0;
    /* A CDN can close successive partial responses even when each Range
     * request delivered useful data. Limit consecutive stalls separately. */
    if (received_bytes - reconnect_anchor >= MIN_PROGRESS) {
        reconnect_anchor = received_bytes;
        stalled_reconnects = 0;
    }
    if (stalled_reconnects >= MAX_STALLED) return 0;
    if (rotate_mirror || stalled_reconnects > 0) rotate_origin_mirror();
    if (backoff_ms > 0) {
        struct timespec delay = {backoff_ms / 1000, (backoff_ms % 1000) * 1000000L};
        nanosleep(&delay, NULL);
    }
    pthread_mutex_lock(&pcm_lock);
    if (!sink_failed) download_pid = start_download(received_bytes);
    int live = download_pid > 0;
    pthread_mutex_unlock(&pcm_lock);
    if (live) {
        ++stalled_reconnects;
        char line[76];
        int size = snprintf(line, sizeof(line), "%lld %u %llu %u\n", (long long)millis(), ++reconnects,
                            (unsigned long long)received_bytes, origin_index);
        int fd = openat(state, "resume", O_WRONLY | O_CLOEXEC | O_CREAT | O_TRUNC | O_NOFOLLOW, 0600);
        if (fd >= 0) {
            if (size > 0 && size < (int)sizeof(line)) (void)write(fd, line, (size_t)size);
            close(fd);
        }
    }
    return live;
}

static int fill_stream(int required)
{
    while (download_pid > 0) {
        struct pollfd pipe_fd = {STDIN_FILENO, POLLIN, 0};
        /* Allow full 5s for connect/TLS/TTFB on each new or reconnected curl,
         * and 3.5s for mid-stream Wi-Fi/CDN jitter before forcing reconnect. */
        int poll_ms = !conn_bytes ? 5000 : 3500;
        int ready;
        do { ready = poll(&pipe_fd, 1, poll_ms); } while (ready < 0 && errno == EINTR);
        ssize_t n = 0;
        if (ready > 0) {
            do { n = read(STDIN_FILENO, stream_read_buffer, sizeof(stream_read_buffer)); } while (n < 0 && errno == EINTR);
        }
        if (n > 0) {
            if (lane_stream && !received_bytes) first_input_ms = millis();
            received_bytes += (size_t)n;
            conn_bytes += (size_t)n;
            if (!activated && received_bytes > PROBE_MAX_BYTES) return 0;
            if (probe_prefix && !probe_replaying) {
                if ((size_t)n <= PROBE_PREFIX_BYTES - probe_size) {
                    memcpy(probe_prefix + probe_size, stream_read_buffer, (size_t)n);
                    probe_size += (size_t)n;
                } else {
                    free(probe_prefix);
                    probe_prefix = NULL;
                }
            }
            stream_at = 0;
            stream_end = (size_t)n;
            return 1;
        }
        int code = reaper(ready <= 0 || n < 0);
        if (ready > 0 && !n && !code && !required) return 0;
        const int stopped = ready <= 0 || n < 0;
        int retryable = stopped || code <= 0 || code == 6 || code == 7 || code == 18 ||
                        code == 22 || code == 28 || code == 33 || code == 35 ||
                        code == 52 || code == 55 || code == 56 || code == 92;
        int rotate = stopped || code < 0 || code == 7 || code == 22 || code == 33 || code == 35;
        int backoff = (!stopped && code == 0 && conn_bytes > 0) ? 0 :
                      (stalled_reconnects < 4 ? (int)(stalled_reconnects + 1) * 200 : 1000);
        if (retryable && reconnect_stream(rotate, backoff)) continue;
        transfer_failed = 1;
        transfer_code = code ? code : EIO;
        return 0;
    }
    return 0;
}

static size_t stream_read(void *dst, size_t size, int required)
{
    size_t copied = 0;
    while (copied < size) {
        if (probe_replaying && probe_prefix) {
            size_t count = probe_size - probe_offset;
            if (count > size - copied) count = size - copied;
            memcpy((unsigned char *)dst + copied, probe_prefix + probe_offset, count);
            probe_offset += count;
            copied += count;
            if (probe_offset == probe_size) {
                free(probe_prefix);
                probe_prefix = NULL;
            }
            continue;
        }
        if (stream_at == stream_end && !fill_stream(required || copied != 0)) break;
        size_t count = stream_end - stream_at;
        if (count > size - copied) count = size - copied;
        memcpy((unsigned char *)dst + copied, stream_read_buffer + stream_at, count);
        stream_at += count;
        copied += count;
    }
    return copied;
}

static uint64_t read_duration(void)
{
    char value[20] = "";
    int fd = openat(state, "duration", O_RDONLY | O_CLOEXEC | O_NOFOLLOW);
    if (fd < 0) return 0;
    ssize_t size = read(fd, value, sizeof(value) - 1);
    close(fd);
    if (size < 2 || value[size - 1] != '\n') return 0;
    unsigned ms = 0;
    for (ssize_t i = 0; i < size - 1; ++i) {
        if (value[i] < '0' || value[i] > '9') return 0;
        ms = ms * 10 + (unsigned)(value[i] - '0');
        if (ms > 1080000) return 0;
    }
    return ms;
}

static int owned_dir(const char *path)
{
    int fd = open(path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    struct stat st;
    if (fd >= 0 && (stock_fstat(fd, &st) || st.st_uid != geteuid() || (st.st_mode & 0077))) {
        close(fd);
        return -1;
    }
    return fd;
}

static int read_owned_line(int directory, const char *name, char *out, size_t capacity)
{
    int fd = openat(directory, name, O_RDONLY | O_NONBLOCK | O_NOFOLLOW | O_CLOEXEC);
    if (fd < 0) return 0;
    struct stat st;
    ssize_t count = -1;
    if (!stock_fstat(fd, &st) && S_ISREG(st.st_mode) && st.st_uid == geteuid())
        count = read(fd, out, capacity - 1);
    close(fd);
    if (count <= 0 || (size_t)count == capacity - 1 || out[count - 1] != '\n') return 0;
    out[count] = 0;
    return 1;
}

static int request_number(const char *text)
{
    int value = 0;
    for (; *text; ++text) {
        if (*text < '0' || *text > '9' || value > (INT_MAX - (*text - '0')) / 10) return 0;
        value = value * 10 + (*text - '0');
    }
    return value;
}

static unsigned read_preflight_seconds(int dir)
{
    char line[8];
    if (dir >= 0 && read_owned_line(dir, "probe-window", line, sizeof(line)) &&
        line[0] >= '1' && line[0] <= '0' + PREFLIGHT_MAX_SECONDS &&
        (line[1] == 0 || (line[1] == '\n' && line[2] == 0)))
        return (unsigned)(line[0] - '0');
    return PREFLIGHT_DEFAULT_SECONDS;
}

static int candidate_request_current(int parent, const char *expected, int64_t now)
{
    char line[96], *save;
    if (!read_owned_line(parent, "play-request", line, sizeof(line))) return !*expected;
    char *request = strtok_r(line, " \t\n", &save);
    char *pid = strtok_r(NULL, " \t\n", &save);
    char *expiry = strtok_r(NULL, " \t\n", &save);
    if (!request || !pid || !expiry || strtok_r(NULL, " \t\n", &save)) return !*expected;
    int owner = request_number(pid), expires = request_number(expiry);
    int active = owner > 1 && expires > now / 1000 && !kill((pid_t)owner, 0);
    return *expected ? active && !strcmp(request, expected) : !active;
}

static int wait_candidate(const char *path, const char *parent_path, const char *request)
{
    int candidate = owned_dir(path), parent = owned_dir(parent_path);
    int result = 1;
    unsigned timeout = read_preflight_seconds(candidate) * 1000;
    int64_t start = millis(), now;
    const struct timespec interval = {0, 50000000};
    while (candidate >= 0 && parent >= 0 && start >= 0 &&
           (now = millis()) >= start && now - start < timeout) {
        if (!candidate_request_current(parent, request, now)) { result = 5; break; }
        char line[86];
        if (read_owned_line(candidate, "status", line, sizeof(line))) {
            if (!strncmp(line, "ready ", 6)) { result = 0; break; }
            if (!strncmp(line, "error ", 6)) break;
        }
        nanosleep(&interval, NULL);
    }
    if (candidate >= 0) close(candidate);
    if (parent >= 0) close(parent);
    return result;
}

#include "../../common/music-channel-rules.h"

static int validate_rules(int switches)
{
    char rules[LX06_MUSIC_CHANNEL_BYTES + 2];
    size_t limit = switches ? LX06_MUSIC_CONTROL_BYTES : LX06_MUSIC_CHANNEL_BYTES;
    size_t length = fread(rules, 1, limit + 1, stdin);
    if (ferror(stdin) || length > limit || memchr(rules, 0, length))
        return 1;
    rules[length] = 0;
    return (switches ? lx06_music_switch_rules(rules, NULL) :
                       lx06_music_channels(rules, NULL, NULL)) != 0;
}

static int init_pcm_lock(void)
{
    pthread_mutexattr_t attr;
    if (pthread_mutexattr_init(&attr)) return pthread_mutex_init(&pcm_lock, NULL);
    /* Avoid priority inversion when delivery briefly waits for the decoder or mixer. */
    int result = pthread_mutexattr_setprotocol(&attr, PTHREAD_PRIO_INHERIT);
    if (!result) result = pthread_mutex_init(&pcm_lock, &attr);
    pthread_mutexattr_destroy(&attr);
    return result ? pthread_mutex_init(&pcm_lock, NULL) : 0;
}

static int play_verified_prefix(void)
{
    if (decoder) aacDecoder_Close(decoder);
    decoder = aacDecoder_Open(MP4_ADTS, 1);
    probe_replaying = 1;
    probe_dropped_pcm = 0;
    stream_at = stream_end; /* The bytes already in the read buffer are in the prefix. */
    decoded_frames = 0;
    sample_rate = channels = silent_prefix_frames = 0;
    rs_primed = 0;
    rs_phase = 0;
    prefix_complete = 0;
    pcm_count = pcm_read_at = pcm_write_at = 0;
    return decoder && convert();
}

int main(int argc, char **argv)
{
    if (argc == 2 && !strcmp(argv[1], "--progressive-mp4")) return 0;
    if (argc == 3 && !strcmp(argv[1], "--output-lane"))
        return lane_run(argv[2]);
    if (argc == 3 && !strcmp(argv[1], "--output-lane-ready"))
        return lane_ready(argv[2]) ? 0 : 1;
    if (argc == 2 && !strcmp(argv[1], "--output-lane-supported"))
        return 0;
    if (argc == 2 && !strcmp(argv[1], "--audio-preflight-supported"))
        return 0;
    if (argc == 2 && !strcmp(argv[1], "--validate-channels"))
        return validate_rules(0);
    if (argc == 2 && !strcmp(argv[1], "--validate-switch-rules"))
        return validate_rules(1);
    if (argc == 5 && !strcmp(argv[1], "--wait-ready"))
        return wait_candidate(argv[2], argv[3], argv[4]);
    if (argc != 3) return 2;
    if (init_pcm_lock()) return 2;
    umask(077);
    state = owned_dir(argv[1]);
    parent_path = argv[2];
    parent_state = owned_dir(parent_path);
    if (state < 0 || parent_state < 0) return 2;
    fast_handoff = faccessat(state, "lane-prefill", F_OK, 0) == 0;
    lane_stream = faccessat(state, "lane-stream", F_OK, 0) == 0;
    /* Use the full statically allocated 384 KiB PCM ring buffer (~2.2s cushion)
     * even on lane streams; startup latency is bounded by prefill_samples(). */
    queue_capacity = PCM_QUEUE_SAMPLES;
    expected_ms = read_duration();
    if (!expected_ms || !report("loading", 0, 0)) return 2;
    decoder = aacDecoder_Open(MP4_ADTS, 1);
    if (!decoder) return 2;
    /* Keep AAC decoding above mipns-xiaomi (-10); curl child resets to -4. */
    (void)setpriority(PRIO_PROCESS, 0, -12);
    download_pid = start_download(0);
    const int launched = download_pid > 0;
    if (launched) probe_prefix = malloc(PROBE_PREFIX_BYTES);
    int ok = launched && convert();
    if (!ok && !activated && audible && probe_dropped_pcm && probe_prefix)
        ok = play_verified_prefix();
    free(probe_prefix);
    probe_prefix = NULL;
    if (ok && !activated) ok = audible && pcm_count && start_playback();
    const char *stage = !launched ? "launch" : transfer_failed ? "download" : "stream";
    int detail = transfer_failed ? transfer_code : ok ? 0 : EINVAL;
    if (sink_started) {
        pthread_mutex_lock(&pcm_lock);
        stream_done = 1;
        pthread_cond_signal(&pcm_readable);
        pthread_mutex_unlock(&pcm_lock);
    }
    (void)reaper(1);
    if (sink_started) {
        (void)pthread_join(sink_thread, NULL);
        if (ok) {
            stage = sink_stage;
            detail = drain_result;
            ok = !sink_failed;
        }
    }
    if (mix_started) {
        atomic_store(&mix_stop, 1);
        (void)pthread_join(mix_thread, NULL);
    }
    if (playback) snd_pcm_close(playback);
    if (volume) snd_ctl_elem_value_free(volume);
    if (mixer) snd_ctl_close(mixer);
    if (decoder) aacDecoder_Close(decoder);
    if (lane_retired) { stage = "handoff"; detail = 0; ok = 1; }
    norm_publish_loudness(&norm_state, 1);
    report_finish(stage, detail);
    (void)report(ok ? "done" : "error", position(), ducked);
    return ok ? 0 : 1;
}
