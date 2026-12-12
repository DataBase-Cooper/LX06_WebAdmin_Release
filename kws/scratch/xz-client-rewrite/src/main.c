#define _POSIX_C_SOURCE 200809L
/* LX06 Xiaozhi session orchestration. Authentication/configuration is supplied
 * by the user's private deployment; it does not belong in the source archive.
 * XZ_BARGE_ANY selects native speech interruption or Xiaomi control-word ASR.
 * In the explicit dual modes a goodbye exits once; an interruption aborts one
 * reply and resumes listening on the same connection. Reject delayed ASR from
 * older reply tags and residual TTS frames until the next genuine TTS start,
 * otherwise a second listen-start can discard the user's immediate follow-up.
 */
#include "aec.h"
#include "input_gain.h"
#include "event.h"
#include "home_mcp.h"
#include "greeting.h"
#include "../../../lx06-installer/runtime/doubao/src/echo.h"
#include "identity.h"
#include "json.h"
#include "opus_codec.h"
#include "player.h"
#include "../../../lx06-installer/hooks/xiaoai/dialog-light.h"
#include "../../../lx06-installer/runtime/common/control_asr.h"
#include "protocol.h"
#include "session.h"
#include "text_match.h"
#include "talk.h"
#include "task_poll.h"
#include "timeline.h"
#include "ws.h"

#include <errno.h>
#include <fcntl.h>
#include <math.h>
#include <poll.h>
#include <signal.h>
#include <stddef.h>
#include <stdatomic.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <time.h>
#include <unistd.h>

#define XZ_MIC_RATE 16000
#define XZ_FRAME_MS 60
#define XZ_MIC_SAMPLES (XZ_MIC_RATE * XZ_FRAME_MS / 1000)
#define XZ_MIC_BYTES (XZ_MIC_SAMPLES * sizeof(int16_t))
#define XZ_OPUS_PACKET_CAP 4000
#define XZ_MAX_SERVER_SAMPLES 2880
#define XZ_REFERENCE_RATE 16000
#define XZ_REFERENCE_SECONDS 8
#define XZ_REFERENCE_CAPACITY (XZ_REFERENCE_RATE * XZ_REFERENCE_SECONDS)
#define XZ_MESSAGE_CAP XZ_WS_MAX_MESSAGE
#define XZ_MANUAL_WORD_QUIET_MS 180u
#define XZ_MANUAL_WORD_GAP_MS 300u
#define XZ_MANUAL_SEGMENT_END_MS 540u
#define XZ_MANUAL_PENDING_FRAMES 25u
#define XZ_TURN_TRANSCRIPT_TIMEOUT_MS 8000u
#define XZ_MANUAL_TURN_TAG (UINT64_C(1) << 63)
#define XZ_MANUAL_HOLD_FRAMES 80u /* Up to 4.8 s for a delayed auxiliary ASR final. */
#define XZ_MANUAL_LEAD_FRAMES 5u
#define XZ_FIRST_VOICE_LEAD_FRAMES 5u /* 300 ms at 60 ms per packet */
#define XZ_FIRST_VOICE_BLOCK 320u
#define XZ_FIRST_VOICE_HISTORY 0x7fffu  /* fifteen 20 ms blocks */
#define XZ_KEEPALIVE_INTERVAL_MS 25000u
#define XZ_TASK_QUIET_MS 3000u
#define XZ_BARGE_HISTORY 36u /* 2.16 seconds of filtered PCM */
#define XZ_BARGE_DEFAULT_RMS 1400u
#define XZ_STARTUP_AUDIO_MAX (64u * 1024u)
#define XZ_STARTUP_SPEECH_MAX_MS 15000u
#define XZ_STARTUP_LEAD XZ_FIRST_VOICE_LEAD_FRAMES
#define XZ_STARTUP_LISTEN_GRACE_MS 600u

_Static_assert(ATOMIC_INT_LOCK_FREE==2,"the stop signal requires lock-free atomics");
static atomic_int g_stop_requested;
static const char *g_listen_mode = "auto";
static unsigned g_listen_pause_ms;
static unsigned g_manual_speech_frames;
static unsigned g_manual_quiet_ms;
static uint64_t g_turn_transcript_deadline;
static const char *g_manual_end_word = "";
static uint64_t g_manual_turn;
typedef struct {
    size_t size;
    unsigned char data[XZ_OPUS_PACKET_CAP];
} xz_held_packet;
typedef struct {
    uint64_t first, next, cue_at;
    xz_held_packet packets[XZ_MANUAL_HOLD_FRAMES];
    int16_t lead[XZ_MANUAL_LEAD_FRAMES][XZ_MIC_SAMPLES];
    unsigned lead_next, lead_used;
} xz_manual_audio;
static xz_manual_audio *g_manual_audio;
static const char *g_interrupt_list = "";
static const char *g_open_list = "";
static int g_phrase_uplink = 0;
static int g_keyword_mode, g_human_mode, g_waiting, g_interrupt_consumed;
static uint64_t g_reply_serial=1;
static int g_discard_reply_tail;
static int g_skip_completion_sentence;

static void on_signal(int signal_number) {
    (void)signal_number;
    g_stop_requested = 1;
}

/* keeper 受限作业的 RLIMIT_FSIZE（64KB）被写超限时，内核给写进程发 SIGXFSZ
   （默认动作是终止）。这里把时间线日志截断为 0，下一次 O_APPEND 写自动
   从 0 重新开始，长会话不因日志超限中途死掉。处理程序内只做 ftruncate
   （async-signal-safe），不做任何 I/O 格式化。 */
static int g_xfsz_fd = -1;
static int g_talk_fd = -1;
static xz_talk *g_talk = NULL;
static void on_xfsz(int signal_number) {
    (void)signal_number;
    if (g_xfsz_fd >= 0) (void)ftruncate(g_xfsz_fd, 0);
    if (g_talk_fd >= 0) (void)ftruncate(g_talk_fd, 0);
}

static uint64_t monotonic_ms(void) {
    struct timespec ts;
    if (clock_gettime(CLOCK_MONOTONIC, &ts) != 0) return 0;
    return (uint64_t)ts.tv_sec * 1000u + (uint64_t)ts.tv_nsec / 1000000u;
}

static void sleep_ms(unsigned milliseconds) {
    struct timespec delay = {
        (time_t)(milliseconds / 1000u), (long)(milliseconds % 1000u) * 1000000L
    };
    while (nanosleep(&delay, &delay) != 0 && errno == EINTR) {}
}

static const char *env_or(const char *name, const char *fallback) {
    const char *value = getenv(name);
    return value && *value ? value : fallback;
}

static int env_enabled(const char *name, int fallback) {
    const char *value = getenv(name);
    if (!value || !*value) return fallback;
    return strcmp(value, "1") == 0 || strcmp(value, "true") == 0 ||
           strcmp(value, "yes") == 0 || strcmp(value, "on") == 0;
}

static long env_long(const char *name, long fallback, long minimum, long maximum) {
    const char *value = getenv(name);
    if (!value || !*value) return fallback;
    char *end = NULL;
    errno = 0;
    long parsed = strtol(value, &end, 10);
    if (errno || !end || *end || parsed < minimum || parsed > maximum) return fallback;
    return parsed;
}

static void xz_user_log(const char *tag, const char *text) {
    if (!tag || !text || !*text) return;
    char clean[1024];
    size_t out = 0;
    const unsigned char *p = (const unsigned char *)text;
    while (*p && out < sizeof(clean) - 5) {
        /* Strip internal cloud tool-invocation markers like "% self.music.playback..." */
        if (strcmp(tag,"新闻原文") && *p == '%' && p[1] == ' ') {
            const unsigned char *q = p + 2;
            while (*q && ((*q >= 'a' && *q <= 'z') || (*q >= 'A' && *q <= 'Z') ||
                          (*q >= '0' && *q <= '9') || *q == '_' || *q == '.' || *q == '-')) q++;
            if (q > p + 2) {
                while (*q == ' ' || *q == '.') q++;
                p = q;
                continue;
            }
        }
        unsigned char ch = *p;
        if (ch == '\r' || ch == '\n' || ch == '\t') {
            if (out && clean[out - 1] != ' ') clean[out++] = ' ';
            p++;
            continue;
        }
        if (ch < 0x20) { p++; continue; }
        if (ch >= 0x80) {
            size_t w = (ch >= 0xf0) ? 4 : (ch >= 0xe0) ? 3 : (ch >= 0xc0) ? 2 : 1;
            if (out + w >= sizeof(clean) - 1) break;
            for (size_t k = 0; k < w && p[k]; k++) clean[out++] = (char)p[k];
            p += w;
        } else {
            clean[out++] = (char)ch;
            p++;
        }
    }
    while (out && clean[out - 1] == ' ') out--;
    size_t start = 0;
    while (start < out && clean[start] == ' ') start++;
    if (start >= out) return;
    clean[out] = '\0';
    time_t now = time(NULL);
    struct tm tmv;
    char ts[32] = "";
    if (localtime_r(&now, &tmv))
        (void)strftime(ts, sizeof(ts), "%Y-%m-%d %H:%M:%S ", &tmv);
    fprintf(stderr, "%s[%s] %s\n", ts, tag, clean + start);
    fflush(stderr);
}

/* Each news item is independent in the Web88 log. Bound each write
 * below the per-line limit without dropping a long tail or splitting UTF-8. */
static int xz_news_has_decimal(const char *text) {
    for (const char *p=text+1; *text && *p; ++p)
        if (*p=='.' && p[-1]>='0' && p[-1]<='9' && p[1]>='0' && p[1]<='9') return 1;
    return 0;
}

static void log_news_source(const char *p) {
    while (*p) {
        p += strspn(p, "\n\r");
        size_t len=strcspn(p,"\r\n");
        if (!len) break;
        while (len) {
            size_t n=len<780?len:780;
            while (n<len && ((unsigned char)p[n]&0xc0)==0x80) --n;
            if (!n) return;
            char line[781];
            memcpy(line,p,n); line[n]=0;
            xz_user_log("新闻原文",line);
            p+=n; len-=n;
        }
    }
}

static void emit(xz_timeline *timeline, const char *event, const char *format, ...) {
    char details[320] = "";
    if (format && *format) {
        va_list args;
        va_start(args, format);
        int written=vsnprintf(details, sizeof(details), format, args);
        if(written>=(int)sizeof(details)) {
            size_t end=strlen(details),lead=end;
            while(lead && ((unsigned char)details[lead-1]&0xc0)==0x80)lead--;
            if(lead) {
                lead--;
                unsigned char c=(unsigned char)details[lead];
                size_t width=c>=0xf0?4:c>=0xe0?3:c>=0xc0?2:1;
                if(end-lead<width)details[lead]=0;
            }
        }
        va_end(args);
    }
    (void)xz_timeline_emit(timeline, event, details);
}

static FILE *open_timeline(void) {
    const char *path = getenv("XZ_TIMELINE_FILE");
    if (!path || !*path || strcmp(path, "-") == 0 || strcmp(path, "stderr") == 0)
        return stderr;
    if (strcmp(path, "stdout") == 0) return stdout;
    FILE *stream = fopen(path, "a+");
    if (!stream)
        /* 受限 uid 下日志文件可能缺失或不可写：不能因为打不开日志就杀会话，
           降级到 /dev/null 继续运行。 */
        stream = fopen("/dev/null", "a");
    if (stream) setvbuf(stream, NULL, _IOLBF, 0);
    return stream;
}

static int read_device_id(char *out, size_t capacity) {
    if (!out || capacity < 2) return -1;
    const char *configured = getenv("XZ_DEVICE_ID");
    if (configured && *configured) {
        if (strlen(configured) >= capacity) return -1;
        strcpy(out, configured);
        return 0;
    }
    FILE *file = fopen("/sys/class/net/wlan0/address", "r");
    if (!file) return -1;
    int ok = fgets(out, (int)capacity, file) != NULL;
    fclose(file);
    if (!ok) return -1;
    out[strcspn(out, "\r\n")] = '\0';
    return out[0] ? 0 : -1;
}

static int open_microphone(const char *path, int *is_fifo) {
    int fd = open(path, O_RDONLY | O_NONBLOCK);
    if (fd < 0) return -1;
    errno = 0;
    *is_fifo = lseek(fd, 0, SEEK_CUR) < 0 && errno == ESPIPE;
    return fd;
}

static int wait_for_microphone(const char *path, int timeout_ms, int *is_fifo) {
    uint64_t deadline = monotonic_ms() + (uint64_t)timeout_ms;
    do {
        int fd = open_microphone(path, is_fifo);
        if (fd >= 0) return fd;
        sleep_ms(50);
    } while (!g_stop_requested && monotonic_ms() < deadline);
    return -1;
}

static int send_text(xz_ws *ws, xz_timeline *timeline, const char *event,
                     const char *json) {
    if (xz_ws_send_text(ws, json) != 0) {
        emit(timeline, "WS_SEND_ERROR", "kind=%s", event);
        return -1;
    }
    emit(timeline, event, "bytes=%zu", strlen(json));
    return 0;
}

static int append_spoken_text(char *target, size_t capacity, const char *text) {
    size_t used = strlen(target), incoming = strlen(text);
    if (incoming == 0) return 0;
    if (used && used + 1 < capacity) target[used++] = ' ';
    size_t copy = capacity - used - 1;
    if (incoming > copy) incoming = copy;
    memcpy(target + used, text, incoming);
    target[used + incoming] = '\0';
    return 0;
}

typedef struct {
    int16_t samples[XZ_REFERENCE_CAPACITY];
    uint64_t total_samples;
    uint64_t start_mono_ms;
    int started;
} xz_reference_ring;

static void reference_append(xz_reference_ring *ring, const int16_t *pcm,
                             size_t samples, int sample_rate) {
    if (!ring || !pcm || samples == 0 || (sample_rate != 16000 && sample_rate != 24000)) return;
    if (!ring->started) {
        ring->started = 1;
        ring->start_mono_ms = monotonic_ms();
        ring->total_samples = 0;
    }
    size_t output_samples = (size_t)((uint64_t)samples * XZ_REFERENCE_RATE /
                                     (unsigned)sample_rate);
    for (size_t i = 0; i < output_samples; ++i) {
        double source_position = (double)i * sample_rate / XZ_REFERENCE_RATE;
        size_t left = (size_t)source_position;
        size_t right = left + 1 < samples ? left + 1 : left;
        double fraction = source_position - left;
        double value = pcm[left] * (1.0 - fraction) + pcm[right] * fraction;
        ring->samples[ring->total_samples % XZ_REFERENCE_CAPACITY] = (int16_t)value;
        ring->total_samples++;
    }
}

static void reference_frame(const xz_reference_ring *ring, uint64_t capture_start_ms,
                            unsigned output_delay_ms, int16_t *out) {
    memset(out, 0, XZ_MIC_BYTES);
    if (!ring || !ring->started || capture_start_ms < ring->start_mono_ms + output_delay_ms)
        return;
    uint64_t offset_ms = capture_start_ms - ring->start_mono_ms - output_delay_ms;
    uint64_t first_sample = offset_ms * XZ_REFERENCE_RATE / 1000u;
    uint64_t oldest = ring->total_samples > XZ_REFERENCE_CAPACITY ?
                      ring->total_samples - XZ_REFERENCE_CAPACITY : 0;
    for (size_t i = 0; i < XZ_MIC_SAMPLES; ++i) {
        uint64_t index = first_sample + i;
        if (index >= oldest && index < ring->total_samples)
            out[i] = ring->samples[index % XZ_REFERENCE_CAPACITY];
    }
}

static unsigned samples_rms(const int16_t *pcm, size_t samples) {
    uint64_t energy = 0;
    for (size_t i = 0; i < samples; ++i)
        energy += (int32_t)pcm[i] * pcm[i];
    return (unsigned)sqrt((double)energy / samples);
}

static unsigned frame_rms(const int16_t *pcm) {
    return samples_rms(pcm, XZ_MIC_SAMPLES);
}

static int samples_speech_like(const int16_t *pcm, size_t samples, unsigned rms) {
    if (rms < 250) return 0;
    unsigned crossings = 0;
    for (size_t i = 1; i < samples; ++i)
        if ((pcm[i - 1] < 0 && pcm[i] >= 0) || (pcm[i - 1] >= 0 && pcm[i] < 0))
            crossings++;
    return crossings * 100u >= samples && crossings * 10u <= samples * 3u;
}

static int frame_speech_like(const int16_t *pcm, unsigned rms) {
    return samples_speech_like(pcm, XZ_MIC_SAMPLES, rms);
}

typedef struct {
    unsigned speech, strong, onset, noise_rms;
} xz_first_voice;

#include "first-music-reference.inc"

static int observe_first_voice(xz_first_voice *gate, const int16_t *pcm,
                               xz_first_music_reference *music) {
    uint64_t now=monotonic_ms();
    receive_first_music_reference(music,now);
    int playing_music = music && music->fd >= 0 && music->received &&
                        now - music->reference.accepted_at_ms < 600;
    for (size_t at = 0; at < XZ_MIC_SAMPLES; at += XZ_FIRST_VOICE_BLOCK) {
        unsigned rms = samples_rms(pcm + at, XZ_FIRST_VOICE_BLOCK);
        int speech = samples_speech_like(pcm + at, XZ_FIRST_VOICE_BLOCK, rms);
        if (speech && playing_music &&
            db_echo_playback_fit(&music->reference,(const unsigned char *)(pcm+at),now)>=0.54)
            speech=0;
        if (playing_music) {
            /* The stock DNN can amplify residual vocals. Count a soft onset
             * only when clear voice blocks rise above the recent local floor. */
            if (!gate->noise_rms) gate->noise_rms = 250;
            unsigned peak = gate->noise_rms * 2;
            unsigned level = rms < peak ? rms : peak;
            unsigned onset = speech && rms >= 420 && rms >= peak;
            gate->onset = ((gate->onset << 1) | onset) & XZ_FIRST_VOICE_HISTORY;
            gate->noise_rms = (31 * gate->noise_rms + level + 16) / 32;
        }
        gate->speech = ((gate->speech << 1) | speech) & XZ_FIRST_VOICE_HISTORY;
        gate->strong = ((gate->strong << 1) | (speech && rms >= 600)) & XZ_FIRST_VOICE_HISTORY;
    }
    if (playing_music)
        return (gate->onset & 7u) && __builtin_popcount(gate->onset) >= 7 &&
               __builtin_popcount(gate->speech) >= 9;
    gate->onset = 0;
    gate->noise_rms = 0;
    return (gate->speech & 7u) && (__builtin_popcount(gate->speech) >= 14 ||
                                 __builtin_popcount(gate->strong) >= 13);
}

