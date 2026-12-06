#define _GNU_SOURCE
#include <errno.h>
#include <limits.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <unistd.h>
#include "openwakeword/openwakeword.h"
#include "wake_forensics.h"
#include "../xiaoai/wake-capture-frame.h"
#ifdef LX06_OWW_ROM_ONLY
#include "../xiaoai/wake-log.h"
#define OWW_HISTORY_SCORES
#endif

enum { SAMPLE_RATE = 16000, BLOCK_SAMPLES = 320, HISTORY = 70 * BLOCK_SAMPLES };
static int16_t history[HISTORY];
static uint64_t p05_stream_end;

static void epoch_hex(const unsigned char bytes[16], char output[33])
{
    static const char digits[] = "0123456789abcdef";
    for (unsigned i = 0; i < 16; ++i) {
        output[2*i] = digits[bytes[i] >> 4];
        output[2*i+1] = digits[bytes[i] & 15];
    }
    output[32] = 0;
}

#include "wake-paired-input.inc"

#ifdef OWW_HISTORY_SCORES
#include "openwakeword-history.inc"
#endif

static void oww_publish(const struct pair_ticket *ticket, const char *label, float score,
                        unsigned samples, int end_ms)
{
    pair_publish(ticket, label, score);
#ifdef OWW_HISTORY_SCORES
    oww_log_match(label, score, samples, (uint64_t)end_ms * (SAMPLE_RATE / 1000));
#else
    (void)samples;
    (void)end_ms;
#endif
}

static void p05_ring_push(const int16_t *block)
{
    memcpy(history + p05_stream_end % HISTORY, block, BLOCK_SAMPLES * sizeof(*block));
    p05_stream_end += BLOCK_SAMPLES;
}

static int prepare_recent(struct pair_ticket *ticket, int samples, int end_ms)
{
    uint64_t end = (uint64_t)end_ms * (SAMPLE_RATE / 1000);
    if (end < (unsigned)samples || end > p05_stream_end ||
        p05_stream_end - end + (unsigned)samples > HISTORY) return 0;
    unsigned from = (end - samples) % HISTORY;
    int16_t *clip = malloc((size_t)samples * sizeof(*clip));
    if (!clip) return 0;
    unsigned first = HISTORY - from;
    if (first > (unsigned)samples) first = samples;
    memcpy(clip, history + from, first * sizeof(*clip));
    memcpy(clip + first, history, ((unsigned)samples - first) * sizeof(*clip));
    int ok = pair_prepare(ticket, clip, samples, end_ms);
    free(clip);
    return ok;
}

static void pair_retry_finish(void)
{
    int samples = pair_retry.samples;
    pair_retry.samples = 0;
    struct pair_ticket ticket = {0};
    if (!prepare_recent(&ticket, samples, pair_retry.end_ms)) return;
    int lease = pair_ticket_lease(&ticket);
    if (lease < 0) return;
    oww_publish(&ticket, pair_retry.word, pair_retry.score, (unsigned)samples, pair_retry.end_ms);
    close(lease);
}

static void oww_emit(const char *label, float score, int samples, int end_ms)
{
#ifdef OWW_HISTORY_SCORES
    oww_log_capture_pending(label);
#endif
    struct pair_ticket ticket = {0};
    if (prepare_recent(&ticket, samples, end_ms)) {
        int lease = pair_ticket_lease(&ticket);
        if (lease < 0) return;
        oww_publish(&ticket, label, score, (unsigned)samples, end_ms);
        close(lease);
    } else if (ticket.wait_for_tail && paired->next <= UINT64_MAX - 2 * BLOCK_SAMPLES) {
        pair_retry.samples = samples;
        pair_retry.end_ms = end_ms;
        pair_retry.through = paired->next + 2 * BLOCK_SAMPLES;
        pair_retry.expires = pair_now_ms() + 120;
        pair_retry.score = score;
        snprintf(pair_retry.word, sizeof(pair_retry.word), "%s", label);
    }
}

#if (defined(LX06_OWW_NEAR_SWITCH) && defined(OWW_NIHAO)) || defined(LX06_OWW_EXTRA)
#define OWW_DIRECT_RETRY 1
/* The stock model provides word identity. Use the two authenticated
 * clocks to obtain a contiguous native capture ticket for the same idle epoch. */
static const char *oww_capture_ticket(struct pair_ticket *ticket, unsigned samples)
{
    enum { FRESH_MS = 600, MAX_SKEW_MS = 420 };
    unsigned blocks = samples/BLOCK_SAMPLES;
    if (!paired->have_stock || paired->stock_next - paired->stock_base < samples)
        return "stock_history";
    if (paired->count < blocks) return "physical_history";
    uint64_t now = pair_now_ms();
    uint64_t stock_end = paired->stock_next;
    uint64_t stock_first = stock_end - samples;
    uint64_t stock_stamp = paired->stock_stamp[(stock_end/160-1)%PAIR_STOCK_STAMPS];
    if (!stock_stamp || stock_stamp > now || now-stock_stamp >= FRESH_MS)
        return "stock_clock";
    if (stock_first < paired->stock_floor) return "stock_epoch_floor";
    unsigned block = paired->count-1;
    while (block >= blocks && paired->stamp[(paired->start+block-1)%PAIR_BLOCKS] >= stock_stamp)
        --block;
    uint64_t stamp = paired->stamp[(paired->start+block)%PAIR_BLOCKS];
    uint64_t end = paired->first + (uint64_t)(block+1)*BLOCK_SAMPLES;
    uint64_t first = end - samples;
    if (!stamp || stamp > now || now-stamp >= FRESH_MS) return "physical_clock";
    if (!pair_times_ok(stamp,stock_stamp,MAX_SKEW_MS)) return "clock_skew";
    if (first < paired->last_claim) return "already_claimed";
    memcpy(ticket->stock,paired->stock,sizeof(ticket->stock));
    memcpy(ticket->physical,paired->physical,sizeof(ticket->physical));
    memcpy(ticket->idle,paired->idle,sizeof(ticket->idle));
    ticket->stock_first=stock_first;
    ticket->stock_end=stock_end;
    ticket->first=first;
    ticket->end=end;
    ticket->stamp=stamp;
    return NULL;
}

