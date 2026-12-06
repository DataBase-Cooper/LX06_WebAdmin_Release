/* Decode a bounded Bilibili AAC stream into LX06's independent music lane. */
#define _GNU_SOURCE
#include <errno.h>
#include <dlfcn.h>
#include <fcntl.h>
#include <limits.h>
#include <poll.h>
#include <pthread.h>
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
       PCM_BLOCK_FRAMES = 1920, PCM_PREFILL_MS = 160, PROBE_MAX_BYTES = 1280 * 1024,
       SIGNAL_WINDOW_MS = 20, SIGNAL_MAX_MS = 5000, SIGNAL_MIN_RMS = 40,
       PREFLIGHT_DEFAULT_SECONDS = 2, PREFLIGHT_MAX_SECONDS = 5, PROBE_PREFIX_BYTES = 256 * 1024,
       FLAC_PROBE_PREFIX_BYTES = 512 * 1024 };

static int state = -1, parent_state = -1;
static unsigned char stream_read_buffer[STREAM_READ_BYTES];
static size_t stream_at, stream_end;
static uint64_t received_bytes, decoded_frames, expected_ms;
/* A quiet intro can exceed the PCM queue before producing audible samples.
 * Retain a bounded encoded prefix so that it can be replayed from byte zero. */
static unsigned char *probe_prefix;
static size_t probe_size, probe_offset, probe_capacity;
static int probe_dropped_pcm, probe_replaying;
static int transfer_failed, transfer_code;
static unsigned reconnects, stalled_reconnects;
static uint64_t reconnect_anchor;
static void *decoder;
static snd_pcm_t *playback;
static int direct_output_lease = -1;
static snd_ctl_t *mixer;
static snd_ctl_elem_value_t *volume;
static unsigned sample_rate, channels;
static uint64_t frames;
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
static int gain[2], mix_ducked;

struct dialogue_gain {
    int64_t stock_seen_ms;
    int active;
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
    return frames && sample_rate ? (frames + silent_prefix_frames) * 1000 / sample_rate : 0;
}

static size_t prefill_samples(void)
{
    return (size_t)sample_rate * channels * (fast_handoff ? 40 : PCM_PREFILL_MS) / 1000;
}

static int configure_output(void);
static int owned_dir(const char *);
static int read_owned_line(int, const char *, char *, size_t);
static int candidate_request_current(int, const char *, int64_t);
#include "music-reference.inc"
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

static int script_session_open(void)
{
    int fd = open("/tmp/lx06-session.owner", O_RDONLY | O_NONBLOCK | O_NOFOLLOW | O_CLOEXEC);
    if (fd < 0) return 0;
    struct stat st;
    int held = !stock_fstat(fd, &st) && S_ISREG(st.st_mode) && st.st_uid == geteuid() &&
               flock(fd, LOCK_SH | LOCK_NB) && errno == EWOULDBLOCK;
    close(fd);
    return held;
}

#ifndef NATIVE_WAKE_RESULT
#define NATIVE_WAKE_RESULT "/tmp/lx06-native-request.result"
#endif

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
    struct timespec now;
    if (clock_gettime(CLOCK_MONOTONIC, &now) || now.tv_sec < 0) return 0;
    return local_stock_wake_start((uint64_t)now.tv_sec * 1000 + now.tv_nsec / 1000000);
}

static int hold_dialogue_gain(struct dialogue_gain *state, int64_t now_ms,
                              int stock, int script, long levels[2])
{
    /* The stock ASR and TTS callbacks may leave a gap between phases. Hold
     * the same attenuation through gaps; script ownership spans all phases. */
    if (stock) state->stock_seen_ms = now_ms;
    int reduce = script || stock ||
        (state->stock_seen_ms >= 0 && now_ms >= state->stock_seen_ms &&
         now_ms - state->stock_seen_ms < 950);
    if (!state->active || !reduce) {
        state->levels[0] = levels[0];
        state->levels[1] = levels[1];
    }
    state->active = reduce;
    levels[0] = state->levels[0];
    levels[1] = state->levels[1];
    return reduce;
}