typedef struct {
    xz_first_voice voice;
    int16_t pcm[XZ_FIRST_VOICE_LEAD_FRAMES][XZ_MIC_SAMPLES];
    unsigned next, used;
} xz_first_uplink;

typedef struct {
    int16_t pcm[XZ_BARGE_HISTORY][XZ_MIC_SAMPLES];
    unsigned next, used;
    uint64_t last_voice, partial_since, guard_tail_until;
    char partial[2048];
} xz_human_barge;

static void observe_playback(void *context, const unsigned char *pcm, size_t bytes,
                             unsigned rate) {
    db_echo_reference_rate(context, pcm, bytes, monotonic_ms(), rate);
}

typedef struct {
    atomic_int handoff;
    xz_greeting_clip clip;
    xz_player *player;
    xz_opus_codec *codec;
    const char *program, *device;
    xz_input_gain *gain;
    int mic_fd, is_fifo, unavailable, spoke, played, interrupted, overflow, eof;
    int interrupt_on_speech, greeting_error, pending_guarded;
    unsigned used_frames, speech_ms, quiet_ms, end_ms;
    unsigned guarded_frames;
    size_t used, pending_size;
    int16_t pending[XZ_MIC_SAMPLES];
    xz_first_voice voice;
    xz_first_music_reference *music;
    unsigned char audio[XZ_STARTUP_AUDIO_MAX];
} xz_startup;

static void startup_capture(xz_startup *start, int16_t *pcm, int speech) {
    unsigned char packet[XZ_OPUS_PACKET_CAP];
    if (!start->spoke) {
        start->spoke = observe_first_voice(&start->voice, pcm, start->music);
    }
    if (speech) start->quiet_ms=0;
    else if (start->spoke) {
        if (start->quiet_ms>=start->end_ms) return;
        start->quiet_ms+=XZ_FRAME_MS;
    }
    if (start->spoke && (start->speech_ms+=XZ_FRAME_MS)>XZ_STARTUP_SPEECH_MAX_MS) {
        start->overflow=1;
        return;
    }
    if (start->overflow) return;
    xz_input_gain_apply(start->gain,pcm,XZ_MIC_SAMPLES,1);
    int size=xz_opus_encode(start->codec,pcm,XZ_MIC_SAMPLES,packet,sizeof(packet));
    if (size<=0) {start->unavailable=1;return;}
    if (!start->spoke && start->used_frames==XZ_STARTUP_LEAD) {
        size_t oldest=2u+start->audio[0]*256u+start->audio[1];
        memmove(start->audio,start->audio+oldest,start->used-oldest);
        start->used-=oldest;
        --start->used_frames;
    }
    if (start->used+2u+(size_t)size>sizeof(start->audio)) {start->overflow=1;return;}
    start->audio[start->used++]=(unsigned char)(size>>8);
    start->audio[start->used++]=(unsigned char)size;
    memcpy(start->audio+start->used,packet,(size_t)size);
    start->used+=(size_t)size;
    ++start->used_frames;
}

static void *startup_worker(void *context) {
    xz_startup *start=context;
    db_echo echo={0};
    echo.speech_rms=DB_BARGE_DEFAULT_RMS;
    echo.require_reference=1;
    int echo_ready=start->clip.file && pthread_mutex_init(&echo.lock,NULL)==0;
    int output=0;
    unsigned interrupt_frames=0;
    xz_greeting_stream stream={0};
    if (start->clip.file && echo_ready && !xz_player_init(start->player)) {
        start->player->observe_pcm=observe_playback;
        start->player->observe_context=&echo;
        output=xz_greeting_stream_start(&stream,&start->clip,start->player,
                                        start->program,start->device)==0;
        if (!output) {
            start->greeting_error=1;
            xz_player_destroy(start->player);
        }
    }
    uint64_t tail_until=0, playback_deadline=monotonic_ms()+XZ_GREETING_PLAYBACK_TIMEOUT_MS;
    for (;;) {
        uint64_t now=monotonic_ms();
        if (g_stop_requested || atomic_load(&start->handoff)<0) break;
        if (output) {
            start->played|=xz_player_pcm_written_total(start->player)>0;
            int code=0;
            if (xz_player_poll(start->player,&code) || now>=playback_deadline ||
                xz_greeting_stream_pump(&stream,&start->clip,start->player)) {
                start->greeting_error=code || !stream.finished || now>=playback_deadline;
                xz_player_destroy(start->player);
                output=0;
                tail_until=now+220;
            }
        }
        if (!output && now>=tail_until && atomic_load(&start->handoff)) {
            if (echo_ready && start->interrupt_on_speech && echo.lead_count==DB_ECHO_LEAD_FRAMES) {
                /* The echo gate is three 20 ms blocks behind input. Drain
                 * those samples before the live reader takes the same FIFO. */
                int16_t remaining[XZ_MIC_SAMPLES];
                const unsigned char silence[DB_ECHO_FRAME_BYTES]={0};
                for (size_t i=0;i<sizeof(remaining);i+=DB_ECHO_FRAME_BYTES)
                    db_echo_filter(&echo,silence,0,now,(unsigned char *)remaining+i);
                unsigned rms=frame_rms(remaining);
                startup_capture(start,remaining,frame_speech_like(remaining,rms));
            }
            break;
        }
        struct pollfd microphone={start->mic_fd,POLLIN,0};
        if (start->eof || start->unavailable || poll(&microphone,1,15)<=0 ||
            !(microphone.revents & POLLIN)) {
            sleep_ms(5);
            continue;
        }
        ssize_t bytes=read(start->mic_fd,(unsigned char *)start->pending+start->pending_size,
                           sizeof(start->pending)-start->pending_size);
        if (!bytes && !start->is_fifo) start->eof=1;
        if (bytes<0 && errno!=EAGAIN && errno!=EWOULDBLOCK && errno!=EINTR) start->unavailable=1;
        if (bytes<=0) continue;
        start->pending_guarded |= !start->interrupt_on_speech && (output || now<tail_until);
        start->pending_size+=(size_t)bytes;
        if (start->pending_size!=sizeof(start->pending)) continue;
        start->pending_size=0;
        if (start->pending_guarded) {
            /* A greeting that cannot be interrupted owns the microphone
             * window through playback drain. Do not give its echo to VAD. */
            start->pending_guarded=0;
            ++start->guarded_frames;
            continue;
        }
        int16_t clean[XZ_MIC_SAMPLES];
        unsigned char *from=(unsigned char *)start->pending, *to=(unsigned char *)clean;
        if (echo_ready && start->interrupt_on_speech) {
            for (size_t i=0;i<sizeof(clean);i+=DB_ECHO_FRAME_BYTES)
                db_echo_filter(&echo,from+i,(output && start->played) || now<tail_until,now,to+i);
        } else memcpy(clean,start->pending,sizeof(clean));
        unsigned rms=frame_rms(clean);
        int speech=frame_speech_like(clean,rms);
        if (output && start->played && speech) ++interrupt_frames;
        else interrupt_frames=0;
        if (start->interrupt_on_speech && interrupt_frames>=3) {
            start->interrupted=1;
            start->played|=xz_player_pcm_written_total(start->player)>0;
            xz_player_destroy(start->player);
            output=0;
            tail_until=now+220;
        }
        startup_capture(start,clean,speech);
    }
    if (output) xz_player_destroy(start->player);
    xz_greeting_stream_close(&stream);
    xz_greeting_close(&start->clip);
    if (echo_ready) pthread_mutex_destroy(&echo.lock);
    return NULL;
}

static xz_timeline *first_packet_trace;

static int send_microphone_packet(xz_ws *ws, const unsigned char *packet, size_t size) {
    if (xz_ws_send_binary(ws, packet, size)) return -1;
    if (first_packet_trace) {
        emit(first_packet_trace, "FIRST_USER_OPUS_SENT", "bytes=%zu", size);
        first_packet_trace = NULL;
    }
    return 0;
}

static int startup_send(const xz_startup *start,xz_ws *ws) {
    for (size_t at=0;at<start->used;) {
        size_t size=start->audio[at]*256u+start->audio[at+1];
        at+=2;
        if (g_stop_requested || send_microphone_packet(ws,start->audio+at,size)) return -1;
        at+=size;
    }
    return 0;
}

static unsigned char pending_playback[XZ_PLAYER_QUEUE_CAPACITY];
static size_t pending_playback_bytes;

static struct held_music_feedback {
    size_t start;
    char text[512];
    int holding, muted, overflow;
} music_feedback;

static void discard_music_feedback(void) {
    if (music_feedback.holding && pending_playback_bytes > music_feedback.start)
        pending_playback_bytes = music_feedback.start;
    music_feedback = (struct held_music_feedback){0};
}

static int music_notice_matches(const char *spoken, const char *expected, const char *artist);

static int hold_music_feedback(xz_home_mcp *home, const char *text, xz_timeline *timeline) {
    lx06_music_reply_status status = xz_home_mcp_music_reply(home, monotonic_ms());
    if (status == LX06_MUSIC_REPLY_LOCAL) {
        if (!home->music_progress_spoken && home->music_progress[0] && *text &&
            music_notice_matches(text, home->music_progress, "")) {
            discard_music_feedback();
            home->music_progress_spoken = 1;
            emit(timeline, "MUSIC_EARLY_ANNOUNCEMENT", "");
            return 0;
        }
        if (home->music_progress_spoken && home->music_progress[0] && *text &&
            music_notice_matches(text, home->music_progress, "") && !music_feedback.muted)
            return 0;
        if (!music_feedback.muted) {
            discard_music_feedback();
            music_feedback.muted = 1;
            emit(timeline, "MUSIC_REPLY_LOCAL", "");
        }
        return 1;
    }
    if (music_feedback.holding) {
        append_spoken_text(music_feedback.text, sizeof(music_feedback.text), text);
        return 1;
    }
    if (music_feedback.muted) return 1;
    /* The hosted music tool can speak its own catalog result. Hold that
     * whole result while the configured local provider owns the turn. */
    int hosted_search = !strcmp(text, "% search_music...");
    if (!hosted_search && !lx06_music_reply_claims_failure(text) &&
        !lx06_music_reply_asks_for_title(text)) return 0;
    switch (status) {
        case LX06_MUSIC_REPLY_PENDING:
            music_feedback.start = pending_playback_bytes;
            music_feedback.holding = 1;
            append_spoken_text(music_feedback.text, sizeof(music_feedback.text), text);
            emit(timeline, "MUSIC_REPLY_HELD", "");
            return 1;
        case LX06_MUSIC_REPLY_STARTED:
            music_feedback.muted = 1;
            emit(timeline, "MUSIC_REPLY_DISCARDED", "playback_confirmed=1");
            return 1;
        default:
            return 0;
    }
}

static void resolve_music_feedback(const xz_home_mcp *home, xz_timeline *timeline,
                                   int tts_active, char *spoken, size_t capacity, uint64_t now) {
    if (!music_feedback.holding) return;
    lx06_music_reply_status status = xz_home_mcp_music_reply(home, now);
    if (status == LX06_MUSIC_REPLY_PENDING) return;
    if (status == LX06_MUSIC_REPLY_FAILED) {
        if (tts_active) append_spoken_text(spoken, capacity, music_feedback.text);
        else if (music_feedback.text[0]) {
            xz_talk_log(g_talk, "xiaozhi", music_feedback.text);
            xz_user_log("回复", music_feedback.text);
        }
        music_feedback = (struct held_music_feedback){0};
        g_skip_completion_sentence = 0;
        emit(timeline, "MUSIC_REPLY_RELEASED", "playback_failed=1");
    } else {
        discard_music_feedback();
        music_feedback.muted = status == LX06_MUSIC_REPLY_STARTED || status == LX06_MUSIC_REPLY_LOCAL;
        g_skip_completion_sentence = music_feedback.muted;
        emit(timeline, "MUSIC_REPLY_DISCARDED", "playback_confirmed=%d", music_feedback.muted);
    }
}

static void note_home_ack_pcm(xz_home_mcp *home, size_t offset, int deferred, uint64_t now) {
    if (!home->ack_sentence_turn || home->ack_sentence_turn != home->home_turn ||
        home->ack_refused_turn == home->home_turn || home->ack_drained) return;
    if (!home->ack_sentence_pcm) {
        home->ack_pcm_offset = offset;
        home->ack_pcm_pending = !deferred;
        home->ack_pcm_deferred = deferred;
        home->ack_sentence_pcm = 1;
    }
    home->ack_pcm_at = now;
}

static void observe_home_ack_start(xz_home_mcp *home, xz_player *player, xz_timeline *timeline) {
    if (!home->ack_pcm_pending || g_discard_reply_tail ||
        xz_player_pcm_written_total(player) <= home->ack_pcm_offset) return;
    home->ack_pcm_pending = 0;
    if (xz_home_mcp_ack_started(home, monotonic_ms()))
        emit(timeline, "HOME_MCP_ACK_STARTED", "");
}

static int queue_pending_playback(const void *pcm, size_t bytes) {
    if (bytes > sizeof(pending_playback) - pending_playback_bytes) return -1;
    memcpy(pending_playback + pending_playback_bytes, pcm, bytes);
    pending_playback_bytes += bytes;
    return 0;
}

static int music_notice_matches(const char *spoken, const char *expected, const char *artist) {
    char sentence[256];
    size_t end = strlen(spoken);
    if (end >= sizeof(sentence)) return 0;
    memcpy(sentence, spoken, end + 1);
    if (strncmp(expected, "正在为你播放《", strlen("正在为你播放《"))) {
        char *followup = strstr(sentence, "要不要");
        if (followup && (xz_text_is_phrase(followup, "要不要等一下再试试看") ||
                         xz_text_is_phrase(followup, "要不要试试其他歌") ||
                         xz_text_is_phrase(followup, "要不要换首歌"))) {
            *followup = '\0';
            end = (size_t)(followup - sentence);
        }
    }
    static const char *const sentence_end[] = {"～", "…", "。", "！", "？", "，"};
    for (;;) {
        if (end && strchr(" \t\r\n.!?,~", sentence[end - 1])) {
            sentence[--end] = '\0';
            continue;
        }
        size_t i = 0;
        for (; i < sizeof(sentence_end) / sizeof(sentence_end[0]); ++i) {
            size_t size = strlen(sentence_end[i]);
            if (end >= size && !strcmp(sentence + end - size, sentence_end[i])) {
                end -= size;
                sentence[end] = '\0';
                break;
            }
        }
        if (i == sizeof(sentence_end) / sizeof(sentence_end[0])) break;
    }
    spoken = sentence;
    static const char *const lead_in[] = {
        "啊……", "唉……", "哎呀，", "好喔，", "好嘞，",
    };
    for (size_t i = 0; i < sizeof(lead_in) / sizeof(lead_in[0]); ++i) {
        size_t bytes = strlen(lead_in[i]);
        if (!strncmp(spoken, lead_in[i], bytes)) {
            spoken += bytes;
            break;
        }
    }
    static const char *const particles[] = {"喔", "哦", "耶", "呀", "啦", "呢", "诶"};
    for (size_t i = 0; i < sizeof(particles) / sizeof(particles[0]); ++i) {
        size_t bytes = strlen(particles[i]);
        if (end > bytes && !strcmp(sentence + end - bytes, particles[i])) {
            sentence[end - bytes] = '\0';
            break;
        }
    }
    if (xz_text_is_phrase(spoken, expected)) return 1;
    static const char play_prefix[] = "正在为你播放《";
    static const char play_suffix[] = "》。";
    if (!strncmp(expected,play_prefix,sizeof(play_prefix)-1)) {
        const char *title=expected+sizeof(play_prefix)-1;
        size_t bytes=strlen(title), suffix=sizeof(play_suffix)-1;
        if (bytes>suffix && !strcmp(title+bytes-suffix,play_suffix)) {
            static const char *const wording[] = {
                "正在播放%s%s《%.*s》", "正在播放%s%s《%.*s》给你听",
                "为你播放%s%s《%.*s》", "正在为你播放%s%s《%.*s》",
            };
            char normalized[420];
            for (size_t i=0; i<sizeof(wording)/sizeof(wording[0]); ++i) {
                for (int with_artist=0; with_artist<=(*artist!='\0'); ++with_artist) {
                    int length=snprintf(normalized,sizeof(normalized),wording[i],
                                        with_artist ? artist : "",with_artist ? "的" : "",
                                        (int)(bytes-suffix),title);
                    if (length>0 && (size_t)length<sizeof(normalized) &&
                        xz_text_is_phrase(spoken,normalized)) return 1;
                }
            }
        }
    }
    if (xz_text_is_phrase(expected,"音源暂时没有响应，请稍后重试。") &&
        (xz_text_is_phrase(spoken,"音源好像暂时没反应") ||
         xz_text_is_phrase(spoken,"音源暂时没有响应") ||
         xz_text_is_phrase(spoken,"音源好像有点问题"))) return 1;
    if (xz_text_is_phrase(expected,"这首歌暂时播不了。") &&
        (xz_text_is_phrase(spoken,"这首歌暂时无法播放") ||
         xz_text_is_phrase(spoken,"这首歌现在播不了") ||
         xz_text_is_phrase(spoken,"音源现在播不了") ||
         xz_text_is_phrase(spoken,"但音源现在播不了") ||
         xz_text_is_phrase(spoken,"暂时放不了") ||
         xz_text_is_phrase(spoken,"找到这首歌了，但音源现在播不了") ||
         xz_text_is_phrase(spoken,"音源暂时播不了"))) return 1;
    static const char *const miss_replies[] = {
        "找不到这首歌", "没有找到这首歌", "没搜到这首歌", "抱歉没找到这首歌",
        "抱歉没有找到这首歌", "我没有找到这首歌", "我没找到这首歌", "这首歌没找到",
    };
    if (xz_text_is_phrase(expected,"没找到这首歌。")) {
        for (size_t i=0; i<sizeof(miss_replies)/sizeof(miss_replies[0]); ++i)
            if (xz_text_is_phrase(spoken,miss_replies[i])) return 1;
    }
    return 0;
}