enum { OWW_DIRECT_RETRY_MS = 160 };
static struct {
    uint64_t expires, through;
    unsigned samples;
    int end_ms;
    unsigned char stock[16], physical[16], idle[16];
    const char *label;
    const char *problem;
    float score;
} oww_direct_retry;

static int oww_publish_direct(const struct pair_ticket *ticket, const char *label, float score,
                              unsigned samples, int end_ms)
{
    int lease=pair_ticket_lease(ticket);
    if (lease<0) return 0;
    fprintf(stderr,"OWW_DIRECT label=%s lane=primary\n",label);
    oww_publish(ticket,label,score,samples,end_ms);
    close(lease);
    return 1;
}

static void oww_direct_retry_check(void)
{
    if (!oww_direct_retry.expires) return;
    const char *label = oww_direct_retry.label;
    const int changed=!paired->have_stock || memcmp(oww_direct_retry.stock, paired->stock, 16) ||
        memcmp(oww_direct_retry.physical, paired->physical, 16) ||
        memcmp(oww_direct_retry.idle, paired->idle, 16);
    if (changed || pair_now_ms() > oww_direct_retry.expires || p05_stream_end > oww_direct_retry.through) {
        fprintf(stderr,"OWW_DIRECT_REJECT label=%s reason=capture_retry_expired detail=%s\n",
                label,changed ? "epoch_changed" : oww_direct_retry.problem);
        oww_direct_retry.expires=0;
        return;
    }
    struct pair_ticket ticket={0};
    const char *problem=oww_capture_ticket(&ticket,oww_direct_retry.samples);
    if (problem) {
        oww_direct_retry.problem=problem;
        return;
    }
    if (oww_publish_direct(&ticket,label,oww_direct_retry.score,
                           oww_direct_retry.samples,oww_direct_retry.end_ms)) {
        fprintf(stderr,"OWW_DIRECT_RECOVERED label=%s\n",label);
        oww_direct_retry.expires=0;
    } else oww_direct_retry.problem="idle_lease";
}

static int oww_emit_capture(const char *label, float score, int samples, int end_ms)
{
#ifdef OWW_HISTORY_SCORES
    oww_log_capture_pending(label);
#endif
    struct pair_ticket ticket={0};
#ifdef LX06_OWW_DIRECT_WAVE_DIAGNOSTICS
    struct pair_ticket reference={0};
    int matched=prepare_recent(&reference,samples,end_ms);
    fprintf(stderr,"OWW_WAVE label=%s matched=%d\n",label,matched);
#endif
    const char *problem=oww_capture_ticket(&ticket,(unsigned)samples);
    if (!problem &&
        oww_publish_direct(&ticket,label,score,(unsigned)samples,end_ms)) {
        oww_direct_retry.expires=0;
        return 1;
    }
    if (oww_direct_retry.expires) return 0;
    if (!paired->have_stock || !paired->count) {
        fprintf(stderr,"OWW_DIRECT_REJECT label=%s reason=capture detail=%s\n",
                label,problem ? problem : "idle_lease");
        return 0;
    }
    oww_direct_retry.expires=pair_now_ms()+OWW_DIRECT_RETRY_MS;
    oww_direct_retry.through=p05_stream_end+OWW_DIRECT_RETRY_MS*(SAMPLE_RATE/1000);
    oww_direct_retry.label=label;
    oww_direct_retry.problem=problem ? problem : "idle_lease";
    oww_direct_retry.samples=(unsigned)samples;
    oww_direct_retry.end_ms=end_ms;
    oww_direct_retry.score=score;
    memcpy(oww_direct_retry.stock,paired->stock,16);
    memcpy(oww_direct_retry.physical,paired->physical,16);
    memcpy(oww_direct_retry.idle,paired->idle,16);
    fprintf(stderr,"OWW_DIRECT_RETRY label=%s detail=%s\n",label,oww_direct_retry.problem);
    return 1;
}

#endif

#include "openwakeword-paired.inc"

int main(int argc, char **argv)
{
    if (argc == 2 && !strcmp(argv[1], "--available-memory")) {
        printf("%d\n", oww_memory_available());
        return 0;
    }
    if (argc == 2 && !strcmp(argv[1], "--enabled"))
        return oww_is_enabled() ? 0 : 1;
    if (argc != 1) return 2;
    (void)setpriority(PRIO_PROCESS, 0, 5);
    return oww_detect_paired(0);
}
