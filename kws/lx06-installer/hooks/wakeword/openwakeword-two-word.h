#ifndef LX06_OPENWAKEWORD_TWO_WORD_H
#define LX06_OPENWAKEWORD_TWO_WORD_H

struct oww_word_frame {
    float xiaozhi, guanjia;
    struct oww_word_evidence evidence;
#ifdef LX06_OWW_JOINT_PHRASE_HEAD
    float joint[2];
#endif
};

struct oww_word_choice {
    float guanjia_peak;
    int xiaozhi_confirmed, guanjia_confirmed, xiaozhi_alternate;
};

/* Evaluate the current 80 ms frame and up to two preceding frames together.
 * Conflicting evidence suppresses a route. It never transfers the request to
 * the other controller. Keep this window within the current capture epoch. */
static inline struct oww_word_choice
oww_two_word_choice(const struct oww_word_frame frames[3],unsigned count,
                    float guanjia_gate,float xiaozhi_gate,int near,int near_xiaozhi)
{
    float high=0.f, support=0.f, original=0.f;
    float guanjia_phrase=-100.f, guanjia_prefix=-100.f;
    float xiaozhi_peak=0.f, xiaozhi_phrase=-100.f, xiaozhi_contrast=-100.f;
    int rival=0;
    unsigned consecutive=0;
#ifdef LX06_OWW_SUFFIX_GATE
    unsigned suffix_strong[2]={0}, suffix_agree[2]={0}, xiaozhi_complete=0;
#endif
    for (unsigned i=0;i<count;++i) {
        const struct oww_word_frame *f=frames+i;
        if (f->guanjia>high) {
            support=high;
            high=f->guanjia;
        } else if (f->guanjia>support) {
            support=f->guanjia;
        }
        if (f->guanjia>=guanjia_gate && consecutive==i) ++consecutive;
        if (f->evidence.guanjia_original>original) original=f->evidence.guanjia_original;
        if (f->evidence.guanjia_phrase>guanjia_phrase) guanjia_phrase=f->evidence.guanjia_phrase;
        if (f->evidence.guanjia_prefix>guanjia_prefix) guanjia_prefix=f->evidence.guanjia_prefix;
        if (f->xiaozhi>xiaozhi_peak) xiaozhi_peak=f->xiaozhi;
        if (f->evidence.xiaozhi_phrase>xiaozhi_phrase) xiaozhi_phrase=f->evidence.xiaozhi_phrase;
        if (f->evidence.xiaozhi_contrast>xiaozhi_contrast) xiaozhi_contrast=f->evidence.xiaozhi_contrast;
#ifdef LX06_OWW_SUFFIX_GATE
        if (f->xiaozhi>=xiaozhi_gate && f->evidence.xiaozhi_phrase>=1.5f)
            ++xiaozhi_complete;
        for (unsigned word=0;word<2;++word) {
            const float own=f->evidence.suffix[word];
            const float gap=own-f->evidence.suffix[1-word];
            if (gap>=.60f && own>=1.10f) ++suffix_strong[word];
            if (gap>=.85f && own>=.50f) ++suffix_agree[word];
        }
#endif
        rival|=f->xiaozhi>=.46f ||
            (f->xiaozhi>=.40f && f->evidence.xiaozhi_phrase>=.05f);
    }
    const int normal=consecutive>=(near ? 2u : 3u) && guanjia_phrase>=-3.f;
    const int staggered=near && high>=guanjia_gate && support>=.22f &&
        original>=.25f && guanjia_phrase>=-2.f;
    /* The original head can confirm a strongly denoised phrase when the
     * weaker acoustic guard drops. Both phrase heads still need evidence
     * inside the same window and the rival must remain below its guard. */
    const int denoised=near && high>=guanjia_gate && support>=.15f &&
        original>=.995f && guanjia_phrase>=-5.f && xiaozhi_contrast< -2.5f;
#ifdef LX06_OWW_SUFFIX_GATE
    const int xiaozhi_suffix=(suffix_strong[0] || suffix_agree[0]>=2) &&
                              !suffix_strong[1] && suffix_agree[1]<2;
    const int guanjia_suffix=(suffix_strong[1] || suffix_agree[1]>=2) &&
                              !suffix_strong[0] && suffix_agree[0]<2;
    const int xiaozhi_distinct=xiaozhi_suffix && !guanjia_suffix;
#else
    const int xiaozhi_distinct=high<.15f && original<.22f;
#endif
    const int xiaozhi_strong=xiaozhi_distinct && xiaozhi_peak>=.55f &&
        xiaozhi_peak>=xiaozhi_gate && xiaozhi_phrase>=1.4f;
    const int xiaozhi_alternate=near_xiaozhi && xiaozhi_distinct &&
        xiaozhi_peak>=xiaozhi_gate && xiaozhi_phrase>=.4f && xiaozhi_contrast>=-.55f;
#ifdef LX06_OWW_SUFFIX_GATE
    return (struct oww_word_choice){
        .guanjia_peak=high,
        /* A valid suffix cannot rescue a guessed prefix or a boosted-only
         * whole-word score. Keep the configured threshold on the raw head. */
        .xiaozhi_confirmed=xiaozhi_suffix &&
                           (xiaozhi_peak>=xiaozhi_gate+.04f || xiaozhi_complete>=2) &&
                           (xiaozhi_contrast>=-2.5f || xiaozhi_strong),
        .guanjia_confirmed=guanjia_suffix && !rival && guanjia_prefix>=0.f &&
                           (normal || staggered || denoised),
        .xiaozhi_alternate=xiaozhi_alternate && xiaozhi_strong
    };
#else
    return (struct oww_word_choice){
        .guanjia_peak=high,
        .xiaozhi_confirmed=(high<.55f && xiaozhi_contrast>=-2.5f) || xiaozhi_strong,
        .guanjia_confirmed=!rival && guanjia_prefix>=0.f && (normal || staggered || denoised),
        .xiaozhi_alternate=xiaozhi_alternate
    };
#endif
}
#endif

