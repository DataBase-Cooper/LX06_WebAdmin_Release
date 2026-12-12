#ifndef LX06_OPENWAKEWORD_H
#define LX06_OPENWAKEWORD_H

#include <stdint.h>

/* A five-word guarded build exposes the near-word setting for every row. */
#if defined(OWW_NIHAO) && defined(LX06_OWW_EXTRA) && defined(LX06_OWW_EXTRA_VERIFIERS) && !defined(LX06_OWW_NEAR_SWITCH)
#define LX06_OWW_NEAR_SWITCH 1
#endif

#if defined(LX06_OWW_TWO_CHINESE) && !(defined(OWW_NIHAO) && defined(LX06_OWW_EXTRA) && defined(LX06_OWW_EXTENDED))
#error "The two-word catalogue preserves the established Chinese model slots"
#endif

enum { OWW_HOP = 1280, OWW_CORE_MODELS = 4,
#ifdef LX06_OWW_EXTRA
       OWW_HEY_GROK = 4, OWW_HAIBAO = 5, OWW_ORIGINAL_EXTRA_END = 6,
#ifdef LX06_OWW_EXTENDED
       OWW_ADDITIONAL_FIRST = 6, OWW_RETIRED_SLOT_6 = 6, OWW_HEY_TARS = 7, OWW_RETIRED_SLOT_8 = 8,
       OWW_NIHAO_GUANJIA = 9, OWW_HEY_NOVA = 10, OWW_MODELS = 11
#else
       OWW_MODELS = OWW_ORIGINAL_EXTRA_END
#endif
#else
       OWW_MODELS = OWW_CORE_MODELS
#endif
};
#define OWW_DIRECTORY "/tmp/lx06-openwakeword"
#define OWW_ENABLE_FILE OWW_DIRECTORY "/enabled"
#define OWW_MANAGED_FILE OWW_DIRECTORY "/managed"
#ifndef OWW_WEIGHTS_FILE
#ifdef LX06_OWW_NIHAO_TRIAL
#define OWW_WEIGHTS_FILE OWW_DIRECTORY "/weights-nihao.bin"
#elif defined(LX06_OWW_ROM_ONLY)
#define OWW_WEIGHTS_FILE "/usr/lib/lx06/wakeword/weights.bin"
#else
#define OWW_WEIGHTS_FILE OWW_DIRECTORY "/weights.bin"
#endif
#endif
#ifndef OWW_EXTRA_WEIGHTS_FILE
#define OWW_EXTRA_WEIGHTS_FILE "/usr/lib/lx06/wakeword/extra-weights.bin"
#endif
#ifndef OWW_ADDITIONAL_WEIGHTS_FILE
#define OWW_ADDITIONAL_WEIGHTS_FILE "/usr/lib/lx06/wakeword/additional-weights.bin"
#endif
#define OWW_THRESHOLD 0.60f

#include <unistd.h>

static inline int oww_is_enabled(void)
{
#ifdef LX06_OWW_ROM_ONLY
    return 1;
#else
    return access(OWW_ENABLE_FILE, R_OK) == 0;
#endif
}

static inline const char *oww_label(unsigned model)
{
    static const char *const names[OWW_MODELS] = {
#ifdef OWW_NIHAO
        "nihao_xiaozhi",
#else
        "alexa",
#endif
        "hey_jarvis", "hey_mycroft", "hey_rhasspy"
#ifdef LX06_OWW_EXTRA
#ifdef LX06_OWW_EXTENDED
        , "", "haibao_haibao"
#else
        , "hey_grok", "haibao_haibao"
#endif
#ifdef LX06_OWW_EXTENDED
        , "", "hey_tars", "", "nihao_guanjia", "hey_nova"
#endif
#endif
    };
    return model < OWW_MODELS ? names[model] : "";
}

static inline int oww_model_active(unsigned model)
{
#if defined(LX06_OWW_TWO_CHINESE)
    return model == 0 || model == OWW_NIHAO_GUANJIA;
#elif defined(LX06_OWW_EXTENDED)
    return model<OWW_MODELS && model!=2 && model!=3 && model!=OWW_HEY_GROK && model!=OWW_RETIRED_SLOT_6 && model!=OWW_RETIRED_SLOT_8;
#elif defined(LX06_OWW_EXTRA)
    return model<OWW_MODELS && model!=3;
#else
    return model<OWW_MODELS;
#endif
}