static void update_gain(void)
{
    if (snd_ctl_elem_read(mixer, volume) < 0) return;
    int64_t now = millis();
    int stock = focused("pcm-stock-focus", now, 120) ||
                focused("pcm-stock-effects", now, 3) || local_stock_wake_focus();
    long steps[2] = {
        snd_ctl_elem_value_get_integer(volume, 0),
        snd_ctl_elem_value_get_integer(volume, 1),
    };
    int reduce = hold_dialogue_gain(&dialogue, now, stock, script_session_open(), steps);
    int levels[2];
    for (unsigned i = 0; i < 2; ++i) {
        long step = steps[i];
        if (step > 255) step = 255;
        double level = step > 0 ? 32768.0 : 0.0;
        if (step > 0) for (long j = step; j < 255; ++j) level *= 0.97723722096;
        levels[i] = (int)(reduce ? level / 3 : level);
    }
    pthread_mutex_lock(&pcm_lock);
    gain[0] = levels[0];
    gain[1] = levels[1];
    mix_ducked = reduce;
    pthread_mutex_unlock(&pcm_lock);
}

static void *watch_gain(void *unused)
{
    (void)unused;
    const struct timespec interval = {0, 100000000};
    while (!atomic_load(&mix_stop)) {
        pthread_mutex_lock(&pcm_lock);
        uint64_t played = live_position;
        int active = live_playing, reduced = live_duck;
        pthread_mutex_unlock(&pcm_lock);
        if (active && !report("live", played, reduced))
            atomic_store(&status_error, 1);
        update_gain();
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

static size_t read_pcm(int16_t *output, size_t limit, int levels[2])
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
    ducked = mix_ducked;
    pthread_cond_signal(&pcm_writable);
    pthread_mutex_unlock(&pcm_lock);
    return samples;
}

static int submit_pcm(int16_t *pcm, unsigned count, const int levels[2])
{
    for (unsigned i = 0; i < count; ++i)
        pcm[i] = (int16_t)((int32_t)pcm[i] * levels[i % channels] / 32768);
    unsigned left = count / channels, offset = 0, recoveries = 0;
    if (lane_client >= 0) {
        if (!lane_exchange(lane_started ? LANE_BLOCK : LANE_BEGIN, pcm, count)) return 0;
        lane_started = 1;
        frames += left;
        left = 0;
    }
    while (left) {
        int64_t started = millis();
        long written = snd_pcm_writei(playback, pcm + offset * channels, left);
        if (written < 0) {
            if (written == -EPIPE) report_underrun(started);
            if (++recoveries > 2 || snd_pcm_recover(playback, (int)written, 1) < 0) return 0;
            continue;
        }
        if (!written || (unsigned long)written > left) return 0;
        offer_music_reference(pcm + offset * channels, (unsigned)written);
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
    if (!playback && snd_pcm_open(&playback, "plug:dmixer", 0, 0) < 0) return 0;
    if (snd_pcm_set_params(playback,S16_LE,INTERLEAVED,channels,sample_rate,1,320000) < 0 &&
        snd_pcm_set_params(playback,S16_LE,INTERLEAVED,channels,sample_rate,1,160000) < 0) return 0;
    unsigned long buffer, period;
    snd_pcm_sw_params_t *params;
    if (!snd_pcm_get_params(playback,&buffer,&period) && period <= buffer / 2 &&
        !snd_pcm_sw_params_malloc(&params)) {
        /* Fill the larger ring after starting so resilience does not add startup latency. */
        if (!snd_pcm_sw_params_current(playback,params) &&
            !snd_pcm_sw_params_set_start_threshold(playback,params,period*2))
            (void)snd_pcm_sw_params(playback,params);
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
        direct_output_lease = lease_pcm_output(parent_state, 350);
        if (direct_output_lease < 0) sink_stage = "output-busy";
        ok = direct_output_lease >= 0 && configure_output();
    }
    if (ok) {
        /* Keep delivery ahead of search and shell work while leaving the
         * stock recorder and echo canceller (-10) ahead of music. */
        (void)setpriority(PRIO_PROCESS, 0, -8);
    }
    int16_t block[PCM_BLOCK_FRAMES * 2];
    while (ok) {
        int levels[2];
        size_t count = read_pcm(block, PCM_BLOCK_FRAMES * channels, levels);
        if (!count) break;
        ok = submit_pcm(block, (unsigned)count, levels);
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
    if (download_pid > 0 && !lane_stream) (void)resize_download_pipe(STDIN_FILENO, STREAM_PIPE_BYTES);
    if (!start_mixer()) return 0;
    update_gain();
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

static int queue_decoded_pcm(const int16_t *pcm, unsigned rate, unsigned count_channels, unsigned frames)
{
    if (lane_stream && !first_decoded_ms) first_decoded_ms = millis();
    if (!sample_rate) {
        sample_rate = rate;
        channels = count_channels;
    }
    if (sample_rate != rate || channels != count_channels) return 0;
    decoded_frames += frames;
    unsigned skipped = skip_digital_silence(pcm, frames);
    unsigned remaining = frames - skipped;
    if (!remaining) return 1;
    const int16_t *signal = pcm + skipped * channels;
    if (!activated) {
        if (!check_audio_signal(signal, remaining)) return 0;
        if (probe_dropped_pcm ||
            (!audible && remaining * channels > PCM_QUEUE_SAMPLES - pcm_count)) {
            probe_dropped_pcm = 1;
            /* End this pass once the quiet opening is proven to lead to audio. */
            return !audible && probe_prefix != NULL;
        }
        if (audible && !probe_replaying) {
            free(probe_prefix);
            probe_prefix = NULL;
        }
    }
    return queue_pcm(signal, remaining * channels);
}

static int decode_packet(const unsigned char *header, const unsigned char *data, unsigned size)
{
    unsigned char adts[8191];
    int16_t pcm[4096];
    if (size > sizeof(adts) - 7) return 0;
    memcpy(adts, header, 7);
    memcpy(adts + 7, data, size);
    unsigned char *input = adts;
    unsigned total = size + 7, valid = total;
    if (aacDecoder_Fill(decoder, &input, &total, &valid) || valid ||
        aacDecoder_DecodeFrame(decoder, pcm, sizeof(pcm) / sizeof(*pcm), 0)) return 0;
    const struct stream_info *info = aacDecoder_GetStreamInfo(decoder);
    if (!info || info->channels < 1 || info->channels > 2 || info->sample_rate < 8000 ||
        info->sample_rate > 96000 || info->frame_size < 1 || info->frame_size > 2048) return 0;
    return queue_decoded_pcm(pcm, (unsigned)info->sample_rate, (unsigned)info->channels,
                             (unsigned)info->frame_size);
}

static size_t stream_read(void *dst, size_t size, int required);

#include "bili-fmp4.inc"
#include "bili-flac.inc"
#include "bili-mp3.inc"

static pid_t start_download(uint64_t offset)
{
    char resume[24];
    int pipes[2];
    /* The parent renames the candidate directory when activating it. */
    int origin = openat(state, "origin", O_RDONLY | O_CLOEXEC | O_NOFOLLOW);
    if (origin < 0) return -1;
    if (pipe(pipes)) { close(origin); return -1; }
    snprintf(resume, sizeof(resume), "%llu", (unsigned long long)offset);
    /* Explicit --continue-at requires the server to honor the byte offset. */
    char *args[] = {"curl", "-qfsS", "--config", "-", "--proto", "=https", "--connect-timeout",
                    "3", "--max-time", "1080", "-o", "-", NULL, NULL, NULL};
    if (offset) { args[12] = "--continue-at"; args[13] = resume; }
    if (!resize_download_pipe(pipes[0], activated && !lane_stream ? STREAM_PIPE_BYTES : CANDIDATE_PIPE_BYTES)) {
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

static int reconnect_stream(void)
{
    enum { MAX_RESUMES = 16, MAX_STALLED = 2, MIN_PROGRESS = 64 * 1024 };
    if (!received_bytes || reconnects >= MAX_RESUMES) return 0;
    /* A CDN can close successive partial responses even when each Range
     * request delivered useful data. Limit consecutive stalls separately. */
    if (received_bytes - reconnect_anchor >= MIN_PROGRESS) {
        reconnect_anchor = received_bytes;
        stalled_reconnects = 0;
    }
    if (stalled_reconnects >= MAX_STALLED) return 0;
    pthread_mutex_lock(&pcm_lock);
    if (!sink_failed) download_pid = start_download(received_bytes);
    int live = download_pid > 0;
    pthread_mutex_unlock(&pcm_lock);
    if (live) {
        ++stalled_reconnects;
        char line[68];
        int size = snprintf(line, sizeof(line), "%lld %u %llu\n", (long long)millis(), ++reconnects,
                            (unsigned long long)received_bytes);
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
        int ready;
        do { ready = poll(&pipe_fd, 1, received_bytes ? 900 : 5000); } while (ready < 0 && errno == EINTR);
        ssize_t n = 0;
        if (ready > 0) {
            do { n = read(STDIN_FILENO, stream_read_buffer, sizeof(stream_read_buffer)); } while (n < 0 && errno == EINTR);
        }
        if (n > 0) {
            if (lane_stream && !received_bytes) first_input_ms = millis();
            received_bytes += (size_t)n;
            if (!activated && received_bytes > PROBE_MAX_BYTES) return 0;
            if (probe_prefix && !probe_replaying) {
                if ((size_t)n <= probe_capacity - probe_size) {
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
        if ((stopped || code == 0 || code == 18 || code == 28 || code == 52 ||
             code == 55 || code == 56 || code == 92) && reconnect_stream()) continue;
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

static int play_verified_prefix(int flac)
{
    if (!flac) {
        if (decoder) aacDecoder_Close(decoder);
        decoder = aacDecoder_Open(MP4_ADTS, 1);
    }
    probe_replaying = 1;
    probe_dropped_pcm = 0;
    stream_at = stream_end; /* The bytes already in the read buffer are in the prefix. */
    decoded_frames = 0;
    sample_rate = channels = silent_prefix_frames = 0;
    prefix_complete = 0;
    pcm_count = pcm_read_at = pcm_write_at = 0;
    return flac ? convert_flac() : decoder && convert();
}

int main(int argc, char **argv)
{
    if (argc == 2 && !strcmp(argv[1], "--progressive-mp4")) return 0;
    if (argc == 2 && !strcmp(argv[1], "--stream-flac")) return 0;
    if (argc == 2 && !strcmp(argv[1], "--stream-mp3")) return 0;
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
    if (lane_stream) queue_capacity = LANE_QUEUE_SAMPLES;
    expected_ms = read_duration();
    if (!expected_ms || !report("loading", 0, 0)) return 2;
    int flac = faccessat(state, "flac", F_OK, 0) == 0;
    int mp3 = faccessat(state, "mp3", F_OK, 0) == 0;
    if (!flac && !mp3) {
        decoder = aacDecoder_Open(MP4_ADTS, 1);
        if (!decoder) return 2;
    }
    /* The downloader inherits this priority, keeping playback ahead of search. */
    (void)setpriority(PRIO_PROCESS, 0, -4);
    download_pid = start_download(0);
    const int launched = download_pid > 0;
    if (launched && !mp3) {
        probe_capacity = flac ? FLAC_PROBE_PREFIX_BYTES : PROBE_PREFIX_BYTES;
        probe_prefix = malloc(probe_capacity);
    }
    int ok = launched && (flac ? convert_flac() : mp3 ? convert_mp3() : convert());
    if (!ok && !activated && audible && probe_dropped_pcm && probe_prefix)
        ok = play_verified_prefix(flac);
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
    if (direct_output_lease >= 0) close(direct_output_lease);
    if (volume) snd_ctl_elem_value_free(volume);
    if (mixer) snd_ctl_close(mixer);
    if (decoder) aacDecoder_Close(decoder);
    if (lane_retired) { stage = "handoff"; detail = 0; ok = 1; }
    report_finish(stage, detail);
    (void)report(ok ? "done" : "error", position(), ducked);
    return ok ? 0 : 1;
}
