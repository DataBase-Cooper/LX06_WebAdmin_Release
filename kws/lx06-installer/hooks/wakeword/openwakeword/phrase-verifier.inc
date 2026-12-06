/* Linear classifiers over the existing embedding history. The relaxed
 * classifiers still distinguish whole phrases and different wake words. */
#if defined(LX06_OWW_NEAR_SWITCH) && defined(OWW_NIHAO)
#include "nihao-verifier-weights.inc"
#include "near-verifier-weights.inc"
#endif
#ifdef LX06_OWW_EXTRA_VERIFIERS
#include "extra-verifier-weights.inc"
#endif
#ifdef LX06_OWW_ROOM_VERIFIERS
#ifdef LX06_OWW_LONG_PHRASE
#ifdef LX06_OWW_HARD_PHRASE
#include "nihao-hard-weights.inc"
#else
#include "nihao-long-weights.inc"
#endif
#ifndef LX06_OWW_DIRECT_NIHAO_ONLY
#include "jarvis-long-weights.inc"
#endif
#else
#include "nihao-room-weights.inc"
#include "jarvis-room-weights.inc"
#endif
#endif

static float phrase_margin(const struct openwakeword *state, const float *weights, float bias)
{
    float margin=bias;
    for (unsigned group=0; group<FEATURE_ROWS/2; ++group) {
        const float *a=state->features+2*group*EMB;
        const float *b=a+EMB;
        const float *w=weights+group*EMB;
        for (unsigned i=0; i<EMB; ++i) margin+=w[i]*(a[i]+b[i])*.5f;
    }
    return margin;
}

#if defined(LX06_OWW_ROOM_VERIFIERS) && defined(LX06_OWW_LONG_PHRASE)
static float long_phrase_margin(const struct openwakeword *state, const float *weights, float bias)
{
    for (unsigned group=0; group<4; ++group) {
        const float *a=state->earlier_features+2*group*EMB;
        const float *b=a+EMB;
        const float *w=weights+group*EMB;
        for (unsigned i=0; i<EMB; ++i) bias+=w[i]*(a[i]+b[i])*.5f;
    }
    return phrase_margin(state,weights+4*EMB,bias);
}
#endif

float oww_phrase_margin(const struct openwakeword *state, unsigned word, int allow_near)
{
#ifdef LX06_OWW_EXTRA_VERIFIERS
    if (word==OWW_HEY_GROK)
        return allow_near ? phrase_margin(state,extra_grok_relaxed_weights,extra_grok_relaxed_bias)
                          : phrase_margin(state,extra_grok_strict_weights,extra_grok_strict_bias);
    if (word==OWW_HAIBAO)
#ifdef LX06_OWW_HAIBAO_RELAXED
        return allow_near ? 1.f
                          : phrase_margin(state,extra_haibao_strict_weights,extra_haibao_strict_bias);
#else
        return allow_near ? phrase_margin(state,extra_haibao_relaxed_weights,extra_haibao_relaxed_bias)
                          : phrase_margin(state,extra_haibao_strict_weights,extra_haibao_strict_bias);
#endif
#endif
#if defined(LX06_OWW_NEAR_SWITCH) && defined(OWW_NIHAO)
    if (word>=OWW_CORE_MODELS) return 1.f;
    float margin=word==0
        ? phrase_margin(state,nihao_full_phrase_weights,nihao_full_phrase_bias)-.35f
        : phrase_margin(state,near_relaxed_weights[word],near_relaxed_bias[word]);
    if (word==2) margin+=.70f;
#ifdef LX06_OWW_ROOM_VERIFIERS
    if (word==0)
#ifdef LX06_OWW_LONG_PHRASE
#ifdef LX06_OWW_HARD_MARGIN
        margin=fminf(margin,long_phrase_margin(state,nihao_long_weights,nihao_long_bias))-LX06_OWW_HARD_MARGIN;
#else
        margin=fminf(margin,long_phrase_margin(state,nihao_long_weights,nihao_long_bias));
#endif
#ifndef LX06_OWW_DIRECT_NIHAO_ONLY
    else if (word==1)
        margin=fminf(margin,long_phrase_margin(state,jarvis_long_weights,jarvis_long_bias));
#endif
#else
        margin=fminf(margin,phrase_margin(state,nihao_room_weights,nihao_room_bias));
    else if (word==1)
        margin=fminf(margin,phrase_margin(state,jarvis_full_phrase_weights,jarvis_full_phrase_bias));
#endif
#endif
    if (!allow_near && margin>=0.f)
        margin=phrase_margin(state,near_strict_weights[word],near_strict_bias[word]);
    return margin;
#else
    return 1.f;
#endif
}