static inline int oww_additional_model(unsigned model)
{
#ifdef LX06_OWW_EXTENDED
    return model>=OWW_ADDITIONAL_FIRST && oww_model_active(model);
#else
    (void)model;
    return 0;
#endif
}

static inline int oww_phrase_supported(unsigned model)
{
    if (!oww_model_active(model) || oww_additional_model(model)) return 0;
#if defined(LX06_OWW_EXTRA) && defined(LX06_OWW_EXTRA_VERIFIERS)
    if (model>=OWW_CORE_MODELS) return 1;
#endif
#if defined(LX06_OWW_NEAR_SWITCH) && defined(OWW_NIHAO)
    return model<OWW_CORE_MODELS;
#else
    return 0;
#endif
}

static inline int oww_near_supported(unsigned model)
{
    return oww_phrase_supported(model) || oww_additional_model(model);
}

static inline float oww_threshold(unsigned model)
{
#ifdef LX06_OWW_EXTRA
    if (model>=OWW_CORE_MODELS) return OWW_THRESHOLD;
#endif
#if defined(OWW_NIHAO) && defined(LX06_OWW_ROM_ONLY) && !defined(LX06_OWW_NIHAO_TRIAL)
    (void)model;
    return OWW_THRESHOLD;
#elif defined(OWW_NIHAO)
    if (model==0) return OWW_THRESHOLD;
#else
    (void)model;
#endif
    return OWW_THRESHOLD;
}

struct openwakeword;
#ifdef OWW_NIHAO_SHADOW
float oww_nihao_shadow_score(const struct openwakeword *s);
#endif
struct openwakeword *oww_load(const char *file);
void oww_close(struct openwakeword *state);
void oww_reset(struct openwakeword *state);
#ifdef LX06_OWW_EXTENDED
int oww_additional_match(const struct openwakeword *state,unsigned word);
#ifdef LX06_OWW_TWO_WORD_SEPARATION
struct oww_word_evidence {
    float guanjia_original;
    float guanjia_phrase;
    float guanjia_prefix;
    float xiaozhi_phrase;
    float xiaozhi_contrast;
#ifdef LX06_OWW_SUFFIX_GATE
    float suffix[2];
#ifdef LX06_OWW_ALIGNED_WORDS
    int8_t aligned[96];
#endif
#ifdef LX06_OWW_TEMPORAL_PREFIX
    float nihao_prefix;
#endif
#endif
};
void oww_read_word_evidence(const struct openwakeword *state,
                           struct oww_word_evidence *evidence);
#ifdef LX06_OWW_JOINT_PHRASE_HEAD
void oww_joint_phrase_scores(const struct openwakeword *state, float scores[2]);
#endif
#endif
#endif
void oww_predict_mask(struct openwakeword *state, const int16_t input[OWW_HOP],
                      unsigned mask, float result[OWW_MODELS]);
void oww_predict(struct openwakeword *state, const int16_t input[OWW_HOP],
                 float result[OWW_MODELS]);
#if (defined(LX06_OWW_NEAR_SWITCH) && defined(OWW_NIHAO)) || defined(LX06_OWW_EXTRA_VERIFIERS)
float oww_phrase_margin(const struct openwakeword *state, unsigned word, int allow_near);
#ifdef LX06_OWW_ALIGNED_WORDS
enum { OWW_ALIGNMENT_FRAMES=28 };
int oww_alignment_accept(const int8_t frames[][96],unsigned count,unsigned age,unsigned word);
#ifdef LX06_OWW_JOINT_RESCUE
int oww_alignment_rescue(const int8_t frames[][96], unsigned count, unsigned label,
                         float against_other_word, float against_ordinary_speech);
void oww_alignment_gaps_fast(const int8_t frames[][96], unsigned count, unsigned label,
                             float *against_other_word, float *against_ordinary_speech);
#endif
#endif
#endif

#endif