static int receive_music_notice(xz_ws *ws, xz_session *session, xz_timeline *timeline,
                                xz_opus_codec *codec, int mic_fd, xz_home_mcp *home,
                                unsigned char *message, int16_t *pcm, char spoken[256]) {
    const char *expected = home->music_notice;
    char approved[256] = "";
    int short_failure = 0;
    if (home->music_notice_after_progress && !home->music_notice_uses_tool) {
        char request[256];
        if (xz_protocol_build_detect(request, sizeof(request), session->session_id, "复述播不了") ||
            send_text(ws, timeline, "MUSIC_FAILURE_VOICE_REQUEST", request)) return -1;
        expected = "播不了";
        short_failure = 1;
    }
    int receiving = 0, invalid = 0;
    /* Keep servicing the cloud's tool calls until it has the local result.
     * A late search_music reply cannot supply an authoritative sentence. */
    uint64_t start = monotonic_ms();
    uint64_t deadline = start + 6500;
    unsigned char discard[XZ_MIC_BYTES];
    while (!g_stop_requested && monotonic_ms() < deadline) {
        int type;
        size_t size = 0;
        (void)read(mic_fd, discard, sizeof(discard));
        int result = xz_ws_receive(ws, &type, message, XZ_MESSAGE_CAP, &size, 60);
        if (result < 0 || (result > 0 && type == XZ_WS_CLOSED)) return -1;
        if (!result) continue;
        if (type == XZ_WS_BINARY && receiving && !invalid) {
            int samples = xz_opus_decode(codec, message, size, pcm, XZ_MAX_SERVER_SAMPLES);
            if (samples <= 0 || queue_pending_playback(pcm, (size_t)samples * sizeof(*pcm)))
                invalid = 1;
            continue;
        }
        xz_server_event event;
        if (type != XZ_WS_TEXT || xz_event_parse_text((const char *)message, size, &event)) continue;
        if (event.type == XZ_EVENT_MCP) {
            int had_tool = home->music_notice_uses_tool;
            if (xz_home_mcp_request(home, ws, session->session_id, (const char *)message,
                                    size, monotonic_ms(), XZ_MCP_ONLY_MUSIC_RESULT)) return -1;
            if (!had_tool && home->music_notice_uses_tool) {
                /* A cloud sentence may have started before the final tool
                 * result. The next sentence owns the confirmation audio. */
                receiving = invalid = 0;
                approved[0] = '\0';
                pending_playback_bytes = 0;
                deadline = monotonic_ms() + 6500;
                if (deadline > start + 12500) deadline = start + 12500;
                emit(timeline, "MUSIC_NOTICE_MCP_RESULT", "");
            }
            continue;
        }
        if (event.type != XZ_EVENT_TTS) continue;
        if (!strcmp(event.state, "start") || !strcmp(event.state, "sentence_start")) {
            receiving = 0;
            if ((!short_failure && !home->music_notice_uses_tool) ||
                pending_playback_bytes || !event.text_bytes) continue;
            if (event.text_bytes < sizeof(approved) && music_notice_matches(event.text,expected,home->music_notice_artist)) {
                strcpy(approved,event.text);
                receiving = 1;
            } else {
                char rejected[768];
                if (xz_protocol_quote(rejected,sizeof(rejected),event.text)) rejected[0] = '\0';
                emit(timeline,"MUSIC_NOTICE_TEXT_REJECTED","text=%s",rejected);
            }
        } else if (!strcmp(event.state, "stop")) {
            if (!invalid && pending_playback_bytes) {
                strcpy(spoken, approved);
                emit(timeline, "MUSIC_NOTICE_VERIFIED", "bytes=%zu", pending_playback_bytes);
                return 1;
            }
            pending_playback_bytes = 0;
            receiving = invalid = 0;
        }
    }
    pending_playback_bytes = 0;
    emit(timeline, "MUSIC_NOTICE_UNAVAILABLE", "tool_result=%d", home->music_notice_uses_tool);
    return 0;
}

static int start_player(xz_player *player, int *ready, const char *program,
                        const char *device, int sample_rate, db_echo *echo) {
    if (!*ready) {
        if (xz_player_init(player) != 0) return -1;
        *ready = 1;
    } else if (player->done || !player->thread_started) {
        xz_player_destroy(player);
        if (xz_player_init(player) != 0) {
            *ready = 0;
            return -1;
        }
    }
    if (player->thread_started) return 0;
    player->observe_pcm = echo ? observe_playback : NULL;
    player->observe_context = echo;
    return xz_player_start(player, program, device, sample_rate);
}

static void abort_player(xz_player *player, int *ready) {
    discard_music_feedback();
    pending_playback_bytes = 0;
    if (!*ready) return;
    (void)xz_player_abort(player);
    xz_player_destroy(player);
    *ready = 0;
}

static void finish_player(xz_player *player, int *ready, xz_timeline *timeline,
                          unsigned timeout_ms) {
    if (!*ready) return;
    if (player->thread_started && !player->done) (void)xz_player_finish(player);
    uint64_t deadline = monotonic_ms() + timeout_ms;
    int exit_code = -1;
    while (player->thread_started && xz_player_poll(player, &exit_code) == 0 &&
           monotonic_ms() < deadline) sleep_ms(10);
    if (player->thread_started && xz_player_poll(player, &exit_code) == 0) {
        emit(timeline, "PLAYBACK_DRAIN_TIMEOUT", "timeout_ms=%u", timeout_ms);
        abort_player(player, ready);
        return;
    }
    if (player->thread_started) {
        emit(timeline, "PLAYBACK_EXIT", "exit=%d", exit_code);
        xz_player_destroy(player);
    } else {
        xz_player_destroy(player);
    }
    *ready = 0;
}

static int send_listen_start(xz_ws *ws, xz_timeline *timeline,
                             const char *session_id) {
    char json[256];
    if (xz_protocol_build_listen(json, sizeof(json), session_id, "start",
                                 g_listen_mode) != 0)
        return -1;
    g_turn_transcript_deadline = 0;
    if (g_listen_pause_ms) {
        g_waiting = 0;
        g_manual_speech_frames = g_manual_quiet_ms = 0;
        ++g_manual_turn;
        if (g_manual_audio) {
            g_manual_audio->first = g_manual_audio->next = 0;
            g_manual_audio->cue_at = UINT64_MAX;
            g_manual_audio->lead_next = g_manual_audio->lead_used = 0;
        }
    }
    return send_text(ws, timeline, "LISTEN_START", json);
}

static int send_task_query(xz_ws *ws, xz_timeline *timeline, const char *session_id,
                           xz_task_poll *poll, xz_task *task, const char *fallback, uint64_t now) {
    char query[XZ_TASK_QUERY_MAX + XZ_TASK_ID_MAX + 1], json[768];
    task->query_at = now + XZ_TASK_POLL_MS;
    const char *pattern = *task->query ? task->query : fallback;
    if (xz_task_query_text(query, sizeof(query), pattern, task->id) != 0 ||
        xz_protocol_build_detect(json, sizeof(json), session_id, query) != 0) {
        emit(timeline, "MCP_TASK_QUERY_INVALID", "");
        return 0;
    }
    if (send_text(ws, timeline, "MCP_TASK_QUERY", json) != 0) return -1;
    poll->awaiting_until = now + XZ_TASK_REPLY_MS;
    g_waiting = 1;
    ++g_reply_serial;
    return 0;
}

static int cancel_task_query(xz_ws *ws, xz_timeline *timeline, const char *session_id,
                             xz_task_poll *poll, const char *event) {
    char json[256];
    if (xz_protocol_build_abort(json, sizeof(json), session_id, "wake_word_detected") != 0 ||
        send_text(ws, timeline, event, json) != 0)
        return -1;
    poll->awaiting_until = 0;
    g_waiting = 0;
    g_discard_reply_tail = 1;
    return send_listen_start(ws, timeline, session_id);
}

static int send_held_audio(xz_ws *ws, uint64_t end) {
    xz_manual_audio *audio = g_manual_audio;
    if (!audio) return 0;
    while (audio->first < end) {
        xz_held_packet *packet = &audio->packets[audio->first % XZ_MANUAL_HOLD_FRAMES];
        if (send_microphone_packet(ws, packet->data, packet->size) != 0) return -1;
        ++audio->first;
    }
    return 0;
}

static int stage_manual_audio(xz_ws *ws, const unsigned char *packet, size_t size) {
    xz_manual_audio *audio = g_manual_audio;
    if (!audio) return send_microphone_packet(ws, packet, size);
    if (audio->next - audio->first == XZ_MANUAL_HOLD_FRAMES &&
        send_held_audio(ws, audio->first + 1) != 0)
        return -1;
    xz_held_packet *saved = &audio->packets[audio->next++ % XZ_MANUAL_HOLD_FRAMES];
    memcpy(saved->data, packet, size);
    saved->size = size;
    /* Keep a short pre-roll while streaming ordinary clauses. Hold an entire
       segment only while its standalone cue is being recognized. */
    uint64_t keep = audio->next > XZ_MANUAL_LEAD_FRAMES ? audio->next - XZ_MANUAL_LEAD_FRAMES : 0;
    if (audio->cue_at >= audio->first && audio->cue_at < keep) keep = audio->cue_at;
    return send_held_audio(ws, keep);
}

static int replay_barge_audio(xz_human_barge *barge, xz_ws *ws,
                              xz_opus_codec *codec) {
    while (barge->used) {
        unsigned index = (barge->next + XZ_BARGE_HISTORY - barge->used) % XZ_BARGE_HISTORY;
        const int16_t *pcm = barge->pcm[index];
        unsigned char packet[XZ_OPUS_PACKET_CAP];
        int bytes = xz_opus_encode(codec, pcm, XZ_MIC_SAMPLES, packet, sizeof(packet));
        if (bytes <= 0 || stage_manual_audio(ws, packet, (size_t)bytes)) return -1;
        if (g_listen_pause_ms && frame_speech_like(pcm, frame_rms(pcm))) {
            if (g_manual_speech_frames < 2) ++g_manual_speech_frames;
            g_manual_quiet_ms = 0;
        }
        --barge->used;
    }
    return 0;
}

static int manual_cue_is_held(void) {
    return g_manual_audio && g_manual_audio->cue_at >= g_manual_audio->first &&
           g_manual_audio->cue_at < g_manual_audio->next;
}

static int send_manual_stop(xz_ws *ws, xz_timeline *timeline, xz_session *session,
                            int cue) {
    if (g_manual_audio) {
        /* A confirmed standalone marker has never left the local holdback.
           Flush the complete preceding request and discard marker audio. */
        if (send_held_audio(ws, cue ? g_manual_audio->cue_at : g_manual_audio->next) != 0)
            return -1;
        g_manual_audio->first = g_manual_audio->next;
        g_manual_audio->cue_at = UINT64_MAX;
    }
    char json[256];
    if (xz_protocol_build_listen(json, sizeof(json), session->session_id, "stop", NULL) != 0 ||
        send_text(ws, timeline, "LISTEN_STOP", json) != 0 ||
        xz_session_listen_stop(session) != 0)
        return -1;
    g_waiting = 1;
    g_turn_transcript_deadline = monotonic_ms() + XZ_TURN_TRANSCRIPT_TIMEOUT_MS;
    g_reply_serial++;
    (void)lx06_dialog_light(LX06_LIGHT_THINKING);
    emit(timeline, "MANUAL_TURN_ENDED", "reason=%s quiet_ms=%u configured_ms=%u",
         cue ? "end_word" : "silence", g_manual_quiet_ms, g_listen_pause_ms);
    return 0;
}

static int finish_manual_turn(xz_ws *ws, xz_timeline *timeline,
                              xz_session *session, int speech_like) {
    if (speech_like) {
        if (g_manual_speech_frames < 2) g_manual_speech_frames++;
        g_manual_quiet_ms = 0;
        return 0;
    }
    if (g_manual_speech_frames < 2) {
        g_manual_speech_frames = 0;
        return 0;
    }
    g_manual_quiet_ms += XZ_FRAME_MS;
    if (g_manual_quiet_ms >= g_listen_pause_ms)
        return send_manual_stop(ws, timeline, session, 0);
    return 0;
}

/* The server clears the previous VAD/ASR buffers only when the device sends
 * listen/start.  Re-arm only after local output has completely drained so the
 * next turn cannot inherit either stale ASR state or output-tail audio.  When
 * the user's last utterance matched the configured goodbye phrase the re-arm
 * is replaced by a protocol goodbye: the session is ending, not continuing. */
typedef struct {
    const char *phrase;
    int pending;
    uint64_t seen_ms;
    uint64_t sent_ms;
} xz_goodbye_state;

static int send_goodbye(xz_ws *ws, xz_session *session, xz_timeline *timeline,
                        xz_goodbye_state *goodbye) {
    char json[256];
    if (xz_protocol_build_goodbye(json, sizeof(json), session->session_id) != 0)
        return -1;
    if (send_text(ws, timeline, "GOODBYE_SENT", json) != 0) return -1;
    (void)lx06_dialog_light(LX06_LIGHT_END);
    goodbye->pending = 0;
    goodbye->sent_ms = monotonic_ms();
    return 0;
}

static int resume_after_reply(xz_ws *ws, xz_session *session, xz_timeline *timeline,
                              int *tts_active, uint64_t *echo_until_ms,
                              const char *listen_mode, xz_goodbye_state *goodbye) {
    /* An old player can finish after the next cloud TTS has already started.
     * Its drain must not clear the new utterance or send a stale listen/start. */
    if (*tts_active || pending_playback_bytes) return 0;
    g_waiting=0;
    *echo_until_ms = monotonic_ms() + 1200;
    if (goodbye->pending) {
        if (send_goodbye(ws, session, timeline, goodbye) != 0)
            return -1;
        return 0;
    }
    if (goodbye->sent_ms) {
        /* The protocol goodbye is already on the wire: the session is
         * ending.  A farewell TTS from the server may still arrive; let it
         * drain but do not re-arm LISTEN_START on a closing server. */
        return 0;
    }
    /* Realtime stays armed during TTS. Sending listen/start here clears the
     * utterance whose VAD just stopped server playback, before STT can arrive. */
    (void)lx06_dialog_light(LX06_LIGHT_LISTENING);
    if (!strcmp(listen_mode, "realtime")) {
        emit(timeline, "LISTEN_CONTINUE", "mode=realtime");
        return 0;
    }
    if (send_listen_start(ws, timeline, session->session_id) != 0) {
        emit(timeline, "LISTEN_RESTART_SEND_ERROR", "");
        return -1;
    }
    emit(timeline, "LISTEN_RESUME", "mode=%s", listen_mode);
    return 0;
}

static int weather_sentence_extra(const char *text, int day) {
    static const char *const dates[] = {"今天", "明天", "后天"};
    static const char *const advice[] = {
        "记得", "记著", "记着", "带伞", "多穿", "出门", "保暖", "别着凉", "注意"
    };
    for (int d = 0; d < 3; ++d)
        if (d != day && strstr(text, dates[d])) return 1;
    for (size_t i = 0; i < sizeof(advice) / sizeof(*advice); ++i)
        if (strstr(text, advice[i])) return 1;
    return 0;
}

