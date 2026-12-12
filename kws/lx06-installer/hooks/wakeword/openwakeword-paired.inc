#ifdef LX06_OWW_TWO_WORD_SEPARATION
#include "openwakeword-two-word.h"
#endif

#include "openwakeword/openwakeword.h"
#include "openwakeword/routes.h"
#if defined(LX06_OWW_ROM_ONLY) && \
    ((defined(LX06_OWW_NEAR_SWITCH) && defined(OWW_NIHAO)) || defined(LX06_OWW_EXTRA_VERIFIERS))
#define OWW_VERIFY_PHRASE 1
#endif

static int oww_memory_available(void) {
    FILE *f=fopen("/proc/meminfo","r");
    if (!f) return 0;
    int available=0;
    char row[128];
    while (fgets(row,sizeof(row),f))
        if (sscanf(row,"MemAvailable: %d kB",&available)==1) break;
    fclose(f);
    return available;
}

/* Stock recognition owns the response window following a hardware wake.
 * Drain the tap during that window, but free its CPU budget and discard the
 * cached embeddings so the assistant's own speech cannot complete a word. */
static int oww_stock_priority(void) {
    static const char marker[]="/tmp/lx06-native-wake";
    int fd=open(marker,O_RDONLY|O_CLOEXEC|O_NOFOLLOW|O_NONBLOCK);
    if (fd<0) return 0;
    struct stat st;
    time_t now=time(NULL);
    char prefix[9];
    int recent=!fstat(fd,&st) && S_ISREG(st.st_mode) && st.st_uid==geteuid() &&
        now>=st.st_mtime && now-st.st_mtime<=8 &&
        read(fd,prefix,sizeof(prefix))==(ssize_t)sizeof(prefix) &&
        !memcmp(prefix,"official ",sizeof(prefix));
    close(fd);
    return recent;
}

#ifdef LX06_OWW_JOINT_PHRASE_HEAD
#ifndef OWW_JOINT_SINGLE
#define OWW_JOINT_SINGLE .99f
#endif
#ifndef OWW_JOINT_REPEAT
#define OWW_JOINT_REPEAT .95f
#endif
static unsigned oww_joint_choice(const struct oww_word_frame frames[3], unsigned count,
                                 unsigned eligible, const int thresholds[OWW_MODELS], float *confidence)
{
    static const unsigned words[2]={0u,OWW_NIHAO_GUANJIA};
    unsigned selected=OWW_MODELS;
    for (unsigned i=0;i<2;++i) {
        unsigned word=words[i];
        if (!(eligible&(1u<<word))) continue;
        const float gate=(float)thresholds[word]/100.f;
        const float adapt=fmaxf(0.f,(gate-.60f)*.12f);
        const float current=frames[0].joint[i];
        const float last=count>=2 ? frames[1].joint[i] : 0.f;
        const float earlier=count>=3 ? frames[2].joint[i] : 0.f;
        const float single=fminf(.9995f,OWW_JOINT_SINGLE+adapt);
        const float repeated=fminf(.999f,OWW_JOINT_REPEAT+adapt);
        if (current<gate || (current<single && (current<repeated || fmaxf(last,earlier)<repeated))) continue;
        if (fmaxf(frames[0].joint[1-i],count>=2 ? frames[1].joint[1-i] : 0.f)>.75f) continue;
        if (selected!=OWW_MODELS) return OWW_MODELS;
        selected=word;
        *confidence=current;
    }
    return selected;
}

