/* Wake history has no capture input or inference work of its own. */
enum {
    OWW_LOG_NEAR_POINTS = 50,
    OWW_LOG_GAP = 4 * OWW_HOP,
    OWW_LOG_TAIL = 2 * OWW_HOP,
};
static struct oww_log_event {
    uint64_t last, clip_end;
    unsigned count, matched;
    int16_t *clip;
    struct oww_log_score {
        unsigned score, reason;
    } models[OWW_MODELS];
    uint32_t matched_result;
} wake_event;
static int oww_log_thresholds[OWW_MODELS];

static void oww_log_copy_clip(const int16_t *head, unsigned first,
                              const int16_t *tail, unsigned count)
{
    int16_t *clip = realloc(wake_event.clip, count * sizeof(*clip));
    if (!clip) return;
    memcpy(clip, head, first * sizeof(*clip));
    memcpy(clip + first, tail, (count - first) * sizeof(*clip));
    wake_event.clip = clip;
    wake_event.count = count;
}

static void oww_log_copy_history(uint64_t end, unsigned count)
{
    unsigned from = (unsigned)((end - count) % HISTORY);
    unsigned first = HISTORY - from;
    if (first > count) first = count;
    oww_log_copy_clip(history + from, first, history, count);
}

/* Sample the original-length window when its tail reaches the ring. Later
 * scores can keep the event open long after the ring overwrites its onset. */
static void oww_log_snapshot(uint64_t now)
{
    if (!wake_event.clip_end || now < wake_event.clip_end) return;
    uint64_t end = wake_event.clip_end;
    wake_event.clip_end = 0;
    if (end < SAMPLE_RATE / 2 || now - end >= HISTORY) return;
    unsigned count = HISTORY - (unsigned)(now - end);
    if (count > end) count = (unsigned)end;
    if (count < SAMPLE_RATE / 2) return;
    oww_log_copy_history(end, count);
}

static void oww_log_finish(void)
{
    unsigned primary = OWW_MODELS;
    enum wake_log_word words[OWW_MODELS];
    for (unsigned i = 0; i < OWW_MODELS; ++i) {
        words[i] = wake_log_local_word(oww_label(i));
        if (words[i] && wake_event.models[i].score &&
            (primary == OWW_MODELS || wake_event.models[i].score > wake_event.models[primary].score))
            primary = i;
    }
    if (wake_event.matched) primary = wake_event.matched - 1;
    if (primary != OWW_MODELS) {
        struct wake_log_candidate alternatives[OWW_MODELS];
        uint32_t result = wake_event.matched_result;
        unsigned count = 0;
        for (unsigned i = 0; i < OWW_MODELS; ++i) {
            const struct oww_log_score *model = &wake_event.models[i];
            if (!words[i] || !model->score || (i == primary && wake_event.matched)) continue;
            uint32_t miss = wake_log_scored(model->score, oww_log_thresholds[i], 1);
            miss |= model->reason << WAKE_LOG_REASON_SHIFT;
            if (i == primary) result = miss;
            else alternatives[count++] = (struct wake_log_candidate){words[i], miss};
        }
        (void)wake_log_store_candidates(words[primary], 0, result, wake_event.clip,
                                        wake_event.count * sizeof(*wake_event.clip), NULL, 0,
                                        alternatives, count);
    }
    free(wake_event.clip);
    wake_event = (struct oww_log_event){0};
}

static void oww_log_reset(const int thresholds[OWW_MODELS])
{
    oww_log_finish();
    memcpy(oww_log_thresholds, thresholds, sizeof(oww_log_thresholds));
}

static void oww_log_observe(const float scores[OWW_MODELS], unsigned enabled)
{
    uint64_t now = p05_stream_end;
    if (wake_event.last && now - wake_event.last > OWW_LOG_GAP) oww_log_finish();
    oww_log_snapshot(now);
    for (unsigned i = 0; i < OWW_MODELS; ++i) {
        if (!(enabled & (1u << i))) continue;
        unsigned threshold = (unsigned)oww_log_thresholds[i];
        unsigned floor = threshold * 10 > OWW_LOG_NEAR_POINTS ?
                         threshold * 10 - OWW_LOG_NEAR_POINTS : 5;
        if (!(scores[i] * 1000 >= floor)) continue;
        if (!wake_event.last) wake_event.clip_end = now + OWW_LOG_TAIL;
        wake_event.last = now;
        struct oww_log_score *model = &wake_event.models[i];
        unsigned score = (unsigned)(scores[i] * 1000 + .5f);
        if (!model->reason) model->reason = WAKE_LOG_BELOW_THRESHOLD;
        if (score >= threshold * 10 && model->reason == WAKE_LOG_BELOW_THRESHOLD)
            model->reason = WAKE_LOG_CONFIRMATION;
        if (score > model->score) model->score = score;
    }
}

static void oww_log_reason(unsigned model, enum wake_log_reason reason)
{
    struct oww_log_score *score = &wake_event.models[model];
    if (score->score && score->reason < (unsigned)reason) score->reason = reason;
}

static void oww_log_capture_pending(const char *label)
{
    for (unsigned i = 0; i < OWW_MODELS; ++i) {
        if (!strcmp(label, oww_label(i))) {
            oww_log_reason(i, WAKE_LOG_CAPTURE);
            break;
        }
    }
}

static void oww_log_match(const char *label, float score, unsigned samples, uint64_t end)
{
    if (!wake_log_local_word(label)) return;
    for (unsigned i = 0; i < OWW_MODELS; ++i) {
        if (strcmp(label, oww_label(i))) continue;
        if (wake_event.matched) oww_log_finish();
        wake_event.matched = i + 1;
        wake_event.last = p05_stream_end;
        wake_event.clip_end = 0;
        wake_event.matched_result = wake_log_scored((unsigned)(score * 1000 + .5f),
                                                    oww_log_thresholds[i], 0);
        break;
    }
    /* Replay the scored primary PCM at the original decision boundary.
     * A delayed capture ticket may contain newer auxiliary samples. */
    wake_event.count = 0;
    if (end > p05_stream_end || p05_stream_end - end >= HISTORY) return;
    unsigned count = HISTORY - (unsigned)(p05_stream_end - end);
    if (count > end) count = (unsigned)end;
    if (count > samples) count = samples;
    if (count >= SAMPLE_RATE / 2) oww_log_copy_history(end, count);
}