static int handle_server_text(xz_ws *ws, xz_session *session, xz_timeline *timeline,
                              const unsigned char *data, size_t length,
                              int *tts_active, char *spoken_text, size_t spoken_cap,
                              uint64_t *echo_until_ms, int *pending_barge,
                              int barge_enabled, xz_barge_gate *barge_gate,
                              xz_player *player, int *player_ready, int *player_active,
                              int *playback_draining, uint64_t *playback_tail_until_ms,
                              const char *listen_mode, xz_goodbye_state *goodbye,
                              uint64_t *last_activity, xz_home_mcp *home) {
    xz_server_event event;
    if (xz_event_parse_text((const char *)data, length, &event) != 0) {
        emit(timeline, "SERVER_JSON_ERROR", "bytes=%zu", length);
        return 0;
    }

    switch (event.type) {
        case XZ_EVENT_TTS:
            if (home->info_latched) {
                emit(timeline, "LOCAL_INFO_TTS", "state=%s size=%zu", event.state, event.text_bytes);
                if (home->info_finished) break;
                if (home->news_aborting) {
                    if (!strcmp(event.state,"stop")) {
                        home->news_aborting=0;
                        char request[384];
                        const char *cue = home->news_logged ? "从刚才数字起用全汉字接着读" : "请用全汉字读刚才的数据";
                        if (xz_protocol_build_detect(request,sizeof request,session->session_id,cue) ||
                            xz_ws_send_text(ws,request)) return -1;
                        home->info_deadline=monotonic_ms()+12000;
                    }
                    break;
                }
                if (!home->info_local_voice && home->info_delivered &&
                    !strcmp(event.state,"sentence_start") &&
                    xz_news_bad_number(home->info_message,event.text)) {
                    char cancel[256];
                    if (xz_protocol_build_abort(cancel,sizeof cancel,session->session_id,"wake_word_detected") ||
                        xz_ws_send_text(ws,cancel)) return -1;
                    home->info_entry=home->info_selected;
                    home->info_audio=0; g_discard_reply_tail=1;
                    if (*tts_active && session->state==XZ_SPEAKING) (void)xz_session_abort(session);
                    *tts_active=0;
                    if (*player_active) { (void)xz_player_finish(player); *playback_draining=1; }
                    if (home->news_retries++ >= 1) {
                        home->info_deadline=0;
                        xz_user_log("错误","小智再次拆分小数，已停止本轮错误播报");
                    } else {
                        home->news_aborting=1;
                        home->info_deadline=monotonic_ms()+4000;
                        xz_user_log("提示","小智返回的小数被拆分，正在请小智使用中文数字朗读");
                    }
                    break;
                }
                int anchored = 0;
                if (!home->info_local_voice && !home->info_audio && !home->news_logged &&
                    !strcmp(event.state, "sentence_start") && event.text[0] && event.text[0]!='%') {
                    anchored = xz_news_matches(home,event.text);
                    if (anchored) home->info_wait_host=0;
                    else if (home->info_delivered && home->info_selected->accepted &&
                             (strstr(home->info_message,"\n1. ") || xz_news_has_decimal(home->info_message))) {
                        /* A tool ACK alone does not prove that the server chose its
                         * facts. Ignore a short preamble; reject a different story. */
                        if (++home->news_intro<=2 && event.text_bytes<=72) break;
                        if (home->info_prompted) break;
                        home->info_delivered=0;
                        home->info_wait_host=1;
                        home->info_deadline=monotonic_ms()+5000;
                    } else if (home->info_wait_host==1 && !home->news_intro &&
                             event.text_bytes<=54 && monotonic_ms()<home->info_deadline) {
                        home->news_intro=1;
                        break;
                    }
                }
                if (home->info_wait_host && !home->info_delivered) {
                    if (!strcmp(event.state, "stop")) home->info_wait_host = 0;
                    else if (home->info_wait_host == 1 && !strcmp(event.state, "sentence_start") &&
                             event.text[0] && event.text[0] != '%') {
                        /* Closing a real TTS stream avoids waiting for the
                         * full muted answer. Abort before synthesis starts
                         * would leave a producer running across the boundary. */
                        char abort_json[256];
                        if (xz_protocol_build_abort(abort_json, sizeof(abort_json),
                                                    session->session_id, "wake_word_detected") ||
                            xz_ws_send_text(ws, abort_json)) return -1;
                        home->info_wait_host = 2;
                    }
                    break;
                }
                if (home->info_audio && home->info_expected[0] &&
                    !strcmp(event.state, "sentence_start")) {
                    home->info_skip_sentence = xz_text_matches_phrase(spoken_text,home->info_expected);
                    if (home->info_skip_sentence) break;
                }
                if (home->info_weather_day >= 0 && !strcmp(event.state, "sentence_start")) {
                    home->info_skip_sentence = weather_sentence_extra(event.text, home->info_weather_day);
                    if (home->info_skip_sentence) break;
                }
                if (!home->info_audio && home->info_skip_sentence && !strcmp(event.state, "stop")) {
                    home->info_deadline = monotonic_ms();
                    break;
                }
                if (!home->info_audio) {
                    if (strcmp(event.state, "sentence_start") || !event.text[0] || event.text[0] == '%')
                        break;
                    int has_result = (home->info_delivered || anchored) && home->info_selected->accepted;
                    int reads_result = home->info_prompted &&
                        xz_text_matches_phrase(event.text, home->info_expected);
                    if (!reads_result && home->info_prompted && home->info_clock_only) {
                        unsigned h, m;
                        if (sscanf(home->info_message, "现在是%2u点%2u分", &h, &m) == 2) {
                            char clock[32];
                            snprintf(clock, sizeof(clock), "%u:%02u", h, m);
                            reads_result = strstr(event.text, clock) != NULL;
                            snprintf(clock, sizeof(clock), "%u点%02u分", h, m);
                            reads_result |= strstr(event.text, clock) != NULL;
                            snprintf(clock, sizeof(clock), "%u点%u分", h, m);
                            reads_result |= strstr(event.text, clock) != NULL;
                        }
                    }
                    if (!has_result && !reads_result) break;
                    home->info_audio = 1;
                    home->info_entry = NULL;
                    g_discard_reply_tail = 0;
                    if (!*tts_active && xz_session_tts_start(session)) return -1;
                    *tts_active = 1;
                    *playback_tail_until_ms = 0;
                    g_waiting = 0;
                    spoken_text[0] = 0;
                    g_skip_completion_sentence = 0;
                    xz_barge_gate_reset(barge_gate);
                    if (!home->info_local_voice && !home->news_logged) {
                        home->news_logged=1;
                        xz_user_log("信息",!home->info_delivered ? "小智原声命中本轮新闻正文" : "新闻结果已交付，播放小智原声");
                        log_news_source(home->info_message);
                    }
                    emit(timeline, "LOCAL_INFO_REPLY", "source=%s", home->info_selected->tool);
                }
                if (!strcmp(event.state, "stop")) home->info_finished = 1;
            }
            if (strcmp(event.state, "start") == 0) {
                g_turn_transcript_deadline = 0;
                g_discard_reply_tail=0;
                g_skip_completion_sentence = 0;
                music_feedback.muted = 0;
                if (xz_session_tts_start(session) != 0) {
                    emit(timeline, "STATE_ERROR", "event=TTS_START");
                    return -1;
                }
                *tts_active = 1;
                /* A new reply must not inherit the previous reply's tail. */
                *playback_tail_until_ms = 0;
                if(!g_waiting)g_reply_serial++;
                g_waiting=0;g_interrupt_consumed=0;
                if(!*player_active && !*playback_draining)
                    (void)lx06_dialog_light(LX06_LIGHT_THINKING);
                *last_activity = monotonic_ms();
                *pending_barge = 0;
                spoken_text[0] = '\0';
                if (!home->ack_sentence_sealed && !home->ack_sentence_pcm &&
                    !home->ack_at && !home->ack_boundary_at) {
                    home->ack_sentence_turn = home->ack_pcm_at = 0;
                    home->ack_sentence_pcm = home->ack_pcm_pending = home->ack_pcm_deferred = 0;
                }
                xz_barge_gate_reset(barge_gate);
                g_skip_completion_sentence = hold_music_feedback(home, event.text, timeline);
                if (event.text[0] && !g_skip_completion_sentence)
                    append_spoken_text(spoken_text, spoken_cap, event.text);
                emit(timeline, "TTS_START", "text_bytes=%zu", event.text_bytes);
            } else if (strcmp(event.state, "sentence_start") == 0) {
                if (hold_music_feedback(home, event.text, timeline)) {
                    g_skip_completion_sentence = 1;
                    break;
                }
                g_skip_completion_sentence = *tts_active &&
                    xz_home_mcp_redundant_completion(home, event.text);
                if (g_skip_completion_sentence) {
                    emit(timeline, "HOME_MCP_COMPLETION_SILENCED", "text_bytes=%zu", event.text_bytes);
                    break;
                }
                /* The cloud emits this tool marker after its final PCM for
                 * the confirmation, but holds TTS stop until our result. */
                if (*tts_active && home->require_ack &&
                    !strcmp(event.text, "% self.smart_home.control...")) {
                    if (!g_discard_reply_tail && !goodbye->pending && !goodbye->sent_ms &&
                        !xz_home_mcp_query_turn(home) &&
                        !home->ack_sentence_sealed && home->ack_sentence_pcm && *player_active &&
                        !*playback_draining && !pending_playback_bytes && home->home_turn &&
                        home->ack_sentence_turn == home->home_turn && !xz_player_finish(player)) {
                        home->ack_sentence_sealed = 1;
                        emit(timeline, "HOME_MCP_ACK_DRAINING", "");
                    }
                } else {
                    append_spoken_text(spoken_text, spoken_cap, event.text);
                    if (!home->ack_sentence_sealed && !home->ack_sentence_pcm && !home->ack_drained &&
                        (!home->home_turn || home->action_turn != home->home_turn || xz_home_mcp_watching_ack(home))) {
                        home->ack_sentence_turn = 0;
                        home->ack_sentence_pcm = home->ack_pcm_pending = home->ack_pcm_deferred = 0;
                        home->ack_pcm_at = 0;
                        if (*tts_active && home->require_ack && home->home_turn && event.text[0] &&
                            event.text_bytes < sizeof(home->ack_sentence)) {
                            strcpy(home->ack_sentence, event.text);
                            home->ack_sentence_turn = home->home_turn;
                        }
                    }
                }
                emit(timeline, "TTS_SENTENCE_START", "text_bytes=%zu", event.text_bytes);
            } else if (strcmp(event.state, "stop") == 0) {
                if(g_discard_reply_tail) {
                    emit(timeline,"CANCELED_TTS_STOP_IGNORED","listening_unchanged");break;
                }
                if (*tts_active && xz_session_tts_stop(session) != 0) {
                    emit(timeline, "STATE_ERROR", "event=TTS_STOP");
                    return -1;
                }
                *pending_barge = 0;
                xz_barge_gate_reset(barge_gate);
                if (spoken_text[0]) {
                    xz_talk_log(g_talk, "xiaozhi", spoken_text);
                    xz_user_log("回复", spoken_text);
                }
                emit(timeline, "TTS_STOP", "text_bytes=%zu", event.text_bytes);
                /* TTS has ended at the protocol layer.  Keep the microphone
                 * muted with playback_draining, but mark this false now so a
                 * server close drains the final queued reply rather than
                 * aborting its player in the session cleanup path. */
                *tts_active = 0;
                if (*player_active) {
                    /* Keep draining and muting microphone FIFO data until the
                     * local player has truly released the output device.  A
                     * synchronous wait here used to let output-tail PCM pile
                     * up, then upload it as the next user utterance. */
                    if (xz_player_finish(player) != 0) {
                        emit(timeline, "PLAYBACK_FINISH_ERROR", "");
                        abort_player(player, player_ready);
                        *player_active = 0;
                    } else {
                        *playback_draining = 1;
                        *playback_tail_until_ms = 0;
                        break;
                    }
                }
                if (resume_after_reply(ws, session, timeline, tts_active,
                                       echo_until_ms, listen_mode, goodbye) != 0)
                    return -1;
            }
            break;
        case XZ_EVENT_STT: {
            discard_music_feedback();
            if(g_keyword_mode && (xz_text_matches_list(event.text,g_interrupt_list) ||
                                  xz_text_matches_list(event.text,goodbye->phrase))) {
                emit(timeline,"PRIMARY_CONTROL_IGNORED","speaker_asr_owns_controls");
                break;
            }
            uint64_t now = monotonic_ms();
            int speaking = *tts_active || *playback_draining ||
                           (player_active && *player_active);
            if (g_human_mode && speaking) break;
            /* 自己刚说的话里含开启/结束/打断词：回声命中不算用户。
             * 对照 outbound 文本，不看音量。豆包端到端复用 xz_self_echo。 */
            if (event.text[0] && spoken_text[0] &&
                (speaking || now <= *echo_until_ms + 3000) &&
                xz_self_echo(event.text, spoken_text, g_open_list,
                             goodbye->phrase, g_interrupt_list)) {
                emit(timeline, "SELF_ECHO_SUPPRESSED", "text_bytes=%zu", event.text_bytes);
                *pending_barge = 0;
                break;
            }
            /* Realtime cloud VAD may stop TTS before final ASR arrives. A
             * configured control phrase still cancels the pending reply and
             * keeps this conversation open, including while already listening. */
            if (!g_keyword_mode && !g_human_mode && xz_text_matches_list(event.text, g_interrupt_list) &&
                !xz_text_matches_list(event.text, goodbye->phrase)) {
                if(g_interrupt_consumed) {
                    emit(timeline,"REPEATED_INTERRUPT_IGNORED","listening_unchanged");break;
                }
                g_interrupt_consumed=1;
                g_discard_reply_tail=1;
                xz_local_info_cancel(home);
                xz_home_mcp_cancel_ack(home);
                char abort_json[256];
                emit(timeline, "INTERRUPT_WORD", "text_bytes=%zu", event.text_bytes);
                xz_user_log("警告", "检测到打断词，已停止当前播报");
                if (xz_protocol_build_abort(abort_json, sizeof(abort_json),
                                            session->session_id,
                                            "wake_word_detected") != 0 ||
                    xz_ws_send_text(ws, abort_json) != 0) {
                    emit(timeline, "INTERRUPT_ABORT_SEND_ERROR", "");
                    return -1;
                }
                abort_player(player, player_ready);
                *player_active = 0;
                if (session->state == XZ_SPEAKING && xz_session_abort(session) != 0) return -1;
                *tts_active = 0;
                *playback_draining = 0;
                *pending_barge = 0;
                xz_barge_gate_reset(barge_gate);
                emit(timeline, "ABORT_SENT", "reason=interrupt_word");
                g_waiting=0;
                (void)lx06_dialog_light(LX06_LIGHT_INTERRUPTED);
                if (send_listen_start(ws, timeline, session->session_id) != 0)
                    return -1;
                break;
            }
            if (event.text[0] && now <= *echo_until_ms &&
                xz_text_is_echo(event.text, spoken_text)) {
                emit(timeline, "STT_ECHO_SUPPRESSED", "text_bytes=%zu", event.text_bytes);
                *pending_barge = 0;
                break;
            }
            if (home->info_entry) {
                if (!goodbye->phrase || !xz_text_matches_list(event.text, goodbye->phrase)) break;
                xz_local_info_cancel(home);
            }
            if (event.text[0]) home->info_latched = 0;
            emit(timeline, "STT_RECOGNIZED", "text_bytes=%zu", event.text_bytes);
            if (event.text[0]) g_turn_transcript_deadline = 0;
            if(event.text[0]) g_interrupt_consumed=0;
            if(event.text[0] && !speaking) (void)lx06_dialog_light(LX06_LIGHT_THINKING);
            if (event.text[0]) *last_activity = now;
            if (event.text[0]) {
                home->home_handoff = 0;
                xz_talk_log(g_talk, "user", event.text);
                xz_user_log("我说", event.text);
            }
            if (!speaking && !goodbye->pending && !goodbye->sent_ms &&
                (!g_listen_pause_ms || session->state == XZ_WAIT_RESPONSE)) {
                const char *info = xz_local_info_voice(home, ws, event.text, now);
                if (info) {
                    /* The server continues generating a built-in reply even
                     * after an early abort. Keep it muted until its end event,
                     * or use the original RPC if it has joined our worker. */
                    /* News can also receive a hosted answer without a tool call.
                     * Wait for stop before requesting the cached local result. */
                    home->info_wait_host = 1;
                    char label[96];
                    snprintf(label, sizeof(label), "本机优先调用 %s", info);
                    xz_user_log("工具", label);
                    g_waiting = 1;
                    ++g_reply_serial;
                    g_discard_reply_tail = 1;
                    return 0;
                }
                xz_local_music_voice(home, ws, event.text, now);
                int result = xz_home_mcp_voice(home, ws, event.text, now);
                if (result) {
                    const char *event_name = result == 2 ? "HOME_MCP_VOICE_REUSED" :
                        result == 1 ? "HOME_MCP_VOICE_SUBMITTED" : "HOME_MCP_PROVIDER_UNAVAILABLE";
                    emit(timeline, event_name, "");
                }
            }
            if ((g_keyword_mode || g_human_mode) && !g_listen_pause_ms && event.text[0]) {g_waiting=1;g_reply_serial++;}
            if (!g_keyword_mode && !goodbye->pending && goodbye->phrase && xz_text_matches_list(event.text, goodbye->phrase)) {
                xz_home_mcp_cancel_ack(home);
                goodbye->pending = 1;
                goodbye->seen_ms = now;
                emit(timeline, "GOODBYE_WORD_DETECTED", "text_bytes=%zu", event.text_bytes);
                xz_user_log("信息", "收到结束词，退出对话");
                if(*env_or("XZ_BARGE_ANY","")) {
                    abort_player(player,player_ready);
                    *player_active=*tts_active=*playback_draining=0;
                    pending_playback_bytes=0;g_waiting=0;
                    return send_goodbye(ws,session,timeline,goodbye)?-1:1;
                }
            }
            if (*tts_active && *pending_barge && barge_enabled) {
                xz_home_mcp_cancel_ack(home);
                char abort_json[256];
                if (xz_protocol_build_abort(abort_json, sizeof(abort_json),
                                            session->session_id,
                                            "wake_word_detected") != 0 ||
                    xz_ws_send_text(ws, abort_json) != 0) {
                    emit(timeline, "BARGE_ABORT_SEND_ERROR", "");
                    return -1;
                }
                abort_player(player, player_ready);
                *player_active = 0;
                if (xz_session_abort(session) != 0) return -1;
                *tts_active = 0;
                *pending_barge = 0;
                xz_barge_gate_reset(barge_gate);
                emit(timeline, "BARGE_DECISION", "accepted=1 text_bytes=%zu", event.text_bytes);
                emit(timeline, "ABORT_SENT", "reason=external_speech");
                g_discard_reply_tail=1;
                (void)lx06_dialog_light(LX06_LIGHT_INTERRUPTED);
                if (send_listen_start(ws, timeline, session->session_id) != 0) return -1;
            }
            break;
        }
        case XZ_EVENT_LLM:
            emit(timeline, "LLM_EVENT", "text_bytes=%zu emotion=%s",
                 event.text_bytes, event.emotion[0] ? event.emotion : "none");
            break;
        case XZ_EVENT_MCP: {
            if (!xz_local_mcp_enabled(home)) {
                emit(timeline, "MCP_UNSUPPORTED", "");
                break;
            }
            emit(timeline, "LOCAL_MCP_MESSAGE", "turn=%llu", (unsigned long long)home->home_turn);
            unsigned starts = home->worker_starts;
            unsigned modern = home->modern_requests;
            home->last_tool[0] = '\0';
            int result = xz_home_mcp_request(home, ws, session->session_id, (const char *)data,
                                             length, monotonic_ms(), goodbye->pending || goodbye->sent_ms);
            if (modern != home->modern_requests) emit(timeline, "LOCAL_MCP_PROTOCOL", "version=2026-07-28");
            if (*home->last_tool) {
                emit(timeline, "LOCAL_MCP_TOOL", "name=%s", home->last_tool);
                if (!strcmp(home->last_tool, "self.music.playback")) xz_user_log("工具", "调用在线音乐播放");
                else if (!strcmp(home->last_tool, "self.story.playback")) xz_user_log("工具", "调用儿童故事播放");
                else if (!strcmp(home->last_tool, "self.smart_home.control")) xz_user_log("工具", "调用米家智能家居控制");
                else {
                    char tbuf[128];
                    snprintf(tbuf, sizeof(tbuf), "调用工具 %s", home->last_tool);
                    xz_user_log("工具", tbuf);
                }
            }
            if (starts != home->worker_starts)
                emit(timeline, "HOME_MCP_WORKER_STARTED", "turn=%llu", (unsigned long long)home->action_turn);
            return result;
        }
        case XZ_EVENT_ABORT:
            if (home->info_latched) break;
            if (g_human_mode && (g_discard_reply_tail ||
                !strcmp(event.reason, "speech_detected"))) break;
            g_interrupt_consumed=1;
            g_discard_reply_tail=1;
            xz_home_mcp_cancel_ack(home);
            if (*tts_active || *player_active || *playback_draining || pending_playback_bytes) {
                abort_player(player, player_ready);
                *player_active = 0;
                (void)xz_session_abort(session);
                *tts_active = 0;
                *playback_draining = 0;
            }
            *pending_barge = 0;
            xz_barge_gate_reset(barge_gate);
            emit(timeline, "SERVER_ABORT", "reason=%s", event.reason[0] ? event.reason : "none");
            (void)lx06_dialog_light(LX06_LIGHT_INTERRUPTED);
            if (send_listen_start(ws, timeline, session->session_id) != 0) return -1;
            break;
        case XZ_EVENT_ERROR:
            emit(timeline, "SERVER_ERROR", "code=%s", event.reason[0] ? event.reason : "unknown");
            break;
        case XZ_EVENT_GOODBYE:
            emit(timeline, "GOODBYE", "");
            return 1;
        default:
            emit(timeline, "SERVER_EVENT_UNKNOWN", "");
            break;
    }
    return 0;
}