#ifdef LX06_OWW_JOINT_RESCUE
static unsigned oww_joint_rescue(const struct oww_word_frame frames[3], unsigned count,
                                 unsigned eligible, const int thresholds[OWW_MODELS],
                                 const int8_t aligned[][96], unsigned aligned_count,
                                 unsigned prefix_ages,float *confidence)
{
    static const struct {
        unsigned word;
        float learned, original, rival, ordinary;
        int require_prefix, require_repeat;
    } rules[2]={
        {0u,.62f,.15f,.015f,.07f,0,1},
        {OWW_NIHAO_GUANJIA,.76f,.06f,.046f,.025f,1,0}
    };
    const float raw[2]={frames[0].xiaozhi,frames[0].guanjia};
    for (unsigned i=0;i<2;++i) {
        const unsigned word=rules[i].word;
        if (!(eligible&(1u<<word))) continue;
        const float gate=(float)thresholds[word]/100.f;
        const float current=frames[0].joint[i];
        const float last=count>=2 ? frames[1].joint[i] : 0.f;
        const float earlier=count>=3 ? frames[2].joint[i] : 0.f;
        const float support=rules[i].learned+fmaxf(0.f,(gate-.60f)*.12f);
        /* V5 4-lane fast-speech & dual-head prefix-guarded fusion (word 0 = nihao_xiaozhi) */
        if (i==0 && prefix_ages && frames[0].joint[1]<=.15f) {
            const float ad=fmaxf(0.f,(gate-.60f)*.12f);
            const float sg=frames[0].evidence.suffix[0]-frames[0].evidence.suffix[1];
            if (current>=fmaxf(gate,.44f+ad) && raw[0]>=.35f && sg>=0.f) {
                float gg=0.f, og=0.f;
                oww_alignment_gaps_fast(aligned,aligned_count,0u,&gg,&og);
                if ((current>=fmaxf(gate,.88f+ad) && fmaxf(last,earlier)>=.64f && raw[0]>=.35f && sg>=0.f && og>=.022f && gg>=-.08f) ||
                    (current>=fmaxf(gate,.58f+ad) && fmaxf(last,earlier)>=.36f && raw[0]>=.38f && sg>=.40f && og>=.045f && gg>=-.04f) ||
                    (current>=fmaxf(gate,.74f+ad) && raw[0]>=.42f && sg>=.60f && og>=.065f && gg>=-.02f) ||
                    (current>=fmaxf(gate,.44f+ad) && raw[0]>=.38f && frames[0].joint[1]<=.08f && sg>=.50f && og>=.110f && gg>=.040f)) {
                    *confidence=current;
                    return 0u;
                }
            }
        }
        /* V5 fast-speech & dual-head prefix-guarded fusion (word 1 = nihao_guanjia) */
        if (i==1 && prefix_ages && frames[0].joint[0]<=.12f) {
            const float ad=fmaxf(0.f,(gate-.60f)*.12f);
            const float sg=frames[0].evidence.suffix[1]-frames[0].evidence.suffix[0];
            if (current>=fmaxf(gate,.58f+ad) && raw[1]>=.18f && sg>=.35f) {
                float gg=0.f, og=0.f;
                oww_alignment_gaps_fast(aligned,aligned_count,1u,&gg,&og);
                if ((current>=fmaxf(gate,.74f+ad) && raw[1]>=.18f && sg>=.35f && og>=.028f && gg>=.040f) ||
                    (current>=fmaxf(gate,.58f+ad) && fmaxf(last,earlier)>=.42f && raw[1]>=.24f && sg>=.55f && og>=.048f && gg>=.045f)) {
                    *confidence=current;
                    return OWW_NIHAO_GUANJIA;
                }
            }
        }
        if (current<fmaxf(gate,support) || frames[0].joint[1-i]>.35f || raw[i]<rules[i].original) continue;
        if (rules[i].require_prefix && !prefix_ages) continue;
        if (rules[i].require_repeat && fmaxf(last,earlier)<support-.08f) continue;
        if (frames[0].evidence.suffix[i]-frames[0].evidence.suffix[1-i]<.30f) continue;
        if (!oww_alignment_rescue(aligned,aligned_count,i,rules[i].rival,rules[i].ordinary)) continue;
        *confidence=current;
        return word;
    }
    return OWW_MODELS;
}
#endif
#endif

/* Consume only the paired detector's real socket stream. The classifier
 * chooses a word; the existing waveform, clock and epoch checks own dispatch. */