int main(int argc,char **argv) {
    signal(SIGPIPE,SIG_IGN);
    signal(SIGINT, on_signal);
    signal(SIGTERM, on_signal);

    FILE *timeline_stream = open_timeline();
    if (!timeline_stream) {
        fputs("cannot open XZ_TIMELINE_FILE\n", stderr);
        return 2;
    }
    if (timeline_stream != stderr && timeline_stream != stdout) {
        g_xfsz_fd = fileno(timeline_stream);
        /* POSIX-only ARM builds resolve signal() to __sysv_signal, whose
         * handler resets after one delivery. Keep the fallback persistent. */
        struct sigaction action;
        memset(&action, 0, sizeof(action));
        action.sa_handler = on_xfsz;
        action.sa_flags = SA_RESTART;
        sigemptyset(&action.sa_mask);
        if (sigaction(SIGXFSZ, &action, NULL) != 0) return 2;
    }
    xz_timeline timeline;
    xz_timeline_init(&timeline, timeline_stream);
    char timeline_archive[1024];
    const char *timeline_path = getenv("XZ_TIMELINE_FILE");
    if (timeline_stream != stdout && timeline_stream != stderr && timeline_path &&
        snprintf(timeline_archive, sizeof(timeline_archive), "%s.previous", timeline_path) < (int)sizeof(timeline_archive))
        timeline.archive_path = timeline_archive;

    /* 对话日志（用户说了什么 / 小智答了什么）：48KB 硬上限自动转，
     * 不会写满系统空间；XZ_TALK_LOG=0 可禁用。正常退出时 libc 刷新
     * stdio（armhf 链接 shim 无 atexit 符号，故不注册 atexit）。 */
    g_talk = xz_talk_open(env_or("XZ_TALK_LOG", "/data/lx06/logs/xiaozhi.talk.log"));
    FILE *talk_stream = xz_talk_stream(g_talk);
    if (talk_stream) g_talk_fd = fileno(talk_stream);

    const char *url = env_or("XZ_WS_URL", "wss://YOUR_XIAOZHI_HOST/xiaozhi/v1/");
    const char *client_id = getenv("XZ_CLIENT_ID");
    char generated_client_id[37];
    if (!client_id || !*client_id) {
        const char *client_id_file = env_or("XZ_CLIENT_ID_FILE", "/data/lx06/xiaozhi/client_id");
        if (xz_client_id_load_or_create(client_id_file, generated_client_id,
                                        sizeof(generated_client_id)) != 0) {
            emit(&timeline, "CONFIG_ERROR", "client_id_unavailable");
            if (timeline_stream != stdout && timeline_stream != stderr) fclose(timeline_stream);
            return 2;
        }
        client_id = generated_client_id;
    }
    const char *token = getenv("XZ_ACCESS_TOKEN");
    const char *wake_text = getenv("XZ_WAKE_TEXT");
    if(!wake_text)wake_text="小爱同学召唤小智";
    const char *goodbye_text = env_or("XZ_GOODBYE_TEXT", "小智再见");
    const char *interrupt_text = env_or("XZ_INTERRUPT_TEXT", "");
    g_interrupt_list = interrupt_text;
    g_open_list = env_or("XZ_OPEN_TEXT", "");
    g_phrase_uplink = interrupt_text[0] != 0;
    g_listen_mode = g_phrase_uplink ? "realtime" : "auto";
    const char *mic_path = env_or("XZ_MIC_FIFO", "/tmp/mico-voip-audio.fifo");
    const char *aplay = env_or("XZ_APLAY", "aplay");
    const char *alsa_device = env_or("XZ_ALSA_DEVICE", "default");
    int playback_enabled = env_enabled("XZ_PLAYBACK", 1);
    int local_aec_enabled = env_enabled("XZ_LOCAL_AEC", 0);
    /* Default to half-duplex: never offer the device's active TTS to the server. */
    int full_duplex = env_enabled("XZ_FULL_DUPLEX", 0);
    int barge_enabled = env_enabled("XZ_BARGE_IN", 0);
    /* New explicit dual-mode setting. Unset retains the installed legacy
     * behavior, so old scripts aren't silently changed by a client update. */
    const char *barge_mode=getenv("XZ_BARGE_ANY");
    if(barge_mode && *barge_mode) {
        if(strcmp(barge_mode,"0") && strcmp(barge_mode,"1")) {
            emit(&timeline,"CONFIG_ERROR","XZ_BARGE_ANY_must_be_0_or_1");return 2;
        }
        g_keyword_mode=!strcmp(barge_mode,"0");
        g_human_mode=!g_keyword_mode;
        g_phrase_uplink=0;
        full_duplex=0;
        barge_enabled=0;
        g_listen_mode="auto";
        emit(&timeline,"INTERRUPTION_MODE","XZ_BARGE_ANY=%s provider=speaker_xiaomi_asr",barge_mode);
    }
    g_listen_pause_ms = (unsigned)env_long("XZ_LISTEN_PAUSE_MS", 0, 0, 8000);
    if (g_listen_pause_ms >= 1000) {
        g_listen_mode = "manual";
        emit(&timeline, "MANUAL_LISTEN", "pause_ms=%u", g_listen_pause_ms);
        g_manual_end_word = env_or("XZ_LISTEN_END_WORD", "");
    } else {
        g_listen_pause_ms = 0;
    }
    int timeout_ms = (int)env_long("XZ_IDLE_TIMEOUT_MS", 120000, 0, 86400000);
    unsigned keepalive_minutes = (unsigned)env_long("XZ_KEEPALIVE_MINUTES", 0, 0, 120);
    if (keepalive_minutes) timeout_ms = 0; /* The script's maximum session duration owns expiry. */
    const char *task_query = env_or("XZ_MCP_TASK_QUERY", "");
    int task_enabled = env_long("XZ_MCP_TASK_AUTO", *task_query != 0, 0, 1) != 0;
    const char *task_root = env_or("XZ_MCP_TASK_ROOT", XZ_TASK_ROOT);
    unsigned aec_output_delay_ms = (unsigned)env_long("XZ_AEC_OUTPUT_DELAY_MS", 90, 0, 1000);
    unsigned barge_min_rms = (unsigned)env_long("XZ_BARGE_MIN_RMS", 900, 100, 12000);
    xz_input_gain input_gain;
    xz_input_gain_init_db(&input_gain,getenv("XZ_INPUT_GAIN_DB"),getenv("XZ_INPUT_GAIN"));
    emit(&timeline,"INPUT_GAIN","db=%.2f preset=%u scope=listening_uplink",input_gain.db,input_gain.preset);
    char device_id[128];

    if (!client_id || !*client_id || read_device_id(device_id, sizeof(device_id)) != 0) {
        emit(&timeline, "CONFIG_ERROR", "missing_device_or_client_id");
        if (timeline_stream != stdout && timeline_stream != stderr) fclose(timeline_stream);
        return 2;
    }
    int connect_timeout_ms=(int)env_long("XZ_CONNECT_TIMEOUT_MS",10000,1000,60000);
    xz_greeting_account account={url,device_id,client_id,token,connect_timeout_ms};
    if (argc>1) {
        if (!strcmp(argv[1],"--greeting-wav")) return argc==3 ? xz_greeting_wave(&account,argv[2]) : 2;
        if (argc>3 || (strcmp(argv[1],"--greeting-refresh") && strcmp(argv[1],"--greeting-update") &&
                       strcmp(argv[1],"--greeting-status") && strcmp(argv[1],"--greeting-preview"))) return 2;
        if (strcmp(argv[1],"--greeting-preview") || argc==3)
            return xz_greeting_config(&account,argv[1],argc==3 ? argv[2] : NULL,aplay,alsa_device);
        return 2;
    }
    if (barge_enabled && (!local_aec_enabled || !playback_enabled || !full_duplex)) {
        emit(&timeline, "CONFIG_ERROR", "barge_in_requires_aec_playback_and_full_duplex");
        if (timeline_stream != stdout && timeline_stream != stderr) fclose(timeline_stream);
        return 2;
    }

    emit(&timeline, "CLIENT_START", "protocol=1 mic_rate=16000 frame_ms=60 duplex=%d playback=%d local_aec=%d barge=%d phrase_uplink=%d listen=%s",
         full_duplex, playback_enabled, local_aec_enabled, barge_enabled,
         g_phrase_uplink, g_listen_mode);

    xz_ws ws;
    xz_session session;
    xz_home_mcp home = {0};
    const char *mcp_rows = getenv("XZ_MCP_SCRIPTS");
    if (!mcp_rows && env_enabled("XZ_HOME_MCP", 0))
        xz_home_mcp_configure(&home, getenv("XZ_HOME_MCP_SCRIPT"));
    xz_local_mcp_configure(&home, mcp_rows);
    emit(&timeline, "HOME_MCP_CONFIG", "provider_ready=%d", home.provider != NULL);
    unsigned char message[XZ_MESSAGE_CAP];
    size_t message_length = 0;
    int message_type = 0;
    char hello_json[512];
    int result = 5;
    /* Local echo cancellation does not require the gateway's AEC extension.
     * Keep realtime's existing negotiation and leave keyword mode independent. */
    int server_aec_enabled = env_enabled("XZ_SERVER_AEC", g_phrase_uplink);
    if (xz_protocol_build_hello(hello_json, sizeof(hello_json), server_aec_enabled, xz_local_mcp_enabled(&home)) != 0) {
        if (timeline_stream != stdout && timeline_stream != stderr) fclose(timeline_stream);
        return 4;
    }

    xz_opus_codec codec={0};
    xz_player player;
    xz_greeting_clip clip={0};
    int listen_first=xz_greeting_prepare(&account,&clip);
    xz_first_music_reference first_music={.fd=-1};
    if (listen_first) open_first_music_reference(&first_music);
    if (listen_first) wake_text="";
    if (!playback_enabled) xz_greeting_close(&clip);
    xz_startup *start=NULL;
    pthread_t capture_thread;
    int is_fifo=0, mic_fd=-1;
    unsigned mic_wait=(unsigned)env_long("XZ_MIC_WAIT_MS",15000,0,120000);
    if (listen_first) {
        mic_fd=wait_for_microphone(mic_path,(int)mic_wait,&is_fifo);
        if (mic_fd>=0 && (start=calloc(1,sizeof(*start))) &&
            !xz_opus_codec_init_input(&codec,XZ_MIC_RATE)) {
            atomic_init(&start->handoff,0);
            start->clip=clip;
            start->player=&player;
            start->codec=&codec;
            start->program=aplay;
            start->device=alsa_device;
            start->gain=&input_gain;
            start->music=&first_music;
            start->interrupt_on_speech=g_human_mode || !barge_mode || !*barge_mode;
            start->mic_fd=mic_fd;
            start->is_fifo=is_fifo;
            start->end_ms=g_listen_pause_ms ? g_listen_pause_ms : 600;
            pthread_attr_t attr;
            int have_attr=pthread_attr_init(&attr)==0;
            int started=have_attr && !pthread_attr_setstacksize(&attr,128u*1024u) &&
                        !pthread_create(&capture_thread,&attr,startup_worker,start);
            if (have_attr) pthread_attr_destroy(&attr);
            if (!started) {free(start);start=NULL;}
        } else {free(start);start=NULL;}
        if (start) emit(&timeline,"LOCAL_GREETING_START","buffer_limit=%u",XZ_STARTUP_AUDIO_MAX);
        else {
            xz_greeting_close(&clip);
            if (mic_fd>=0) close(mic_fd);
            mic_fd=-1;
            xz_opus_codec_destroy(&codec);
        }
    }
    char resolved_token[513];
    int token_error=xz_greeting_token(&account,resolved_token);
    if (token_error && start && !g_stop_requested) {
        emit(&timeline,"WS_TOKEN_RETRY","");
        token_error=xz_greeting_token(&account,resolved_token);
    }
    if (token_error) {
        emit(&timeline,"WS_TOKEN_ERROR","");
        result=3;
        goto connection_done;
    }
    /* The optional first utterance stays local until a validated hello and
     * listen/start. Retries can therefore keep it without re-sending a turn. */
    for (unsigned attempt = 0; attempt < 2 && !g_stop_requested; ++attempt) {
        if (xz_ws_connect(&ws, url, device_id, client_id, resolved_token, connect_timeout_ms) != 0) {
            emit(&timeline, "WS_CONNECT_ERROR", "attempt=%u", attempt + 1);
            result = 3;
            if (start && !attempt && !g_stop_requested) continue;
            break;
        }
        emit(&timeline, "WS_CONNECTED", "tls=%d attempt=%u", ws.tls, attempt + 1);
        xz_session_init(&session);
        xz_session_connected(&session);
        if (send_text(&ws, &timeline, "HELLO_SENT", hello_json) != 0) {
            xz_ws_close(&ws);
            result = 4;
            if (start && !attempt && !g_stop_requested) continue;
            break;
        }

        uint64_t hello_deadline = monotonic_ms() + (attempt == 0 ? (start ? 8000 : 3500) : 10000);
        int protocol_error = 0;
        while (!g_stop_requested && monotonic_ms() < hello_deadline) {
            int rc = xz_ws_receive(&ws, &message_type, message, sizeof(message),
                                   &message_length, 100);
            if (rc < 0 || (rc > 0 && message_type == XZ_WS_CLOSED)) break;
            if (rc == 0) continue;
            if (message_type != XZ_WS_TEXT) {
                emit(&timeline, "PRE_HELLO_BINARY_REJECTED", "bytes=%zu", message_length);
                protocol_error = 1;
                break;
            }
            xz_hello hello;
            char server_session_id[96] = "";
            if (xz_protocol_parse_server_hello((const char *)message, message_length,
                                               &hello, server_session_id,
                                               sizeof(server_session_id)) != 0 ||
                xz_session_accept_hello(&session, &hello) != 0) {
                emit(&timeline, "HELLO_REJECTED", "");
                protocol_error = 1;
                break;
            }
            result = 0;
            emit(&timeline, "HELLO_OK", "version=%d server_rate=%d session_id_bytes=%zu",
                 hello.version, hello.sample_rate, strlen(server_session_id));
            break;
        }
        if (!result) break;
        xz_ws_close(&ws);
        if (protocol_error || g_stop_requested || attempt != 0) break;
        emit(&timeline, "HELLO_RETRY", "attempt=2");
    }
connection_done:
    if (start) {
        atomic_store(&start->handoff, (result || g_stop_requested) ? -1 : 1);
        pthread_join(capture_thread,NULL);
        emit(&timeline,"LOCAL_GREETING_CAPTURE","played=%d speech=%d interrupted=%d frames=%u bytes=%zu overflow=%d",
             start->played,start->spoke,start->interrupted,start->used_frames,start->used,start->overflow);
        if (start->guarded_frames)
            emit(&timeline,"LOCAL_GREETING_INPUT_GUARDED","frames=%u",start->guarded_frames);
        if (start->greeting_error) emit(&timeline,"LOCAL_GREETING_PLAYBACK_ERROR","");
    }
    if (result || g_stop_requested) {
        if (result == 5) emit(&timeline, "HELLO_TIMEOUT_OR_INVALID", "");
        if (start && !g_stop_requested) emit(&timeline,"LOCAL_GREETING_RETRY_REQUIRED","reason=connection");
        if (!result) xz_ws_close(&ws);
        if (mic_fd>=0) close(mic_fd);
        xz_opus_codec_destroy(&codec);
        if (start && playback_enabled && !g_stop_requested) xz_greeting_retry(aplay,alsa_device);
        free(start);
        if (timeline_stream != stdout && timeline_stream != stderr) fclose(timeline_stream);
        return result ? result : 1;
    }
    if (start && (start->overflow || start->unavailable)) {
        emit(&timeline,"LOCAL_GREETING_RETRY_REQUIRED","reason=%s",start->overflow ? "buffer" : "microphone");
        free(start);
        close(mic_fd);
        xz_opus_codec_destroy(&codec);
        xz_ws_close(&ws);
        if (playback_enabled) xz_greeting_retry(aplay,alsa_device);
        if (timeline_stream!=stdout && timeline_stream!=stderr) fclose(timeline_stream);
        return 12;
    }

    if ((start ? xz_opus_codec_set_output(&codec,session.server_sample_rate) :
                 xz_opus_codec_init(&codec,XZ_MIC_RATE,session.server_sample_rate))) {
        emit(&timeline, "OPUS_INIT_ERROR", "server_rate=%d", session.server_sample_rate);
        xz_opus_codec_destroy(&codec);
        if (mic_fd>=0) close(mic_fd);
        free(start);
        xz_ws_close(&ws);
        if (timeline_stream != stdout && timeline_stream != stderr) fclose(timeline_stream);
        return 6;
    }

    xz_aec aec;
    memset(&aec, 0, sizeof(aec));
    if (local_aec_enabled) {
        size_t delay_samples = (size_t)env_long("XZ_AEC_DELAY_MS", 5, 0, 60) * XZ_MIC_RATE / 1000;
        if (!playback_enabled || xz_aec_init(&aec, XZ_MIC_RATE, 128,
                                             delay_samples, 0.15f) != 0) {
            emit(&timeline, "AEC_INIT_ERROR", "");
            xz_opus_codec_destroy(&codec);
            if (mic_fd>=0) close(mic_fd);
            free(start);
            xz_ws_close(&ws);
            if (timeline_stream != stdout && timeline_stream != stderr) fclose(timeline_stream);
            return 7;
        }
    }
    xz_barge_gate barge_gate;
    xz_barge_gate_init(&barge_gate, 3, barge_min_rms);

    if (mic_fd<0) mic_fd=wait_for_microphone(mic_path,(int)mic_wait,&is_fifo);
    if (mic_fd < 0) {
        emit(&timeline, "MIC_OPEN_ERROR", "fifo_path_configured=1");
        xz_aec_destroy(&aec);
        xz_opus_codec_destroy(&codec);
        free(start);
        xz_ws_close(&ws);
        if (timeline_stream != stdout && timeline_stream != stderr) fclose(timeline_stream);
        return 8;
    }
    emit(&timeline, "MIC_OPEN", "source=%s", is_fifo ? "fifo" : "file");

    char task_session_dir[XZ_TASK_PATH_MAX] = {0};
    if (task_enabled && xz_task_session_open(task_root, task_session_dir)) {
        emit(&timeline, "MCP_TASK_SESSION_ERROR", "");
        task_enabled = 0;
    }
    char json[512];
    /* Auto VAD needs a single explicit end for a complete cached turn. The
     * manual mode instead leaves a short live interval after the greeting. */
    int completed_startup = !g_listen_pause_ms && start && start->spoke && start->quiet_ms >= start->end_ms;
    if ((*wake_text&&(xz_protocol_build_detect(json,sizeof json,session.session_id,wake_text)!=0||
                      send_text(&ws,&timeline,"WAKE_DETECT",json)!=0))||
        (completed_startup
           ? (xz_protocol_build_listen(json,sizeof json,session.session_id,"start","manual") ||
              send_text(&ws,&timeline,"LISTEN_START",json))
           : send_listen_start(&ws,&timeline,session.session_id))!=0) {
        xz_task_session_close(task_session_dir);
        close(mic_fd);
        xz_aec_destroy(&aec);
        xz_opus_codec_destroy(&codec);
        free(start);
        xz_ws_close(&ws);
        if (timeline_stream != stdout && timeline_stream != stderr) fclose(timeline_stream);
        return 9;
    }

    (void)lx06_dialog_light(LX06_LIGHT_LISTENING);
    int awaiting_startup_reply=0;
    int heard_first_speech=0, unsolicited_tts=0, first_response_allowed=!listen_first;
    xz_first_uplink first = {0};
    if (listen_first) {
        first_packet_trace = &timeline;
        emit(&timeline, "FIRST_USER_AUDIO_GUARD", "lead_ms=%u", XZ_FIRST_VOICE_LEAD_FRAMES * XZ_FRAME_MS);
    }
    unsigned early_speech=0, early_quiet=0, early_frames=0;
    unsigned char mic_pending[XZ_MIC_BYTES];
    size_t mic_pending_bytes=0;
    if (start) {
        mic_pending_bytes=start->pending_size;
        if (start->pending_guarded) memset(mic_pending,0,mic_pending_bytes);
        else memcpy(mic_pending,start->pending,mic_pending_bytes);
        if (start->spoke) {
            emit(&timeline, "FIRST_USER_SPEECH_CONFIRMED", "source=startup music_ref_packets=%u",
                 first_music.received);
            int failed=startup_send(start,&ws)!=0;
            if (!failed) {
                early_frames=start->used_frames;
                early_speech=2;
                heard_first_speech=1;
                close_first_music_reference(&first_music);
                early_quiet=start->quiet_ms;
                emit(&timeline,"LOCAL_GREETING_REPLAY","frames=%u bytes=%zu",early_frames,start->used);
                if (completed_startup) {
                    failed=xz_protocol_build_listen(json,sizeof(json),session.session_id,"stop",NULL) ||
                           send_text(&ws,&timeline,"LOCAL_GREETING_LISTEN_STOP",json) ||
                           xz_session_listen_stop(&session);
                    awaiting_startup_reply=!failed;
                }
            }
            if (failed) {
                xz_task_session_close(task_session_dir);
                close(mic_fd);
                xz_aec_destroy(&aec);
                xz_opus_codec_destroy(&codec);
                xz_ws_close(&ws);
                free(start);
                return 12;
            }
        }
        free(start);
    }
    memset(&player, 0, sizeof(player));
    int player_ready = 0;
    int player_active = 0;
    int tts_active = 0;
    int playback_draining = 0;
    int pending_barge = 0;
    int mic_eof = 0;
    int partial_reported = 0;
    uint64_t frames_sent = early_frames;
    uint64_t audio_rx_frames = 0;
    uint64_t last_activity = monotonic_ms();
    uint64_t next_ping = last_activity + XZ_KEEPALIVE_INTERVAL_MS;
    xz_task_poll task_poll = {0};
    uint64_t task_quiet_since = 0, latest_task_mic = 0;
    uint64_t echo_until_ms = 0;
    uint64_t playback_tail_until_ms = 0;
    char spoken_text[1024] = "";
    xz_goodbye_state goodbye;
    memset(&goodbye, 0, sizeof(goodbye));
    goodbye.phrase = goodbye_text;
    int16_t mic_pcm[XZ_MIC_SAMPLES];
    int16_t processed_pcm[XZ_MIC_SAMPLES];
    int16_t reference_pcm[XZ_MIC_SAMPLES];
    int16_t decoded_pcm[XZ_MAX_SERVER_SAMPLES];
    unsigned char opus_packet[XZ_OPUS_PACKET_CAP];
    xz_reference_ring reference_ring;
    memset(&reference_ring, 0, sizeof(reference_ring));
    int output_rate = session.server_sample_rate;
    uint64_t idle_timeout_ms = timeout_ms > 0 ? (uint64_t)timeout_ms : 0;
    int exit_status = 0;
    int finished = 0;
    lx06_control_asr *control_asr=NULL;
    if(g_keyword_mode || (g_human_mode && playback_enabled) || *g_manual_end_word) {
        control_asr=lx06_control_asr_open(env_or("LX06_CONTROL_ASR_SOCKET",""));
        if(!control_asr && g_keyword_mode){emit(&timeline,"CONTROL_ASR_UNAVAILABLE","protected_mode_requires_bridge");finished=1;exit_status=16;}
        if(!control_asr && *g_manual_end_word)emit(&timeline,"MANUAL_END_WORD_UNAVAILABLE","fallback=silence");
        if(g_keyword_mode)g_waiting=*wake_text!=0;
    }
    db_echo human_echo = {0};
    xz_human_barge *human_barge = NULL;
    if (g_human_mode && playback_enabled) {
        human_echo.speech_rms = (unsigned)env_long("XZ_BARGE_RMS", XZ_BARGE_DEFAULT_RMS,
                                                  DB_BARGE_MIN_RMS, DB_BARGE_MAX_RMS);
        human_echo.require_reference = 1;
        if (control_asr && (human_barge = calloc(1, sizeof(*human_barge))) &&
            pthread_mutex_init(&human_echo.lock, NULL) != 0) {
            free(human_barge);
            human_barge = NULL;
        }
        if (human_barge) emit(&timeline, "HUMAN_BARGE_READY", "rms=%u", human_echo.speech_rms);
        else emit(&timeline, "HUMAN_BARGE_UNAVAILABLE", "fallback=protected_half_duplex");
    }
    db_echo *playback_echo = human_barge ? &human_echo : NULL;
    if (control_asr && *g_manual_end_word) {
        g_manual_audio = calloc(1, sizeof(*g_manual_audio));
        if (g_manual_audio) g_manual_audio->cue_at = UINT64_MAX;
        else emit(&timeline, "MANUAL_END_WORD_UNAVAILABLE", "fallback=silence");
    }
    if (g_listen_pause_ms && early_speech && !awaiting_startup_reply) {
        g_manual_speech_frames=early_speech;
        unsigned live_grace = g_listen_pause_ms < XZ_STARTUP_LISTEN_GRACE_MS ?
                              g_listen_pause_ms : XZ_STARTUP_LISTEN_GRACE_MS;
        unsigned cached_limit = g_listen_pause_ms - live_grace;
        g_manual_quiet_ms = early_quiet < cached_limit ? early_quiet : cached_limit;
    }
    if (awaiting_startup_reply) {
        g_waiting = 1;
        g_turn_transcript_deadline = monotonic_ms() + XZ_TURN_TRANSCRIPT_TIMEOUT_MS;
    }
    int auxiliary_active = 0;
    uint64_t music_handoff_at = 0;
    int music_reply_started = 0;
    uint64_t home_handoff_at = 0;
    int home_reply_started = 0;
    unsigned last_pages=0;

    while (!g_stop_requested && !finished) {
        if (!home.home_handoff && home_handoff_at) {
            home_handoff_at = 0;
            home_reply_started = 0;
        }
        if (home.home_handoff && !home.music_handoff) {
            uint64_t current = monotonic_ms();
            if (!home_handoff_at) {
                home_handoff_at = current;
                home_reply_started = 0;
                emit(&timeline, "HOME_DIALOG_HANDOFF", "had_ack=%d", home.home_handoff_had_ack);
            }
            int reply_busy = tts_active || player_active || playback_draining || pending_playback_bytes;
            if (reply_busy) home_reply_started = 1;
            int ready_to_exit = 0;
            if (!reply_busy) {
                if (home_reply_started) ready_to_exit = 1;
                else if (home.home_handoff_had_ack && current - home_handoff_at >= 600) ready_to_exit = 1;
                else if (!home.home_handoff_had_ack && current - home_handoff_at >= 6000) ready_to_exit = 1;
            } else if (current - home_handoff_at >= 20000) {
                ready_to_exit = 1;
            }
            if (ready_to_exit) {
                if (reply_busy) abort_player(&player, &player_ready);
                pending_playback_bytes = 0;
                emit(&timeline, "HOME_DIALOG_END", "reply_received=%d had_ack=%d",
                     home_reply_started, home.home_handoff_had_ack);
                xz_user_log("信息", "智能家居控制完成并答复完毕，自动退出小智对话");
                (void)send_goodbye(&ws, &session, &timeline, &goodbye);
                break;
            }
        }
        if (home.music_handoff) {
            uint64_t current = monotonic_ms();
            int wait_for_reply = home.music_handoff == XZ_MUSIC_HANDOFF_DRAIN_REPLY;
            if (!music_handoff_at) {
                music_handoff_at = current;
                emit(&timeline, "MUSIC_PLAYLIST_HANDOFF", "waiting_for_reply=%d", wait_for_reply);
            }
            int reply_busy = tts_active || player_active || playback_draining || pending_playback_bytes;
            music_reply_started |= reply_busy;
            if (!wait_for_reply || (!reply_busy && (music_reply_started || current - music_handoff_at >= 2500)) ||
                current - music_handoff_at >= 15000) {
                if (reply_busy) abort_player(&player, &player_ready);
                pending_playback_bytes = 0;
                emit(&timeline, "MUSIC_DIALOG_END", "reply_received=%d", music_reply_started);
                (void)send_goodbye(&ws, &session, &timeline, &goodbye);
                break;
            }
        }
        int rc = xz_ws_receive(&ws, &message_type, message, sizeof(message),
                               &message_length, 5);
        if (rc < 0) {
            emit(&timeline, "WS_RECEIVE_ERROR", "");
            exit_status = 10;
            break;
        }
        if (rc > 0) {
            if (message_type == XZ_WS_CLOSED) {
                emit(&timeline, "WS_CLOSED", "");
                break;
            }
            if (message_type == XZ_WS_TEXT) {
                if (!first_response_allowed && heard_first_speech &&
                    (!g_listen_pause_ms || g_waiting)) first_response_allowed=1;
                if (listen_first && (!first_response_allowed || unsolicited_tts)) {
                    xz_server_event event;
                    int parsed=!xz_event_parse_text((const char *)message,message_length,&event);
                    if (parsed && event.type==XZ_EVENT_MCP && !first_response_allowed) {
                        emit(&timeline, "MCP_AWAITING_FIRST_USER", "");
                        if (xz_local_mcp_enabled(&home) &&
                            xz_home_mcp_request(&home, &ws, session.session_id, (const char *)message,
                                                message_length, monotonic_ms(), XZ_MCP_WAITING_FOR_USER)) {
                            exit_status = 11;
                            break;
                        }
                        continue;
                    } else if (parsed && event.type==XZ_EVENT_STT && event.text[0]) {
                        if (!first_response_allowed) {
                            emit(&timeline,"LOCAL_GREETING_STT_WITHOUT_USER_TURN","text_bytes=%zu",event.text_bytes);
                            continue;
                        }
                        unsolicited_tts=0;
                    } else if (parsed && event.type==XZ_EVENT_TTS) {
                        if (!strcmp(event.state,"start")) {
                            unsolicited_tts=1;
                            emit(&timeline,"LOCAL_GREETING_SERVER_PROMPT_IGNORED","");
                        } else if (!strcmp(event.state,"stop")) unsolicited_tts=0;
                        else if (!strcmp(event.state,"sentence_start")) unsolicited_tts=1;
                        continue;
                    }
                }
                int event_result = handle_server_text(&ws, &session, &timeline,
                    message, message_length, &tts_active, spoken_text,
                    sizeof(spoken_text), &echo_until_ms, &pending_barge,
                    barge_enabled, &barge_gate, &player, &player_ready, &player_active,
                    &playback_draining, &playback_tail_until_ms, g_listen_mode, &goodbye,
                    &last_activity, &home);
                if (event_result < 0) {
                    exit_status = 11;
                    break;
                }
                if (event_result > 0) finished = 1;
                if (tts_active) awaiting_startup_reply=0;
            } else if (message_type == XZ_WS_BINARY && !g_discard_reply_tail &&
                       (!home.info_latched || (home.info_audio && !home.info_finished && !home.info_skip_sentence)) &&
                       (!listen_first || (first_response_allowed && !unsolicited_tts))) {
                int samples = xz_opus_decode(&codec, message, message_length,
                                             decoded_pcm, XZ_MAX_SERVER_SAMPLES);
                if (samples <= 0) {
                    emit(&timeline, "TTS_OPUS_DECODE_ERROR", "packet_bytes=%zu", message_length);
                    continue;
                }
                audio_rx_frames++;
                last_activity = monotonic_ms();
                if (music_feedback.holding) {
                    if (playback_enabled && !music_feedback.overflow &&
                        queue_pending_playback(decoded_pcm, (size_t)samples * sizeof(int16_t))) {
                        music_feedback.overflow = 1;
                        emit(&timeline, "MUSIC_REPLY_HOLD_LIMIT", "");
                    }
                    continue;
                }
                if (g_skip_completion_sentence) continue;
                if (playback_enabled) {
                    if (pending_playback_bytes) {
                        size_t offset = pending_playback_bytes;
                        if (queue_pending_playback(decoded_pcm, (size_t)samples * sizeof(int16_t))) {
                            emit(&timeline, "PLAYBACK_PENDING_OVERFLOW", ""); exit_status=15; break;
                        }
                        if (tts_active) note_home_ack_pcm(&home, offset, 1, last_activity);
                    } else if (start_player(&player, &player_ready, aplay, alsa_device,
                                     output_rate, playback_echo) != 0) {
                        emit(&timeline, "PLAYBACK_START_ERROR", "");
                    } else {
                        player_active = 1;
                        size_t offset = xz_player_pcm_queued_total(&player);
                        int write_result = xz_player_write(&player, decoded_pcm,
                                            (size_t)samples * sizeof(int16_t));
                        if (write_result == -2 && queue_pending_playback(decoded_pcm,
                                             (size_t)samples * sizeof(int16_t)) == 0) {
                            emit(&timeline, "PLAYBACK_DEFERRED", "samples=%d", samples);
                            if (tts_active) note_home_ack_pcm(&home, 0, 1, last_activity);
                        } else if (write_result != 0) {
                            emit(&timeline, "PLAYBACK_QUEUE_ERROR", "samples=%d reason=%d queued=%zu capacity=%u",
                                 samples, write_result, xz_player_queued(&player), XZ_PLAYER_QUEUE_CAPACITY);
                            exit_status=15; break;
                        } else {
                            if (tts_active) note_home_ack_pcm(&home, offset, 0, last_activity);
                            emit(&timeline, "TTS_PCM_QUEUED", "samples=%d queue_cap=%u",
                                 samples, XZ_PLAYER_QUEUE_CAPACITY);
                        }
                    }
                }
                if (local_aec_enabled && playback_enabled) {
                    reference_append(&reference_ring, decoded_pcm, (size_t)samples, output_rate);
                }
                emit(&timeline, "TTS_OPUS_RX", "packet_bytes=%zu pcm_samples=%d frame=%llu",
                     message_length, samples, (unsigned long long)audio_rx_frames);
            }
        }

        uint64_t now = monotonic_ms();
        if (g_turn_transcript_deadline && now >= g_turn_transcript_deadline &&
            session.state == XZ_WAIT_RESPONSE) {
            /* Close the stalled connection so a late transcript cannot be
             * mistaken for a command from the next wake. */
            emit(&timeline, "TURN_TRANSCRIPT_TIMEOUT", "wait_ms=%u", XZ_TURN_TRANSCRIPT_TIMEOUT_MS);
            exit_status = 17;
            break;
        }
        int audible = home.info_entry || tts_active || player_active || playback_draining || pending_playback_bytes;
        if (task_poll.awaiting_until && (audible || !g_waiting))
            task_poll.awaiting_until = 0;
        uint64_t manual_tag = g_manual_audio && g_manual_turn && !audible && !g_waiting &&
                              !goodbye.sent_ms && now >= playback_tail_until_ms ?
                              XZ_MANUAL_TURN_TAG | g_manual_turn : 0;
        int human_observe = control_asr && human_barge && player_active &&
                            !goodbye.pending && !goodbye.sent_ms;
        int human_listen_goodbye = g_human_mode && *goodbye_text && !audible &&
                                   !manual_tag && !goodbye.pending &&
                                   !goodbye.sent_ms && now >= playback_tail_until_ms &&
                                   (!human_barge || now >= human_barge->guard_tail_until);
        if (human_barge && !human_observe) {
            human_barge->used = 0;
            human_barge->last_voice = 0;
            human_barge->partial_since = 0;
        }
        int want_auxiliary = g_keyword_mode || manual_tag != 0 || human_observe || human_listen_goodbye;
        if (control_asr && (!listen_first || heard_first_speech) && (want_auxiliary || auxiliary_active)) {
            char control[2048];
            lx06_control_asr_reply(control_asr, manual_tag ? manual_tag : (audible||g_waiting)?g_reply_serial:0);
            int got = lx06_control_asr_feed(control_asr,want_auxiliary,NULL,0,now);
            auxiliary_active = want_auxiliary;
            if (!got && want_auxiliary)
                got = lx06_control_asr_poll(control_asr,control,sizeof(control),now);
            if (!got && manual_tag && manual_cue_is_held() && g_manual_quiet_ms >= XZ_MANUAL_WORD_QUIET_MS) {
                uint64_t partial_tag;
                const char *partial = lx06_control_asr_partial(control_asr, &partial_tag);
                if (partial_tag == manual_tag &&
                    (xz_text_is_phrase(partial, g_manual_end_word) ||
                     g_manual_quiet_ms >= XZ_MANUAL_SEGMENT_END_MS) &&
                    lx06_control_asr_end_utterance(control_asr, manual_tag, now) < 0)
                    got = -1;
            }
            if(got<0 && g_keyword_mode){emit(&timeline,"CONTROL_ASR_ERROR","closing_protected_session");exit_status=16;break;}
            if (got < 0) {
                lx06_control_asr_close(control_asr);
                control_asr = NULL;
                human_observe = 0;
                if (human_barge) emit(&timeline, "HUMAN_BARGE_UNAVAILABLE", "fallback=protected_half_duplex");
                if (*g_manual_end_word) emit(&timeline, "MANUAL_END_WORD_UNAVAILABLE", "fallback=silence");
                if (g_manual_audio && send_held_audio(&ws, g_manual_audio->next)) {exit_status=12;break;}
                free(g_manual_audio);
                g_manual_audio = NULL;
            } else if (got > 0 && manual_tag && lx06_control_asr_result_reply(control_asr) == manual_tag) {
                int matched = xz_text_is_phrase(control, g_manual_end_word);
                int held = manual_cue_is_held();
                emit(&timeline, "MANUAL_CUE_FINAL", "matched=%d held=%d", matched, held);
                if (matched && held && send_manual_stop(&ws, &timeline, &session, 1)) {
                    exit_status = 12;
                    break;
                }
                /* A later automatic ASR restart must never inherit the
                   preceding segment's cut point. */
                if (!matched || !held) g_manual_audio->cue_at = UINT64_MAX;
            } else if (human_observe && human_barge->last_voice) {
                uint64_t reply = lx06_control_asr_result_reply(control_asr);
                const char *text = control;
                if (!got) text = lx06_control_asr_partial(control_asr, &reply);
                int independent = reply == g_reply_serial && *spoken_text &&
                    now - human_barge->last_voice <= 700 && xz_text_has_speech(text, got ? 2 : 4) &&
                    !xz_text_is_echo(text, spoken_text) && !xz_text_matches_phrase(spoken_text, text);
                if (!independent) human_barge->partial_since = 0;
                else if (!got && (!human_barge->partial_since || strcmp(human_barge->partial, text))) {
                    snprintf(human_barge->partial, sizeof(human_barge->partial), "%s", text);
                    human_barge->partial_since = now;
                } else if (got || now - human_barge->partial_since >= 75) {
                    int cancel_remote = tts_active;
                    xz_local_info_cancel(&home);
                    xz_home_mcp_cancel_ack(&home);
                    abort_player(&player, &player_ready);
                    player_active = tts_active = playback_draining = g_waiting = 0;
                    playback_tail_until_ms = 0;
                    human_barge->guard_tail_until = monotonic_ms() + 460;
                    g_discard_reply_tail = 1;
                    if (session.state == XZ_SPEAKING) (void)xz_session_abort(&session);
                    else if (session.state == XZ_WAIT_RESPONSE) session.state = XZ_LISTENING;
                    pending_barge = 0;
                    xz_barge_gate_reset(&barge_gate);
                    last_activity = now;
                    (void)lx06_dialog_light(LX06_LIGHT_INTERRUPTED);
                    emit(&timeline, "HUMAN_BARGE", "source=%s buffered_ms=%u",
                         got ? "asr_final" : "asr_partial", human_barge->used * XZ_FRAME_MS);
                    if (xz_text_matches_list(text, goodbye_text)) {
                        emit(&timeline, "GOODBYE_WORD_DETECTED", "source=human_barge_asr");
                        finished = 1;
                        if (send_goodbye(&ws, &session, &timeline, &goodbye)) exit_status = 16;
                        break;
                    }
                    char abort[256];
                    if ((cancel_remote && (xz_protocol_build_abort(abort, sizeof(abort), session.session_id,
                                                                 "wake_word_detected") ||
                                           send_text(&ws, &timeline, "ABORT_SENT", abort))) ||
                        send_listen_start(&ws, &timeline, session.session_id) ||
                        replay_barge_audio(human_barge, &ws, &codec)) {
                        exit_status = 16;
                        break;
                    }
                    if (lx06_control_asr_feed(control_asr, 0, NULL, 0, now) < 0) {
                        lx06_control_asr_close(control_asr);
                        control_asr = NULL;
                    }
                    auxiliary_active = 0;
                    human_observe = audible = 0;
                }
            } else if (got > 0 && human_listen_goodbye &&
                       lx06_control_asr_result_reply(control_asr) == (g_waiting ? g_reply_serial : 0) &&
                       xz_text_matches_list(control, goodbye_text) &&
                       !(spoken_text[0] && now <= echo_until_ms + 3000 &&
                         xz_self_echo(control, spoken_text, g_open_list, goodbye_text, g_interrupt_list))) {
                emit(&timeline, "GOODBYE_WORD_DETECTED", "source=human_listen_asr");
                finished = 1;
                if (send_goodbye(&ws, &session, &timeline, &goodbye)) exit_status = 16;
                break;
            } else if (got > 0 && g_keyword_mode) {
                emit(&timeline,"CONTROL_ASR_FINAL","text=%s",control);
                int echo=audible && spoken_text[0] && xz_self_echo(control,spoken_text,g_open_list,goodbye_text,g_interrupt_list);
                if(echo)emit(&timeline,"CONTROL_SELF_ECHO_SUPPRESSED","");
                else if(xz_text_matches_list(control,goodbye_text)) {
                    abort_player(&player,&player_ready);player_active=tts_active=playback_draining=0;pending_playback_bytes=0;g_waiting=0;
                    goodbye.pending=1;goodbye.seen_ms=now;
                    emit(&timeline,"GOODBYE_WORD_DETECTED","source=speaker_asr");
                    (void)send_goodbye(&ws,&session,&timeline,&goodbye);
                    finished=1;break;
                } else if(xz_text_matches_list(control,g_interrupt_list)) {
                    if(g_interrupt_consumed || (!audible && !g_waiting) ||
                       lx06_control_asr_result_reply(control_asr)!=g_reply_serial) {
                        emit(&timeline,"REPEATED_INTERRUPT_IGNORED","listening_unchanged");continue;
                    }
                    g_interrupt_consumed=1;
                    g_discard_reply_tail=1;
                    xz_local_info_cancel(&home);
                    xz_home_mcp_cancel_ack(&home);
                    char abort_json[256];
                    if(xz_protocol_build_abort(abort_json,sizeof(abort_json),session.session_id,"wake_word_detected") || xz_ws_send_text(&ws,abort_json)) {exit_status=16;break;}
                    abort_player(&player,&player_ready);player_active=tts_active=playback_draining=0;pending_playback_bytes=0;g_waiting=0;
                    if(session.state==XZ_SPEAKING)(void)xz_session_abort(&session);
                    pending_barge=0;xz_barge_gate_reset(&barge_gate);last_activity=now;
                    emit(&timeline,"INTERRUPT_WORD","source=speaker_asr");
                    emit(&timeline,"ABORT_SENT","reason=interrupt_word");
                    (void)lx06_dialog_light(LX06_LIGHT_INTERRUPTED);
                    if(send_listen_start(&ws,&timeline,session.session_id)){exit_status=16;break;}
                } else emit(&timeline,"CONTROL_NON_WORD_IGNORED","text_bytes=%zu",strlen(control));
            }
        }
        if (!mic_eof && !g_stop_requested) {
            ssize_t got = read(mic_fd, mic_pending + mic_pending_bytes,
                               sizeof(mic_pending) - mic_pending_bytes);
            if (got > 0) {
                mic_pending_bytes += (size_t)got;
                if (mic_pending_bytes == sizeof(mic_pending)) {
                    if (awaiting_startup_reply) {mic_pending_bytes=0;continue;}
                    uint64_t capture_end_ms = monotonic_ms();
                    uint64_t capture_start_ms = capture_end_ms >= XZ_FRAME_MS ?
                                                capture_end_ms - XZ_FRAME_MS : 0;
                    memcpy(mic_pcm, mic_pending, sizeof(mic_pcm));
                    memcpy(processed_pcm, mic_pcm, sizeof(processed_pcm));
                    double echo_correlation = 1.0;
                    unsigned rms = 0;
                    if (local_aec_enabled && !g_human_mode &&
                        (tts_active || player_active || playback_draining)) {
                        reference_frame(&reference_ring, capture_start_ms,
                                        aec_output_delay_ms, reference_pcm);
                        if (xz_aec_process(&aec, reference_pcm, mic_pcm,
                                           processed_pcm, XZ_MIC_SAMPLES) != 0) {
                            emit(&timeline, "AEC_PROCESS_ERROR", "");
                        }
                        echo_correlation = aec.last_correlation;
                    }
                    if (human_barge) {
                        /* Never feed speaker-dominated frames to either recognizer.
                         * The short lead buffer preserves the beginning of speech. */
                        int protect = human_observe || capture_end_ms < human_barge->guard_tail_until;
                        for (size_t offset = 0; offset < sizeof(processed_pcm); offset += DB_ECHO_FRAME_BYTES)
                            db_echo_filter(&human_echo, mic_pending + offset, protect, capture_end_ms,
                                           (unsigned char *)processed_pcm + offset);
                        if (human_observe) {
                            if (frame_speech_like(processed_pcm, frame_rms(processed_pcm)))
                                human_barge->last_voice = capture_end_ms;
                            memcpy(human_barge->pcm[human_barge->next], processed_pcm, sizeof(processed_pcm));
                            human_barge->next = (human_barge->next + 1) % XZ_BARGE_HISTORY;
                            unsigned capacity = human_barge->last_voice ? XZ_BARGE_HISTORY : 2;
                            if (human_barge->used < capacity) ++human_barge->used;
                        }
                    }
                    rms = frame_rms(processed_pcm);
                    int speech_like = frame_speech_like(processed_pcm, rms);
                    if (tts_active && local_aec_enabled &&
                        xz_barge_gate_observe(&barge_gate, 1, rms,
                                              (float)echo_correlation, speech_like)) {
                        pending_barge = 1;
                        emit(&timeline, "BARGE_CANDIDATE", "rms=%u corr=%.3f speech_like=%d",
                             rms, echo_correlation, speech_like);
                    }
                    const int16_t *uplink_pcm = processed_pcm;
                    int protected_audio=(g_keyword_mode || g_human_mode) && (audible || g_waiting);
                    /* Native realtime also uploads microphone frames while
                     * listening. After the actual player exits, replace tail
                     * frames with silence for BOTH recognizers. Use the frame
                     * start so a frame straddling the deadline cannot leak
                     * the room's last playback samples. Keep the cadence and
                     * connection alive; never delay or replay these frames. */
                    int tail_protected = !tts_active && !player_active &&
                        !pending_playback_bytes && playback_tail_until_ms &&
                        capture_start_ms < playback_tail_until_ms;
                    if (task_enabled) {
                        latest_task_mic = capture_end_ms;
                        if (audible || tail_protected || speech_like || g_waiting) {
                            task_quiet_since = 0;
                        } else if (!task_quiet_since) {
                            task_quiet_since = capture_start_ms;
                        }
                        /* A status query may be dropped to accept the caller's
                           first voiced frame while the remote reply is pending. */
                        if (task_poll.awaiting_until && !audible && !tail_protected && speech_like) {
                            if (cancel_task_query(&ws, &timeline, session.session_id, &task_poll,
                                                  "MCP_TASK_YIELD_TO_SPEECH") != 0) {
                                exit_status = 12;
                                break;
                            }
                            protected_audio = 0;
                        }
                    }
                    if (tail_protected) memset(processed_pcm, 0, sizeof(processed_pcm));
                    int manual_listening = g_listen_pause_ms && !audible &&
                        !g_waiting && !tail_protected && !goodbye.sent_ms;
                    if (listen_first && !heard_first_speech) {
                        mic_pending_bytes = 0;
                        if (protected_audio || audible || tail_protected) {
                            first.used = 0;
                            first.voice = (xz_first_voice){0};
                            continue;
                        }
                        memcpy(first.pcm[first.next], processed_pcm, sizeof(processed_pcm));
                        first.next = (first.next + 1) % XZ_FIRST_VOICE_LEAD_FRAMES;
                        if (first.used < XZ_FIRST_VOICE_LEAD_FRAMES) ++first.used;
                        if (!observe_first_voice(&first.voice, processed_pcm, &first_music)) continue;
                        emit(&timeline, "FIRST_USER_SPEECH_CONFIRMED", "source=live lead_ms=%u music_ref_packets=%u",
                             first.used * XZ_FRAME_MS, first_music.received);
                        for (unsigned i = 0; i < first.used; ++i) {
                            unsigned at = (first.next + XZ_FIRST_VOICE_LEAD_FRAMES - first.used + i)
                                        % XZ_FIRST_VOICE_LEAD_FRAMES;
                            xz_input_gain_apply(&input_gain, first.pcm[at], XZ_MIC_SAMPLES, 1);
                            int bytes = xz_opus_encode(&codec, first.pcm[at], XZ_MIC_SAMPLES,
                                                      opus_packet, sizeof(opus_packet));
                            if (bytes <= 0 || stage_manual_audio(&ws, opus_packet, (size_t)bytes)) {
                                exit_status = 12;
                                break;
                            }
                            ++frames_sent;
                        }
                        if (exit_status) break;
                        heard_first_speech = 1;
                        close_first_music_reference(&first_music);
                        if (manual_listening) {
                            g_manual_speech_frames = 2;
                            g_manual_quiet_ms = 0;
                        }
                        last_activity = capture_end_ms;
                        continue;
                    }
                    int auxiliary_error = 0;
                    if (control_asr && manual_listening && g_manual_audio) {
                        xz_manual_audio *audio = g_manual_audio;
                        int recent_cue = manual_cue_is_held() &&
                            audio->next - audio->cue_at < XZ_MANUAL_PENDING_FRAMES;
                        if (speech_like && g_manual_quiet_ms >= XZ_MANUAL_WORD_GAP_MS && !recent_cue) {
                            /* Replay the PCM before the local speech gate, including
                               unvoiced consonants at the beginning of the cue. */
                            audio->cue_at = audio->next - audio->lead_used;
                            ++g_manual_turn;
                            lx06_control_asr_reply(control_asr, XZ_MANUAL_TURN_TAG | g_manual_turn);
                            auxiliary_error = lx06_control_asr_feed(control_asr,0,NULL,0,capture_end_ms);
                            for (unsigned i = 0; i < audio->lead_used && !auxiliary_error; ++i) {
                                unsigned frame = (audio->lead_next + XZ_MANUAL_LEAD_FRAMES - audio->lead_used + i)
                                    % XZ_MANUAL_LEAD_FRAMES;
                                auxiliary_error = lx06_control_asr_feed(control_asr,1,audio->lead[frame],
                                    sizeof(audio->lead[frame]),capture_end_ms);
                            }
                            emit(&timeline, "MANUAL_CUE_SEGMENT", "gap_ms=%u lead_frames=%u",
                                 g_manual_quiet_ms, audio->lead_used);
                        }
                        memcpy(audio->lead[audio->lead_next], processed_pcm, sizeof(processed_pcm));
                        audio->lead_next = (audio->lead_next + 1) % XZ_MANUAL_LEAD_FRAMES;
                        if (audio->lead_used < XZ_MANUAL_LEAD_FRAMES) ++audio->lead_used;
                    }
                    if (control_asr && auxiliary_active &&
                        (auxiliary_error || lx06_control_asr_feed(control_asr,1,processed_pcm,sizeof(processed_pcm),capture_end_ms))) {
                        if (g_keyword_mode) {exit_status=16;break;}
                        lx06_control_asr_close(control_asr);
                        control_asr = NULL;
                        if (human_barge) emit(&timeline, "HUMAN_BARGE_UNAVAILABLE", "fallback=protected_half_duplex");
                        if (*g_manual_end_word) emit(&timeline, "MANUAL_END_WORD_UNAVAILABLE", "fallback=silence");
                        if (g_manual_audio && send_held_audio(&ws, g_manual_audio->next)) {exit_status=12;break;}
                        free(g_manual_audio);
                        g_manual_audio = NULL;
                    }
                    if (home.info_entry || protected_audio || (!full_duplex && !g_phrase_uplink && (tts_active || playback_draining))) {
                        memset(processed_pcm, 0, sizeof(processed_pcm));
                        uplink_pcm = processed_pcm;
                    }
                    /* Boost only the cloud's normal listening uplink AFTER
                     * original AEC, VAD/control-word decisions and muting.
                     * Speech during playback keeps its original level, so
                     * this feature does not increase barge-in sensitivity. */
                    xz_input_gain_apply(&input_gain,processed_pcm,XZ_MIC_SAMPLES,
                        !(tts_active||player_active||playback_draining||
                          pending_playback_bytes||g_waiting||tail_protected));
                    /* The text query owns the cloud turn while the local microphone
                     * still listens for speech that can give it back to the user. */
                    if (task_poll.awaiting_until || (g_listen_pause_ms && !manual_listening)) {
                        mic_pending_bytes = 0;
                        continue;
                    }
                    int packet_length = xz_opus_encode(&codec, uplink_pcm,
                        XZ_MIC_SAMPLES, opus_packet, sizeof(opus_packet));
                    if (packet_length <= 0 ||
                        stage_manual_audio(&ws, opus_packet, (size_t)packet_length) != 0) {
                        emit(&timeline, "MIC_OPUS_SEND_ERROR", "frame=%llu",
                             (unsigned long long)(frames_sent + 1));
                        exit_status = 12;
                        break;
                    }
                    frames_sent++;

                    if (manual_listening) {
                        if (speech_like && g_manual_speech_frames)
                            last_activity = capture_end_ms;
                        if (finish_manual_turn(&ws, &timeline, &session, speech_like) != 0) {
                            exit_status = 12;
                            break;
                        }
                    }
                    emit(&timeline, "MIC_FRAME", "index=%llu bytes=%u opus_bytes=%d rms=%u tts=%d aec=%d muted=%d",
                         (unsigned long long)frames_sent, (unsigned)sizeof(mic_pending),
                         packet_length, rms, tts_active, local_aec_enabled,
                         tail_protected || protected_audio ||
                         (!full_duplex && !g_phrase_uplink && (tts_active || playback_draining)));
                    mic_pending_bytes = 0;
                }
            } else if (got == 0 && !is_fifo) {
                mic_eof = 1;
                if (mic_pending_bytes && !partial_reported) {
                    emit(&timeline, "MIC_PARTIAL_FRAME_DROPPED", "bytes=%zu", mic_pending_bytes);
                    partial_reported = 1;
                }
                emit(&timeline, "MIC_EOF", "frames=%llu", (unsigned long long)frames_sent);
            } else if (got == 0 && is_fifo) {
                sleep_ms(20);
            } else if (got < 0 && errno != EAGAIN && errno != EWOULDBLOCK && errno != EINTR) {
                emit(&timeline, "MIC_READ_ERROR", "errno=%d", errno);
                exit_status = 13;
                break;
            }
        }

        /* The continuous microphone and network keepalives are not user
         * activity. A long queued reply keeps its listening timeout paused
         * until the actual player has drained. A stalled TTS stream still
         * expires because only decoded audio refreshes the timestamp. */
        if (finished || g_stop_requested) break;
        if (goodbye.pending || goodbye.sent_ms) {
            xz_local_info_cancel(&home);
            xz_home_mcp_cancel_ack(&home);
        }
        if (player_active) observe_home_ack_start(&home, &player, &timeline);
        if (tts_active && player_active && !playback_draining && !pending_playback_bytes &&
            !g_discard_reply_tail && !goodbye.pending && !goodbye.sent_ms &&
            !xz_home_mcp_query_turn(&home) && !home.ack_drained && ((home.ack_wait_until && home.ack_wait_turn == home.home_turn) ||
                                  (home.home_turn && home.action_turn == home.home_turn)) &&
            home.ack_sentence_turn == home.home_turn && home.ack_sentence_pcm &&
            !home.ack_sentence_sealed && home.ack_pcm_at &&
            monotonic_ms() - home.ack_pcm_at >= 300 && !xz_player_queued(&player) &&
            !xz_player_finish(&player)) {
            /* Some gateways wait for the tool result before closing TTS. */
            home.ack_sentence_sealed = 1;
            emit(&timeline, "HOME_MCP_ACK_DRAINING", "boundary=pcm_gap");
        }
        int home_pending = home.pid != 0, home_fallback = home.ack_fallback;
        unsigned home_starts = home.worker_starts, home_results = home.results_sent;
        now = monotonic_ms();
        if (!(home.from_voice && !strcmp(home.action, "native")) &&
            (tts_active || player_active || playback_draining || pending_playback_bytes) &&
            xz_home_mcp_ack_audio_expired(&home, now)) {
            emit(&timeline, "HOME_MCP_ACK_AUDIO_TIMEOUT", "pcm=%d", home.ack_sentence_pcm);
            g_discard_reply_tail = 1;
            pending_playback_bytes = 0;
            abort_player(&player, &player_ready);
            tts_active = player_active = playback_draining = pending_barge = 0;
            playback_tail_until_ms = 0;
            xz_barge_gate_reset(&barge_gate);
            if (session.state == XZ_SPEAKING) (void)xz_session_abort(&session);
        }
        if (xz_home_mcp_poll(&home, &ws, session.session_id, now) < 0) {
            exit_status = 11;
            break;
        }
        if (home.catalog_pages != last_pages) {
            last_pages = home.catalog_pages;
            char log[144];
            snprintf(log, sizeof log,"MCP 目录已返回 %u 页，搜索工具所在页 %u，待取下一页 %d",
                     last_pages, home.news_page, home.more_pages);
            xz_user_log("信息",log);
        }
        int info = xz_local_info_poll(&home, &ws, session.session_id, now);
        if (info == 1) {
            if (!home.info_local_voice) xz_user_log("信息","请小智读取本轮新闻结果");
            emit(&timeline, "LOCAL_INFO_VOICE_REQUEST", "source=%s", home.info_selected->tool);
        }
        if (info < 0) {
            xz_user_log("错误", "小智没有完成本机查询结果的播报");
            last_activity = now;
            g_waiting = 0;
            if (session.state == XZ_WAIT_RESPONSE) session.state = XZ_LISTENING;
            if (resume_after_reply(&ws, &session, &timeline, &tts_active, &echo_until_ms,
                                   g_listen_mode, &goodbye)) { exit_status = 14; break; }
        }
        if (home.music_notice[0]) {
            abort_player(&player, &player_ready);
            tts_active = player_active = playback_draining = pending_barge = 0;
            if (session.state == XZ_SPEAKING) (void)xz_session_abort(&session);
            if (session.state == XZ_WAIT_RESPONSE) session.state = XZ_LISTENING;
            int spoken = playback_enabled
                ? receive_music_notice(&ws, &session, &timeline, &codec, mic_fd,
                                       &home, message, decoded_pcm, spoken_text) : 0;
            mic_pending_bytes = 0;
            last_activity = monotonic_ms();
            if (spoken == 1) {
                xz_talk_log(g_talk, "xiaozhi", spoken_text);
                xz_user_log("回复", spoken_text);
                music_reply_started = 1;
            } else {
                pending_playback_bytes = 0;
                if (home.music_handoff) home.music_handoff = XZ_MUSIC_HANDOFF_READY;
                if (spoken < 0 || (!home.music_handoff &&
                    send_listen_start(&ws, &timeline, session.session_id))) {
                    exit_status = 11;
                    break;
                }
            }
            home.music_notice[0] = '\0';
            home.music_notice_uses_tool = 0;
            home.music_notice_after_progress = 0;
            home.music_progress[0] = 0;
        }
        resolve_music_feedback(&home, &timeline, tts_active, spoken_text, sizeof(spoken_text), now);
        if (home_starts != home.worker_starts)
            emit(&timeline, "HOME_MCP_WORKER_STARTED", "turn=%llu", (unsigned long long)home.action_turn);
        if (!home_fallback && home.ack_fallback)
            emit(&timeline, "HOME_MCP_ACK_UNAVAILABLE", "original_request_retained=1");
        if (home_pending && !home.pid)
            emit(&timeline, "HOME_MCP_ACTION_RESULT", "accepted=%d adapter_code=%d action=%s",
                 home.accepted, home.adapter_code, home.action);
        if (home_results != home.results_sent)
            emit(&timeline, "HOME_MCP_RESULT_SENT", "turn=%llu", (unsigned long long)home.action_turn);
        if (home.info_entry || player_active || playback_draining) last_activity = monotonic_ms();
        now = monotonic_ms();
        int task_active = 0;
        if (task_enabled && first_response_allowed) {
            xz_task_poll_refresh(&task_poll, task_session_dir, now);
            if (task_poll.awaiting_until && now >= task_poll.awaiting_until &&
                cancel_task_query(&ws, &timeline, session.session_id, &task_poll,
                                  "MCP_TASK_QUERY_TIMEOUT") != 0) {
                exit_status = 12;
                break;
            }
            xz_task *next_task = xz_task_poll_next(&task_poll, task_query, now, &task_active);
            if (next_task && !g_waiting && !tts_active && !player_active &&
                !playback_draining && !pending_playback_bytes && now >= playback_tail_until_ms &&
                !goodbye.pending && !goodbye.sent_ms && !g_manual_speech_frames &&
                task_quiet_since && now - task_quiet_since >= XZ_TASK_QUIET_MS &&
                latest_task_mic && now - latest_task_mic <= 240 &&
                now - last_activity >= XZ_TASK_QUIET_MS) {
                if (send_task_query(&ws, &timeline, session.session_id, &task_poll, next_task, task_query, now) != 0) {
                    exit_status = 12;
                    break;
                }
                task_quiet_since = 0;
            }
        }
        if (idle_timeout_ms && !task_active && now - last_activity > idle_timeout_ms) {
            emit(&timeline, "IDLE_TIMEOUT", "timeout_ms=%llu",
                 (unsigned long long)idle_timeout_ms);
            break;
        }
        if ((keepalive_minutes || task_active) && now >= next_ping) {
            if (xz_ws_send_control(&ws, 9, NULL, 0) != 0) {
                emit(&timeline, "WS_KEEPALIVE_ERROR", "");
                exit_status = 10;
                break;
            }
            next_ping = now + XZ_KEEPALIVE_INTERVAL_MS;
        }
        if (player_active) {
            int exit_code = -1;
            int player_done = xz_player_poll(&player, &exit_code);
            if (player_done == 1) {
                if (!exit_code) observe_home_ack_start(&home, &player, &timeline);
                if (home.info_latched && home.info_audio && !home.info_local_voice) {
                    char log[144];
                    snprintf(log,sizeof log,"小智新闻播放结束，写入 %zu 字节，退出码 %d",xz_player_pcm_written_total(&player),exit_code);
                    xz_user_log(exit_code?"错误":"信息",log);
                }
                emit(&timeline, "PLAYBACK_EXIT", "exit=%d", exit_code);
                if (exit_code != 0) emit(&timeline, "PLAYBACK_ERROR", "exit=%d", exit_code);
                xz_player_destroy(&player);
                player_ready = 0;
                player_active = 0;
                if (exit_code != 0) {
                    /* A failed ALSA child cannot consume later packets. End
                     * this session instead of spawning another failing player
                     * for every packet in the same cloud reply. */
                    pending_playback_bytes = 0;
                    exit_status = 15;
                    break;
                }
                if ((home.ack_sentence_sealed || playback_draining) && !home.ack_pcm_deferred) {
                    if (!home.ack_fallback && !g_discard_reply_tail && !goodbye.pending && !goodbye.sent_ms &&
                        home.ack_sentence_pcm && (home.ack_at || home.ack_boundary_at)) {
                        home.ack_drained = 1;
                        emit(&timeline, "HOME_MCP_ACK_PLAYED", "");
                    }
                    home.ack_sentence_turn = 0;
                    home.ack_sentence_pcm = home.ack_pcm_pending = 0;
                    home.ack_pcm_at = 0;
                }
                home.ack_sentence_sealed = 0;
                if (playback_draining) {
                    unsigned tail_ms = (unsigned)env_long("XZ_PLAYBACK_TAIL_MUTE_MS", 500, 0, 5000);
                    playback_tail_until_ms = monotonic_ms() + tail_ms;
                    emit(&timeline,"PLAYBACK_TAIL_START","duration_ms=%u",tail_ms);
                }
            }
        }
        if (pending_playback_bytes && !player_active && !music_feedback.holding) {
            if (start_player(&player, &player_ready, aplay, alsa_device, output_rate, playback_echo) != 0 ||
                xz_player_write(&player, pending_playback, pending_playback_bytes) != 0) {
                emit(&timeline, "PLAYBACK_PENDING_ERROR", ""); exit_status=15; break;
            }
            emit(&timeline, "PLAYBACK_PENDING_FLUSH", "bytes=%zu", pending_playback_bytes);
            pending_playback_bytes=0;
            if (home.ack_pcm_deferred) {
                home.ack_pcm_deferred = 0;
                home.ack_pcm_pending = 1;
            }
            player_active=1;
            playback_draining=!tts_active;
            if (playback_draining) (void)xz_player_finish(&player);
        }
        if (playback_draining && !player_active &&
            monotonic_ms() >= playback_tail_until_ms) {
            playback_draining = 0;
            emit(&timeline,"PLAYBACK_TAIL_END","");
            if (resume_after_reply(&ws, &session, &timeline, &tts_active,
                                   &echo_until_ms, g_listen_mode, &goodbye) != 0) {
                exit_status = 14;
                break;
            }
        }
        /* If the goodbye phrase was heard but the server sent no reply at all,
         * end the session with the protocol goodbye ourselves. */
        if (goodbye.pending && !tts_active && !player_active && !playback_draining &&
            monotonic_ms() - goodbye.seen_ms >=
                (uint64_t)env_long("XZ_GOODBYE_WAIT_MS", 5000, 0, 30000)) {
            if (send_goodbye(&ws, &session, &timeline, &goodbye) != 0) {
                exit_status = 14;
                break;
            }
        }
        /* If the server neither answered the goodbye nor closed the socket,
         * close locally after a bounded wait: the phrase always ends the
         * session even against an unresponsive peer. */
        if (goodbye.sent_ms &&
            monotonic_ms() - goodbye.sent_ms >=
                (uint64_t)env_long("XZ_GOODBYE_CLOSE_MS", 5000, 500, 30000)) {
            emit(&timeline, "GOODBYE_LOCAL_CLOSE", "wait_ms=%llu",
                 (unsigned long long)((uint64_t)env_long("XZ_GOODBYE_CLOSE_MS", 5000, 500, 30000)));
            break;
        }
    }

    discard_music_feedback();
    if (listen_first)
        emit(&timeline, "FIRST_USER_AUDIO_SUMMARY", "speech=%d music_ref_packets=%u",
             heard_first_speech, first_music.received);
    close_first_music_reference(&first_music);
    xz_home_mcp_close(&home);
    if (!g_stop_requested && pending_playback_bytes && !tts_active && exit_status == 0) {
        finish_player(&player, &player_ready, &timeline,
                      (unsigned)env_long("XZ_PLAYBACK_DRAIN_MS", 5000, 100, 30000));
        if (pending_playback_bytes &&
            start_player(&player, &player_ready, aplay, alsa_device, output_rate, playback_echo)==0 &&
            xz_player_write(&player, pending_playback, pending_playback_bytes)==0) {
            pending_playback_bytes=0;
            player_active=1;
        }
    }
    if (!g_stop_requested && player_active && !tts_active && exit_status == 0)
        finish_player(&player, &player_ready, &timeline,
                      (unsigned)env_long("XZ_PLAYBACK_DRAIN_MS", 5000, 100, 30000));
    else if (player_ready) abort_player(&player, &player_ready);
    if (human_barge) {
        pthread_mutex_destroy(&human_echo.lock);
        free(human_barge);
    }
    xz_task_session_close(task_session_dir);
    (void)lx06_dialog_light(LX06_LIGHT_END);
    emit(&timeline, "SESSION_SUMMARY", "mic_frames=%llu tts_frames=%llu status=%d",
         (unsigned long long)frames_sent, (unsigned long long)audio_rx_frames, exit_status);

    close(mic_fd);
    lx06_control_asr_close(control_asr);
    free(g_manual_audio);
    xz_aec_destroy(&aec);
    xz_opus_codec_destroy(&codec);
    xz_ws_close(&ws);
    if (timeline_stream != stdout && timeline_stream != stderr) fclose(timeline_stream);
    return exit_status;
}