static int oww_detect_paired(int diagnostic) {
    if (!oww_is_enabled()) return 2;
    if (oww_memory_available()<20000) return 5;
    FILE *oom=fopen("/proc/self/oom_score_adj","w");
    if (oom) { fputs("350",oom); fclose(oom); }
    struct openwakeword *state=oww_load(OWW_WEIGHTS_FILE);
    paired=calloc(1,sizeof(*paired));
    if (!state || !paired) {
        oww_close(state);
        free(paired); paired=NULL;
        return 3;
    }
    enum { CLIP=20000, QUIET_MIN=32, SPEECH_HOPS=12 };
    /* waveform checks require an exact multiple of the original blocks */
    const int width=(CLIP/BLOCK_SAMPLES)*BLOCK_SAMPLES;
    int16_t pcm[OWW_HOP];
    unsigned step=0, quiet=0, streak=0, winner_before=OWW_MODELS, blocks=0;
    uint64_t last_clock=0;
#ifdef LX06_OWW_TWO_WORD_SEPARATION
    struct oww_word_frame word_history[3]={0};
    unsigned word_history_count=0;
    unsigned pair_near_mask=oww_read_near_mask();
    int guanjia_dispatched=0;
#ifdef LX06_OWW_JOINT_PHRASE_HEAD
    int joint_dispatched=0;
#endif
#ifdef LX06_OWW_TEMPORAL_PREFIX
    enum { PREFIX_OLDEST=18, PREFIX_NEWEST=2 };
    unsigned prefix_window=0;
#ifdef LX06_OWW_ALIGNED_WORDS
    int8_t aligned_history[OWW_ALIGNMENT_FRAMES][96];
    unsigned aligned_count=0;
#endif
#endif
#endif
    unsigned slow=0, small=0;
    float peak[OWW_MODELS]={0};
    uint64_t longest=0;
#ifdef OWW_NIHAO_SHADOW
    unsigned nh_streak=0;
    float nh_peak=0.f;
#endif
    unsigned enabled=oww_enabled_mask();
    int thresholds[OWW_MODELS];
    oww_read_thresholds(thresholds);
#ifdef OWW_HISTORY_SCORES
    if (!diagnostic) oww_log_reset(thresholds);
#endif
    fprintf(stderr,"OWW_READY models=%d thresholds=",OWW_MODELS);
    for (unsigned i=0;i<OWW_MODELS;++i)
        fprintf(stderr,"%s%d",i ? "," : "",thresholds[i]);
    fputc('\n',stderr);
    int rc=0, yielded=0;
#ifdef LX06_OWW_NIHAO_PHRASE_OVERLAP
    float previous_nihao_head=0.f;
#endif
#ifdef OWW_VERIFY_PHRASE
    int phrase_dispatched=0;
#if defined(LX06_OWW_EXTRA_VERIFIERS) && defined(LX06_OWW_EXTENDED)
    unsigned extra_strong_frames=0;
#endif
#ifdef LX06_OWW_HARD_MARGIN
    unsigned nihao_phrase_frames=0;
#ifdef LX06_OWW_NIHAO_STRONG_WINDOW
    unsigned nihao_strong_streak=0;
#endif
#endif
#endif
    for (;;) {
        int r=read_paired_block(pcm+step);
        if (r<=0) { rc=r<0 ? 3 : 0; break; }
#ifdef LX06_OWW_RESYNC_SMALL_GAPS
        if (r==2) {
            if (step) memmove(pcm,pcm+step,BLOCK_SAMPLES*sizeof(*pcm));
#ifdef OWW_DIRECT_RETRY
            oww_direct_retry.expires=0;
#endif
            p05_stream_end=0;
            oww_reset(state);
#ifdef LX06_OWW_TWO_WORD_SEPARATION
            word_history_count=0;
            guanjia_dispatched=0;
#endif
#ifdef OWW_HISTORY_SCORES
            if (!diagnostic) oww_log_reset(thresholds);
#endif
            step=quiet=streak=0;
            winner_before=OWW_MODELS;
            last_clock=0;
        }
#endif
#ifdef LX06_OWW_ROM_ONLY
        if (!blocks) {
            puts("OWW_CAPTURE_READY");
            fflush(stdout);
        } else if (blocks%200==0) {
            puts("OWW_CAPTURE_PROGRESS");
            fflush(stdout);
        }
#endif
        p05_ring_push(pcm+step);
#ifdef OWW_DIRECT_RETRY
        if (!diagnostic && oww_direct_retry.expires) {
            if (oww_stock_priority()) oww_direct_retry.expires=0;
            else oww_direct_retry_check();
        }
#endif
        ++blocks;
        if ((step+=BLOCK_SAMPLES)<OWW_HOP) continue;
        step=0;
        uint64_t now=pair_now_ms();
        if (blocks%200==0) {
            if (!oww_is_enabled()) { rc=2; break; }
            if (oww_memory_available()<14000) ++small; else small=0;
            if (small>=2 || slow>=25) { rc=5; break; }
            slow=0;
        }
        if (blocks%40==0) {
#ifdef LX06_OWW_TWO_WORD_SEPARATION
            unsigned next_near=oww_read_near_mask();
            if (next_near!=pair_near_mask) {
                pair_near_mask=next_near;
                word_history_count=0;
                guanjia_dispatched=0;
                streak=0;
                winner_before=OWW_MODELS;
            }
#endif
            unsigned next=oww_enabled_mask();
            int next_thresholds[OWW_MODELS];
            oww_read_thresholds(next_thresholds);
            if (memcmp(thresholds,next_thresholds,sizeof(thresholds))) {
                memcpy(thresholds,next_thresholds,sizeof(thresholds));
#ifdef LX06_OWW_TWO_WORD_SEPARATION
                word_history_count=0;
                guanjia_dispatched=0;
#endif
#ifdef OWW_HISTORY_SCORES
                if (!diagnostic) oww_log_reset(thresholds);
#endif
                streak=0;
                winner_before=OWW_MODELS;
            }
            if (next!=enabled) {
                enabled=next;
                oww_reset(state);
#ifdef LX06_OWW_TWO_WORD_SEPARATION
                word_history_count=0;
                guanjia_dispatched=0;
#endif
#ifdef OWW_HISTORY_SCORES
                if (!diagnostic) oww_log_reset(thresholds);
#endif
                quiet=0;
                streak=0;
                winner_before=OWW_MODELS;
            }
        }
        if (!enabled) continue;
        if (oww_stock_priority()) {
            if (!yielded) {
                oww_reset(state);
#ifdef LX06_OWW_TWO_WORD_SEPARATION
                word_history_count=0;
                guanjia_dispatched=0;
#endif
#ifdef OWW_HISTORY_SCORES
                if (!diagnostic) oww_log_reset(thresholds);
#endif
                quiet=0;
                streak=0;
                winner_before=OWW_MODELS;
                ++yielded;
                fprintf(stderr,"OWW_PRIORITY official\n");
            }
            continue;
        }
        if (yielded) {
            yielded=0;
            last_clock=0;
            fprintf(stderr,"OWW_RESUME official\n");
        }
        if (last_clock && now-last_clock>500) {
            oww_reset(state);
#ifdef LX06_OWW_TWO_WORD_SEPARATION
            word_history_count=0;
            guanjia_dispatched=0;
#endif
#ifdef OWW_HISTORY_SCORES
            if (!diagnostic) oww_log_reset(thresholds);
#endif
            quiet=0;
            streak=0;
        }
        last_clock=now;
        double power=0;
        for (unsigned i=0;i<OWW_HOP;++i) power+=(double)pcm[i]*pcm[i];
        if (power>QUIET_MIN*QUIET_MIN*OWW_HOP) quiet=0;
        else if (quiet<SPEECH_HOPS) ++quiet;
        float scores[OWW_MODELS];
#ifdef LX06_OWW_TWO_WORD_SEPARATION
        const unsigned pair_mask=1u|(1u<<OWW_NIHAO_GUANJIA);
        oww_predict_mask(state,pcm,pair_mask,scores);
        struct oww_word_frame frame={.xiaozhi=scores[0],.guanjia=scores[OWW_NIHAO_GUANJIA]};
        oww_read_word_evidence(state,&frame.evidence);
#ifdef LX06_OWW_JOINT_PHRASE_HEAD
        const unsigned joint_enabled=enabled&pair_near_mask&pair_mask;
        if (joint_enabled && quiet<6) oww_joint_phrase_scores(state,frame.joint);
        if (!word_history_count || fmaxf(frame.joint[0],frame.joint[1])<.40f) joint_dispatched=0;
#endif
        word_history[2]=word_history[1];
        word_history[1]=word_history[0];
        word_history[0]=frame;
#ifdef LX06_OWW_TEMPORAL_PREFIX
        /* Prefix evidence belongs to the same capture epoch and must precede
         * the suffix by 160–1440 ms. This bit window cannot retain prefix
         * evidence from a previous device stream or configuration. */
        if (!word_history_count || quiet>=6) prefix_window=0;
#ifdef LX06_OWW_ALIGNED_WORDS
        if (!word_history_count || quiet>=6) aligned_count=0;
        if (aligned_count==OWW_ALIGNMENT_FRAMES) {
            memmove(aligned_history,aligned_history+1,sizeof(aligned_history)-sizeof(aligned_history[0]));
            --aligned_count;
        }
        memcpy(aligned_history[aligned_count++],frame.evidence.aligned,sizeof(frame.evidence.aligned));
#endif
        prefix_window=(prefix_window<<1) |
                      (frame.evidence.nihao_prefix>0.f && quiet<6);
        const unsigned prefix_mask=(1u<<(PREFIX_OLDEST+1))-(1u<<PREFIX_NEWEST);
#endif
        if (word_history_count<3) ++word_history_count;
        const float guanjia_gate=(float)thresholds[OWW_NIHAO_GUANJIA]/100.f;
        int near_guanjia=(pair_near_mask&(1u<<OWW_NIHAO_GUANJIA))!=0;
        const float xiaozhi_gate=(float)thresholds[0]/100.f;
        struct oww_word_choice choice=oww_two_word_choice(word_history,word_history_count,
            guanjia_gate,xiaozhi_gate,near_guanjia,(pair_near_mask&1u)!=0);
#ifdef LX06_OWW_TEMPORAL_PREFIX
        if (!(prefix_window&prefix_mask)) {
            choice.xiaozhi_confirmed=0;
            choice.guanjia_confirmed=0;
            choice.xiaozhi_alternate=0;
        }
#endif
        if (choice.guanjia_peak<guanjia_gate) guanjia_dispatched=0;
#else
        oww_predict_mask(state,pcm,diagnostic ? (1u<<OWW_MODELS)-1 : enabled,scores);
#endif
#if defined(LX06_OWW_NIHAO_NEAR_SCORE_FUSION) && defined(OWW_VERIFY_PHRASE)
        /* Two weakly misaligned heads can recognize the same complete phrase.
         * Use the bounded verifier contribution in near-wake mode only. The
         * normal consecutive/epoch checks still own dispatch. */
        const float gate=(float)thresholds[0]/100.f;
        if ((enabled&1u) && scores[0]>=gate-.06f && scores[0]<gate &&
            scores[0]>=.32f && (oww_read_near_mask()&1u) &&
            oww_phrase_margin(state,0,1)>=1.70f) {
            if (!diagnostic) fprintf(stderr,"OWW_FUSED label=%s raw=%.5f\n",oww_label(0),scores[0]);
            scores[0]+= .06f;
            if (scores[0]>1.f) scores[0]=1.f;
        }
#endif
#ifdef LX06_OWW_JOINT_PHRASE_HEAD
        float joint_score=0.f;
        unsigned joint=oww_joint_choice(word_history,word_history_count,
                                         joint_enabled,thresholds,&joint_score);
#ifdef LX06_OWW_JOINT_RESCUE
        if (joint==OWW_MODELS && !joint_dispatched)
            joint=oww_joint_rescue(word_history,word_history_count,joint_enabled,thresholds,
                                   aligned_history,aligned_count,prefix_window&prefix_mask,&joint_score);
#endif
        if (joint<OWW_MODELS || joint_dispatched) {
            const uint64_t elapsed=pair_now_ms()-now;
            if (elapsed>longest) longest=elapsed;
            if (elapsed>75) ++slow;
            streak=0;
            winner_before=OWW_MODELS;
            if (joint_dispatched) continue;
            float observed[OWW_MODELS];
            memcpy(observed,scores,sizeof(observed));
            observed[joint]=fmaxf(observed[joint],joint_score);
#ifdef OWW_HISTORY_SCORES
            if (!diagnostic) oww_log_observe(observed,enabled);
#endif
            uint64_t end=p05_stream_end/(SAMPLE_RATE/1000);
            if (end>INT_MAX) { rc=4; break; }
            if (!diagnostic && oww_is_enabled()) {
                fprintf(stderr,"OWW_JOINT label=%s learned=%.5f raw=%.5f hop_ms=%llu\n",oww_label(joint),
                        joint_score,scores[joint],(unsigned long long)elapsed);
                joint_dispatched=oww_emit_capture(oww_label(joint),observed[joint],width,(int)end);
            }
            continue;
        }
#endif
#ifdef OWW_HISTORY_SCORES
        if (!diagnostic) oww_log_observe(scores, enabled);
#endif
#ifdef OWW_NIHAO_SHADOW
        float nh=oww_nihao_shadow_score(state);
        if (nh>nh_peak) nh_peak=nh;
        if (nh>=0.46f && quiet<SPEECH_HOPS) {
            if (++nh_streak==2) fprintf(stderr,"OWW_SHADOW_HIT t=%llu score=%.5f\n",
                                        (unsigned long long)now,nh);
        } else nh_streak=0;
        if (blocks%40==0) {
            fprintf(stderr,"OWW_SHADOW_SCORE t=%llu peak=%.5f hop_ms=%llu\n",
                    (unsigned long long)now,nh_peak,(unsigned long long)(pair_now_ms()-now));
            nh_peak=0.f;
        }
#endif
        uint64_t elapsed=pair_now_ms()-now;
        if (elapsed>longest) longest=elapsed;
        if (elapsed>75) ++slow;
        unsigned winner=OWW_MODELS;
#ifdef LX06_OWW_NIHAO_PHRASE_OVERLAP
        int competing=0;
#endif
        for (unsigned i=0;i<OWW_MODELS;++i) {
            if (scores[i]>peak[i]) peak[i]=scores[i];
#ifdef LX06_OWW_TWO_WORD_SEPARATION
            if (i==OWW_NIHAO_GUANJIA) continue;
#endif
            if ((enabled & (1u<<i)) && scores[i]>=(float)thresholds[i]/100.f) {
#ifdef LX06_OWW_EXTENDED
                if (winner!=OWW_MODELS && i==OWW_NIHAO_GUANJIA && !oww_additional_match(state,i)) {
#ifdef OWW_HISTORY_SCORES
                    if (!diagnostic) oww_log_reason(i, WAKE_LOG_PHRASE);
#endif
                    continue;
                }
                if (winner==OWW_NIHAO_GUANJIA && !oww_additional_match(state,winner)) {
#ifdef OWW_HISTORY_SCORES
                    if (!diagnostic) oww_log_reason(winner, WAKE_LOG_PHRASE);
#endif
                    winner=i;
                    continue;
                }
#endif
                if (winner!=OWW_MODELS) {
#ifdef OWW_HISTORY_SCORES
                    if (!diagnostic) {
                        oww_log_reason(winner, WAKE_LOG_COMPETING);
                        oww_log_reason(i, WAKE_LOG_COMPETING);
                    }
#endif
                    winner=OWW_MODELS;
#ifdef LX06_OWW_NIHAO_PHRASE_OVERLAP
                    competing=1;
#endif
                    break;
                }
                winner=i;
            }
        }
#ifdef LX06_OWW_TWO_WORD_SEPARATION
        if ((enabled & (1u<<OWW_NIHAO_GUANJIA)) && choice.guanjia_confirmed &&
            !guanjia_dispatched) {
            if (winner==OWW_MODELS) {
                winner=OWW_NIHAO_GUANJIA;
                scores[winner]=choice.guanjia_peak;
            } else {
                winner=OWW_MODELS;
                competing=1;
#ifdef OWW_HISTORY_SCORES
                if (!diagnostic) {
                    oww_log_reason(0,WAKE_LOG_COMPETING);
                    oww_log_reason(OWW_NIHAO_GUANJIA,WAKE_LOG_COMPETING);
                }
#endif
            }
        }
#endif
        if (diagnostic && blocks%40==0) {
            fprintf(stderr,"OWW_SCORE t=%llu alexa=%.5f hey_jarvis=%.5f hey_mycroft=%.5f hey_rhasspy=%.5f hop_ms=%llu\n",
                    (unsigned long long)now,peak[0],peak[1],peak[2],peak[3],
                    (unsigned long long)longest);
            memset(peak,0,sizeof(peak));
            longest=0;
        }
#ifdef LX06_OWW_NIHAO_PHRASE_OVERLAP
        /* The acoustic head and whole-phrase verifier can peak one hop
         * apart. Hold only an actual threshold crossing for that one hop.
         * A different word, capture discontinuity or lease reset cancels it. */
        const float previous=previous_nihao_head;
        previous_nihao_head=winner==0 ? scores[0] : 0.f;
        const int nihao_overlap=!competing && winner==OWW_MODELS && winner_before==0 &&
                                streak>0 && previous>0.f;
        if (nihao_overlap) {
            winner=0;
            scores[0]=previous;
        }
#endif
        int quiet_rejected=quiet>=SPEECH_HOPS;
#ifdef OWW_NIHAO
        if (winner==0) quiet_rejected=0;
#endif
        if (winner==OWW_MODELS || quiet_rejected) {
            streak=0;
            winner_before=OWW_MODELS;
            continue;
        }
        streak=winner==winner_before ? streak+1 : 1;
        winner_before=winner;
        if (streak==2)
            fprintf(stderr,"OWW_HIT t=%llu label=%s score=%.5f hop_ms=%llu\n",
                    (unsigned long long)now,oww_label(winner),scores[winner],(unsigned long long)elapsed);
#ifdef OWW_VERIFY_PHRASE
        int require_phrase=oww_phrase_supported(winner);
        if (streak==1) phrase_dispatched=0;
#if defined(LX06_OWW_EXTRA_VERIFIERS) && defined(LX06_OWW_EXTENDED)
        if (streak==1) extra_strong_frames=0;
        if ((winner==OWW_HEY_GROK || winner==OWW_HAIBAO) && scores[winner]>=.97f)
            ++extra_strong_frames;
        else extra_strong_frames=0;
#endif
#ifdef LX06_OWW_HARD_MARGIN
        if (streak==1) {
            nihao_phrase_frames=0;
#ifdef LX06_OWW_NIHAO_STRONG_WINDOW
            nihao_strong_streak=0;
#endif
        }
#endif
        int allow_near=0;
#ifdef LX06_OWW_NIHAO_PHRASE_OVERLAP
        unsigned phrase_streak=winner==0 ? 1 : 2;
#else
        const unsigned phrase_streak=2;
#endif
        if (require_phrase && streak>=phrase_streak)
            allow_near=(oww_read_near_mask()&(1u<<winner))!=0;
#ifdef LX06_OWW_KEEP_PAIRED_DISPATCH
        if (winner<OWW_CORE_MODELS && allow_near
#ifdef LX06_OWW_DIRECT_NIHAO_ONLY
            && winner!=0
#endif
        ) require_phrase=0;
#endif
        if (require_phrase) {
            if (streak<phrase_streak || streak>14 || phrase_dispatched) continue;
            float margin=oww_phrase_margin(state,winner,allow_near);
            fprintf(stderr,"OWW_VERIFY label=%s strict=%d margin=%.4f accepted=%d\n",
                    oww_label(winner),!allow_near,margin,margin>=0.f);
#ifdef OWW_HISTORY_SCORES
            if (!diagnostic && margin<0.f) oww_log_reason(winner, WAKE_LOG_PHRASE);
#endif
#ifdef LX06_OWW_HARD_MARGIN
            if (winner==0) {
                nihao_phrase_frames=margin>=0.f ? nihao_phrase_frames+1 : 0;
                int verified=nihao_phrase_frames>=2;
#if defined(LX06_OWW_NIHAO_STRONG_WINDOW) && defined(LX06_OWW_NIHAO_PHRASE_OVERLAP)
                /* During the same threshold crossing, acoustic alignment can
                 * briefly separate two positive phrase checks. A held head
                 * may complete the existing path, but cannot attest this one. */
                if (allow_near && !nihao_overlap && margin>=1.f) {
                    if (margin>=3.5f && nihao_strong_streak && streak-nihao_strong_streak<=4) {
                        if (!verified) fprintf(stderr,"OWW_STRONG_WINDOW label=%s\n",oww_label(winner));
                        verified=1;
                    }
                    nihao_strong_streak=streak;
                }
#endif
#ifdef LX06_OWW_TWO_WORD_SEPARATION
                if (!verified && choice.xiaozhi_alternate) {
                    verified=1;
                    margin=0.f;
                }
#endif
                if (!verified) continue;
            }
#endif
            if (margin<0.f) {
#if defined(LX06_OWW_EXTRA_VERIFIERS) && defined(LX06_OWW_EXTENDED)
                /* In near-wake mode, a sustained strong head may confirm a
                 * borderline full-phrase result. A clear rejection still holds. */
                if (!allow_near || margin< -1.25f || extra_strong_frames<3) continue;
                fprintf(stderr,"OWW_NEAR_SUSTAINED label=%s frames=%u\n",
                        oww_label(winner),extra_strong_frames);
#else
                continue;
#endif
            }
        } else if (oww_additional_model(winner)) {
#ifndef LX06_OWW_TWO_WORD_SEPARATION
            if (streak!=2 && streak!=3) continue;
            unsigned frames=oww_read_near_mask()&(1u<<winner) ? 2 : 3;
            if (streak!=frames) continue;
#ifdef LX06_OWW_EXTENDED
            if (!oww_additional_match(state,winner)) {
#ifdef OWW_HISTORY_SCORES
                if (!diagnostic) oww_log_reason(winner, WAKE_LOG_PHRASE);
#endif
                continue;
            }
#endif
#endif
        } else if (streak!=2) continue;
#else
        if (streak!=2) continue;
#endif
#ifdef LX06_OWW_TWO_WORD_SEPARATION
        if (winner==0 && !choice.xiaozhi_confirmed) {
#ifdef OWW_HISTORY_SCORES
            if (!diagnostic) oww_log_reason(0,WAKE_LOG_COMPETING);
#endif
            continue;
        }
#endif
#ifdef LX06_OWW_ALIGNED_WORDS
        const unsigned ages=prefix_window&prefix_mask;
        if (ages && !oww_alignment_accept(aligned_history,aligned_count,
                                           (unsigned)__builtin_ctz(ages),winner)) {
#ifdef OWW_HISTORY_SCORES
            if (!diagnostic) oww_log_reason(winner,WAKE_LOG_PHRASE);
#endif
            continue;
        }
#endif
        if (!oww_is_enabled()) continue;
        uint64_t end=p05_stream_end/(SAMPLE_RATE/1000);
        if (end>INT_MAX) { rc=4; break; }
        if (!diagnostic) {
#ifdef LX06_OWW_NIHAO_PHRASE_OVERLAP
            if (nihao_overlap) fprintf(stderr,"OWW_PHRASE_OVERLAP label=%s\n",oww_label(winner));
#endif
#ifdef LX06_OWW_ROM_ONLY
#if defined(LX06_OWW_EXTENDED) && defined(OWW_HISTORY_SCORES) && defined(OWW_VERIFY_PHRASE)
            /* The phrase has passed the per-word confirmation above. Validate
             * the fresh capture and idle epoch without demanding the same
             * waveform from both audio paths. */
            /* Jarvis already passed consecutive user-threshold frames.
             * A whole-phrase pass can attest this capture even when the two
             * microphone waveforms differ. A failed phrase check keeps the
             * existing waveform route and its protections. */
            const int jarvis_verified=winner==1 && streak==2 &&
                oww_phrase_margin(state,winner,allow_near)>=0.f;
            if (oww_additional_model(winner) || jarvis_verified ||
                (require_phrase && (winner==OWW_HEY_GROK || winner==OWW_HAIBAO))) {
#ifdef LX06_OWW_TWO_WORD_SEPARATION
                guanjia_dispatched=oww_emit_capture(oww_label(winner),scores[winner],width,(int)end);
#else
                (void)oww_emit_capture(oww_label(winner),scores[winner],width,(int)end);
#endif
                continue;
            }
#endif
#ifdef LX06_OWW_KEEP_PAIRED_DISPATCH
#ifdef OWW_VERIFY_PHRASE
#ifdef LX06_OWW_DIRECT_NIHAO_ONLY
            if (winner==0 && require_phrase) {
                phrase_dispatched=oww_emit_capture(oww_label(winner),scores[winner],width,(int)end);
                continue;
            }
#endif
            if (require_phrase) phrase_dispatched=1;
#endif
#else
#ifdef OWW_VERIFY_PHRASE
            if (require_phrase) {
                phrase_dispatched=oww_emit_capture(oww_label(winner),scores[winner],width,(int)end);
                continue;
            }
#endif
#ifdef LX06_OWW_EXTRA
            if (winner>=OWW_CORE_MODELS) {
                (void)oww_emit_capture(oww_label(winner),scores[winner],width,(int)end);
                continue;
            }
#endif
#endif
            oww_emit(oww_label(winner),scores[winner],width,(int)end);
#else
            p05_emit_paired(oww_label(winner),scores[winner],width,(int)end,0,0,NULL);
#endif
        }
    }
    if (rc==5) {
        FILE *f=fopen(OWW_DIRECTORY "/suspended","w");
        if (f) { fputs("resource limit\n",f); fclose(f); }
        fprintf(stderr,"OWW_SUSPEND memory_or_inference_budget\n");
    }
#ifdef OWW_HISTORY_SCORES
    if (!diagnostic) oww_log_finish();
#endif
    oww_close(state);
    free(paired); paired=NULL;
    return rc;
}
