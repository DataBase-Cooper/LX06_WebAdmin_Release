#define _POSIX_C_SOURCE 200809L
#include "openwakeword.h"

#include <fcntl.h>
#if defined(OWW_ROM_HALF) && defined(__ARM_NEON)
#include <arm_neon.h>
#endif
#include <math.h>
#include <stddef.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>

enum { FFT=512, BINS=257, MELS=32, MEL_ROWS=76, MEL_HOP=8, AUDIO_TAIL=480,
       EMB=96, FEATURE_ROWS=16, CHANNEL_BLOCK=8, NETWORK_LAYERS=25 };

struct layer_spec { unsigned char channels, kh, kw, pool_rows; };
static const struct layer_spec specs[NETWORK_LAYERS] = {
    {24,3,3,0}, {24,1,3,0}, {24,3,1,0}, {0,0,0,2},
    {48,1,3,0}, {48,3,1,0}, {48,1,3,0}, {48,3,1,0}, {0,0,0,1},
    {72,1,3,0}, {72,3,1,0}, {72,1,3,0}, {72,3,1,0}, {0,0,0,2},
    {96,1,3,0}, {96,3,1,0}, {96,1,3,0}, {96,3,1,0}, {0,0,0,1},
    {96,1,3,0}, {96,3,1,0}, {96,1,3,0}, {96,3,1,0}, {0,0,0,2},
    {96,3,1,0},
};

#ifdef OWW_ROM_HALF
typedef uint16_t weight_t;
#if defined(LX06_OWW_TWO_CHINESE)
#define OWW_WEIGHT_MAGIC "LX06OWW6"
#elif defined(OWW_NIHAO_SHADOW)
#define OWW_WEIGHT_MAGIC "LX06OWW4"
#elif defined(OWW_NIHAO)
#define OWW_WEIGHT_MAGIC "LX06OWW3"
#else
#define OWW_WEIGHT_MAGIC "LX06OWW2"
#endif
#else
typedef float weight_t;
#define OWW_WEIGHT_MAGIC "LX06OWW1"
#endif

struct layer {
    unsigned height, width, channels, shift;
    float *buffer;
    const weight_t *weight;
    const float *bias;
};
struct dense {
    unsigned inputs, outputs;
    const weight_t *weight;
    const float *bias, *gamma, *beta;
};
struct weights { const float *next; size_t count; int invalid; };
static const float *take(struct weights *w, size_t n)
{
    if (n>w->count) { w->invalid=1; return NULL; }
    const float *out=w->next;
    w->next+=n;
    w->count-=n;
    return out;
}

static const weight_t *take_matrix(struct weights *w, size_t n)
{
    return (const weight_t *)take(w,n/(sizeof(float)/sizeof(weight_t)));
}

#if defined(OWW_NIHAO) || defined(OWW_NIHAO_SHADOW)
#include "nihao-weights.inc"
#endif

struct openwakeword {
    void *mapped;
    size_t length;
#ifdef LX06_OWW_EXTRA
    void *extra_mapped;
    size_t extra_length;
#endif
#ifdef LX06_OWW_EXTENDED
    void *additional_mapped;
    size_t additional_length;
#endif
    float *arena;
    struct layer layers[NETWORK_LAYERS+1];
#if defined(OWW_NIHAO) || defined(OWW_NIHAO_SHADOW)
    struct nh_model nihao;
#endif
    struct dense heads[OWW_MODELS][3], verifier[3];
    float raw[OWW_HOP+AUDIO_TAIL], mel[MEL_ROWS*MELS], features[FEATURE_ROWS*EMB];
#ifdef LX06_OWW_LONG_PHRASE
    float earlier_features[8*EMB];
#endif
    float twiddle_r[FFT/2], twiddle_i[FFT/2];
    unsigned short reverse[FFT];
    const float *window, *mel_weight;
    float activation_floor;
    unsigned hops;
};

static void init_head(struct dense *layers, struct weights *w, unsigned hidden, int norm)
{
    for (unsigned i=0;i<3;++i) {
        struct dense *l=&layers[i];
        l->inputs=i ? hidden : FEATURE_ROWS*EMB;
        l->outputs=i==2 ? 1 : hidden;
        l->weight=take_matrix(w,l->inputs*l->outputs);
        l->bias=take(w,l->outputs);
        if (norm && i<2) {
            l->gamma=take(w,hidden);
            l->beta=take(w,hidden);
        }
    }
}

#if defined(LX06_OWW_EXTRA) && !defined(LX06_OWW_TWO_CHINESE)
#ifndef OWW_ROM_HALF
#error "Extra wake words use the compact weight format"
#endif
static void load_extra_heads(struct openwakeword *s)
{
    int fd=open(OWW_EXTRA_WEIGHTS_FILE,O_RDONLY|O_CLOEXEC|O_NOFOLLOW);
    if (fd<0) return;
    struct stat st;
    enum { HEAD_BYTES=(64*1536+64*64+64)*2+(64*6+1)*4,
           #ifdef LX06_OWW_EXTENDED
           FILE_BYTES=8+HEAD_BYTES };
    const char *format="LX06OWE7";
#else
           FILE_BYTES=8+(OWW_ORIGINAL_EXTRA_END-OWW_CORE_MODELS)*HEAD_BYTES };
    const char *format="LX06OWE1";
#endif
    if (fstat(fd,&st) || !S_ISREG(st.st_mode) || st.st_size!=FILE_BYTES) {
        close(fd);
        return;
    }
    void *mapped=mmap(NULL,FILE_BYTES,PROT_READ,MAP_PRIVATE,fd,0);
    close(fd);
    if (mapped==MAP_FAILED) return;
    if (memcmp(mapped,format,8)) {
        munmap(mapped,FILE_BYTES);
        return;
    }
    struct weights weights={(const float *)mapped+2,FILE_BYTES/4-2,0};
#ifdef LX06_OWW_EXTENDED
    init_head(s->heads[OWW_HAIBAO],&weights,64,1);
#else
    for (unsigned i=OWW_CORE_MODELS;i<OWW_ORIGINAL_EXTRA_END;++i)
        init_head(s->heads[i],&weights,64,1);
#endif
    if (weights.invalid || weights.count) {
        munmap(mapped,FILE_BYTES);
        return;
    }
    s->extra_mapped=mapped;
    s->extra_length=FILE_BYTES;
}
#endif

#ifdef LX06_OWW_EXTENDED
static void load_additional_heads(struct openwakeword *s)
{
    enum { HEAD64=(64*1536+64*64+64)*2+(64*6+1)*4,
#ifdef LX06_OWW_TWO_CHINESE
           FILE_BYTES=8+HEAD64 };
    const char *format = "LX06OWE8";
#else
           HEAD32=(32*1536+32*32+32)*2+(32*6+1)*4,
           FILE_BYTES=8+2*HEAD64+HEAD32 };
    const char *format = "LX06OWE6";
#endif
    int fd=open(OWW_ADDITIONAL_WEIGHTS_FILE,O_RDONLY|O_CLOEXEC|O_NOFOLLOW);
    if (fd<0) return;
    struct stat st;
    if (fstat(fd,&st) || !S_ISREG(st.st_mode) || st.st_size!=FILE_BYTES ||
        st.st_uid!=geteuid() || (st.st_mode&0022)) {
        close(fd);
        return;
    }
    void *mapped=mmap(NULL,FILE_BYTES,PROT_READ,MAP_PRIVATE,fd,0);
    close(fd);
    if (mapped==MAP_FAILED) return;
    if (memcmp(mapped,format,8)) {
        munmap(mapped,FILE_BYTES);
        return;
    }
    struct weights weights={(const float *)mapped+2,FILE_BYTES/4-2,0};
#ifndef LX06_OWW_TWO_CHINESE
    init_head(s->heads[OWW_HEY_NOVA],&weights,64,1);
    init_head(s->heads[OWW_HEY_TARS],&weights,32,1);
#endif
    init_head(s->heads[OWW_NIHAO_GUANJIA],&weights,64,1);
    if (weights.invalid || weights.count) {
        munmap(mapped,FILE_BYTES);
        return;
    }
    s->additional_mapped=mapped;
    s->additional_length=FILE_BYTES;
}
#endif

struct openwakeword *oww_load(const char *file)
{
    struct openwakeword *s=calloc(1,sizeof(*s));
    if (!s) return NULL;
    int fd=open(file,O_RDONLY|O_CLOEXEC|O_NOFOLLOW);
    if (fd<0) goto fail;
    struct stat st;
    if (fstat(fd,&st) || !S_ISREG(st.st_mode) || st.st_size<8 ||
        st.st_size>6*1024*1024 || st.st_size%4) {
        close(fd);
        goto fail;
    }
    s->length=(size_t)st.st_size;
    s->mapped=mmap(NULL,s->length,PROT_READ,MAP_PRIVATE,fd,0);
    close(fd);
    if (s->mapped==MAP_FAILED) goto fail;
#ifdef LX06_OWW_TWO_CHINESE
    if (memcmp(s->mapped,OWW_WEIGHT_MAGIC,8)) goto fail;
#else
    int retired_core_heads=1;
    if (memcmp(s->mapped,OWW_WEIGHT_MAGIC,8)) {
#if defined(OWW_ROM_HALF) && defined(OWW_NIHAO) && defined(LX06_OWW_EXTENDED)
        if (memcmp(s->mapped,"LX06OWW5",8)) goto fail;
        retired_core_heads=0;
#else
        goto fail;
#endif
    }
#endif
    struct weights w={(const float *)s->mapped+2,s->length/4-2,0};
    s->window=take(&w,FFT);
    s->mel_weight=take(&w,BINS*MELS);
    s->layers[0]=(struct layer){MEL_ROWS,MELS,1,MEL_HOP,s->mel,NULL,NULL};
    size_t cells=0;
    for (unsigned i=0;i<NETWORK_LAYERS;++i) {
        const struct layer_spec *spec=&specs[i];
        const struct layer *in=&s->layers[i];
        struct layer *out=&s->layers[i+1];
        if (spec->pool_rows) {
            out->height=in->height/spec->pool_rows;
            out->width=in->width/2;
            out->channels=in->channels;
            out->shift=in->shift/spec->pool_rows;
        } else {
            out->height=in->height-spec->kh+1;
            out->width=in->width;
            out->channels=spec->channels;
            out->shift=in->shift;
            out->weight=take_matrix(&w,(size_t)spec->channels*in->channels*spec->kh*spec->kw);
            out->bias=take(&w,spec->channels);
        }
        cells+=(size_t)out->height*out->width*out->channels;
    }
    const float *floor=take(&w,1);
    if (floor) s->activation_floor=*floor;
#ifdef OWW_NIHAO
    nh_load(&s->nihao,&w);
#else
    init_head(s->heads[0],&w,128,0);
#ifdef OWW_NIHAO_SHADOW
    nh_load(&s->nihao,&w);
#endif
#endif
#ifndef LX06_OWW_TWO_CHINESE
    init_head(s->heads[1],&w,128,1);
    init_head(s->verifier,&w,64,1);
    if (retired_core_heads) {
        init_head(s->heads[2],&w,128,1);
        init_head(s->heads[3],&w,32,1);
    }
#endif
    if (w.invalid || w.count) goto fail;
#if defined(LX06_OWW_EXTRA) && !defined(LX06_OWW_TWO_CHINESE)
    load_extra_heads(s);
#endif
#ifdef LX06_OWW_EXTENDED
    load_additional_heads(s);
#ifdef LX06_OWW_TWO_CHINESE
    if (!s->additional_mapped) goto fail;
#endif
#endif
    s->arena=malloc(cells*sizeof(*s->arena));
    if (!s->arena) goto fail;
    float *buffer=s->arena;
    for (unsigned i=1;i<=NETWORK_LAYERS;++i) {
        struct layer *l=&s->layers[i];
        l->buffer=buffer;
        buffer+=(size_t)l->height*l->width*l->channels;
    }
    for (unsigned i=0;i<FFT;++i) {
        unsigned bits=i, index=0;
        for (unsigned n=FFT;n>1;n/=2) { index=2*index+(bits&1); bits>>=1; }
        s->reverse[i]=(unsigned short)index;
    }
    for (unsigned i=0;i<FFT/2;++i) {
        double phase=-6.2831853071795864769*i/FFT;
        s->twiddle_r[i]=(float)cos(phase);
        s->twiddle_i[i]=(float)sin(phase);
    }
    oww_reset(s);
    return s;
fail:
    oww_close(s);
    return NULL;
}

void oww_close(struct openwakeword *s)
{
    if (!s) return;
    if (s->mapped && s->mapped!=MAP_FAILED) munmap(s->mapped,s->length);
#ifdef LX06_OWW_EXTRA
    if (s->extra_mapped) munmap(s->extra_mapped,s->extra_length);
#endif
#ifdef LX06_OWW_EXTENDED
    if (s->additional_mapped) munmap(s->additional_mapped,s->additional_length);
#endif
    free(s->arena);
    free(s);
}

static void mel_frame(const struct openwakeword *s,const float *pcm,float *out)
{
    float re[FFT], im[FFT]={0};
    for (unsigned i=0;i<FFT;++i) re[s->reverse[i]]=pcm[i]*s->window[i];
    for (unsigned len=2;len<=FFT;len*=2) {
        unsigned half=len/2, step=FFT/len;
        for (unsigned row=0;row<FFT;row+=len) {
            for (unsigned i=0;i<half;++i) {
                unsigned a=row+i,b=a+half,k=i*step;
                float r=re[b]*s->twiddle_r[k]-im[b]*s->twiddle_i[k];
                float v=re[b]*s->twiddle_i[k]+im[b]*s->twiddle_r[k];
                re[b]=re[a]-r; im[b]=im[a]-v;
                re[a]+=r; im[a]+=v;
            }
        }
    }
    memset(out,0,MELS*sizeof(*out));
    for (unsigned i=0;i<BINS;++i) {
        float strength=re[i]*re[i]+im[i]*im[i];
        const float *row=s->mel_weight+i*MELS;
        for (unsigned j=0;j<MELS;++j) out[j]+=strength*row[j];
    }
}

typedef float vec4 __attribute__((vector_size(16), aligned(4)));
static inline vec4 read4(const float *p)
{
    vec4 v;
    memcpy(&v,p,sizeof(v));
    return v;
}
static inline vec4 read_weights4(const weight_t *p)
{
#if defined(OWW_ROM_HALF) && defined(__ARM_NEON)
    return vcvt_f32_f16(vreinterpret_f16_u16(vld1_u16(p)));
#elif defined(OWW_ROM_HALF)
    _Float16 half[4];
    memcpy(half,p,sizeof(half));
    return (vec4){half[0],half[1],half[2],half[3]};
#else
    return read4(p);
#endif
}


#if defined(OWW_ROM_HALF) && defined(__ARM_NEON)
static inline vec4 activate_vec(vec4 value,vec4 limit)
{
    return vmaxq_f32(vbslq_f32(vcltq_f32(value,vdupq_n_f32(0.f)),
                              vmulq_n_f32(value,.2f),value),limit);
}

static void conv_pair(const struct layer *in,const struct layer *out,
                      unsigned y,unsigned x,unsigned kh,unsigned kw,
                      size_t group,int last,float floor)
{
    const unsigned in_channels=in->channels;
    const unsigned out_channels=out->channels;
    const vec4 limit=vdupq_n_f32(floor);
    float *dst=out->buffer+(y*out->width+x)*out_channels;
    for (unsigned c=0; c<out_channels; c+=CHANNEL_BLOCK) {
        const weight_t *w=out->weight+(c/CHANNEL_BLOCK)*group;
        vec4 a=read4(out->bias+c), b=read4(out->bias+c+4);
        vec4 next_a=a,next_b=b;
        for (unsigned dy=0; dy<kh; ++dy) {
            const float *row=in->buffer+((y+dy)*in->width+x-kw/2)*in_channels;
            for (unsigned dx=0; dx<kw; ++dx) {
                const float *src=row+dx*in_channels;
                const float *next=src+in_channels;
                for (unsigned z=0; z<in_channels; ++z,w+=CHANNEL_BLOCK) {
                    const vec4 l=read_weights4(w), r=read_weights4(w+4);
                    a+=l*src[z]; b+=r*src[z];
                    next_a+=l*next[z]; next_b+=r*next[z];
                }
            }
        }
        if (!last) {
            a=activate_vec(a,limit);
            b=activate_vec(b,limit);
            next_a=activate_vec(next_a,limit);
            next_b=activate_vec(next_b,limit);
        }
        vst1q_f32(dst+c,a);
        vst1q_f32(dst+c+4,b);
        vst1q_f32(dst+out_channels+c,next_a);
        vst1q_f32(dst+out_channels+c+4,next_b);
    }
}
#endif

static void conv(const struct layer *in, const struct layer *out,
                 unsigned kh, unsigned kw, unsigned start, int last, float floor)
{
    size_t group=(size_t)kh*kw*in->channels*CHANNEL_BLOCK;
    for (unsigned y=start;y<out->height;++y) {
        for (unsigned x=0;x<out->width;++x) {
#if defined(OWW_ROM_HALF) && defined(__ARM_NEON)
            if ((kw==1 && x+1<out->width) || (kw==3 && x>0 && x+2<out->width)) {
                conv_pair(in,out,y,x,kh,kw,group,last,floor);
                ++x;
                continue;
            }
#endif
            unsigned left=kw==3 && x==0;
            unsigned right=kw-(kw==3 && x+1==out->width);
            for (unsigned c=0;c<out->channels;c+=CHANNEL_BLOCK) {
                const weight_t *weight=out->weight+(c/CHANNEL_BLOCK)*group;
                vec4 a=read4(out->bias+c), b=read4(out->bias+c+4);
                for (unsigned dy=0;dy<kh;++dy) {
                    for (unsigned dx=left;dx<right;++dx) {
                        unsigned pos=x+dx-kw/2;
                        const float *src=in->buffer+((y+dy)*in->width+pos)*in->channels;
                        const weight_t *w=weight+(dy*kw+dx)*in->channels*CHANNEL_BLOCK;
                        for (unsigned z=0;z<in->channels;++z,w+=CHANNEL_BLOCK) {
                            a+=read_weights4(w)*src[z];
                            b+=read_weights4(w+4)*src[z];
                        }
                    }
                }
                float *dst=out->buffer+(y*out->width+x)*out->channels+c;
                if (last) {
                    memcpy(dst,&a,sizeof(a));
                    memcpy(dst+4,&b,sizeof(b));
                    continue;
                }
#if defined(OWW_ROM_HALF) && defined(__ARM_NEON)
                /* Both activations are finite. Select lower-slope negatives
                 * and apply the same floor to all channels at once. */
                const float32x4_t zero=vdupq_n_f32(0.f), limit=vdupq_n_f32(floor);
                a=vbslq_f32(vcltq_f32(a,zero),vmulq_n_f32(a,.2f),a);
                b=vbslq_f32(vcltq_f32(b,zero),vmulq_n_f32(b,.2f),b);
                vst1q_f32(dst,vmaxq_f32(a,limit));
                vst1q_f32(dst+4,vmaxq_f32(b,limit));
#else
                for (unsigned i=0;i<4;++i) {
                    float av=a[i],bv=b[i];
                    dst[i]=fmaxf(floor,av<0.f ? .2f*av : av);
                    dst[4+i]=fmaxf(floor,bv<0.f ? .2f*bv : bv);
                }
#endif
            }
        }
    }
}

static void pool(const struct layer *in, const struct layer *out,
                 unsigned rows, unsigned start)
{
    unsigned c=in->channels, stride=in->width*c;
    for (unsigned y=start;y<out->height;++y) {
        for (unsigned x=0;x<out->width;++x) {
            const float *src=in->buffer+y*rows*stride+x*2*c;
            float *dst=out->buffer+(y*out->width+x)*c;
#if defined(OWW_ROM_HALF) && defined(__ARM_NEON)
            /* All graph layers have channel counts that are multiples of 8. */
            for (unsigned i=0;i<c;i+=4) {
                float32x4_t value=vmaxq_f32(vld1q_f32(src+i),vld1q_f32(src+i+c));
                if (rows==2)
                    value=vmaxq_f32(value,vmaxq_f32(vld1q_f32(src+i+stride),vld1q_f32(src+i+stride+c)));
                vst1q_f32(dst+i,value);
            }
#else
            for (unsigned i=0;i<c;++i) {
                float value=fmaxf(src[i],src[i+c]);
                if (rows==2) value=fmaxf(value,fmaxf(src[i+stride],src[i+stride+c]));
                dst[i]=value;
            }
#endif
        }
    }
}

/* With the reset mel value in every time row, each convolution and pool is
 * invariant along time. Compute a single row per layer and copy it across the
 * remaining time rows. The first rolling update has valid retained activations. */
static void seed_embedding(struct openwakeword *s)
{
    for (unsigned i=0;i<NETWORK_LAYERS;++i) {
        const struct layer_spec *spec=&specs[i];
        const struct layer *in=&s->layers[i];
        const struct layer *out=&s->layers[i+1];
        struct layer single=*out;
        single.height=1;
        if (spec->pool_rows) pool(in,&single,spec->pool_rows,0);
        else conv(in,&single,spec->kh,spec->kw,0,i+1==NETWORK_LAYERS,s->activation_floor);
        const size_t width=(size_t)out->width*out->channels;
        for (unsigned row=1;row<out->height;++row)
            memcpy(out->buffer+row*width,out->buffer,width*sizeof(float));
    }
}

void oww_reset(struct openwakeword *s)
{
    memset(s->raw,0,sizeof(s->raw));
    memset(s->features,0,sizeof(s->features));
#ifdef LX06_OWW_LONG_PHRASE
    memset(s->earlier_features,0,sizeof(s->earlier_features));
#endif
    for (unsigned i=0;i<MEL_ROWS*MELS;++i) s->mel[i]=1.f;
    seed_embedding(s);
    s->hops=0;
}

static const float *embedding(struct openwakeword *s)
{
    for (unsigned i=0;i<NETWORK_LAYERS;++i) {
        const struct layer_spec *spec=&specs[i];
        const struct layer *out=&s->layers[i+1],*in=&s->layers[i];
        unsigned retain=out->height>out->shift ? out->height-out->shift : 0;
        size_t row=(size_t)out->width*out->channels;
        if (retain) memmove(out->buffer,out->buffer+out->shift*row,retain*row*sizeof(float));
        if (spec->pool_rows) pool(in,out,spec->pool_rows,retain);
        else conv(in,out,spec->kh,spec->kw,retain,i+1==NETWORK_LAYERS,s->activation_floor);
    }
    return s->layers[NETWORK_LAYERS].buffer;
}

static float dot(const weight_t *w,const float *x,unsigned n)
{
    vec4 sum={0};
    for (unsigned i=0;i<n;i+=4) sum+=read_weights4(w+i)*read4(x+i);
    return (sum[0]+sum[1])+(sum[2]+sum[3]);
}

static void dense(const struct dense *layer,const float *x,float *y)
{
    float mean=0.f;
    for (unsigned i=0;i<layer->outputs;++i) {
        y[i]=layer->bias[i]+dot(layer->weight+i*layer->inputs,x,layer->inputs);
        mean+=y[i];
    }
    if (layer->outputs==1) return;
    if (layer->gamma) {
        mean/=layer->outputs;
        float variance=0.f;
        for (unsigned i=0;i<layer->outputs;++i) {
            y[i]-=mean;
            variance+=y[i]*y[i];
        }
        float scale=1.f/sqrtf(variance/layer->outputs+1e-5f);
        for (unsigned i=0;i<layer->outputs;++i)
            y[i]=y[i]*scale*layer->gamma[i]+layer->beta[i];
    }
    for (unsigned i=0;i<layer->outputs;++i) y[i]=fmaxf(y[i],0.f);
}

#if defined(OWW_NIHAO) || defined(OWW_NIHAO_SHADOW)
#include "nihao-score.inc"
#endif

#ifdef OWW_NIHAO_SHADOW
float oww_nihao_shadow_score(const struct openwakeword *s)
{
    return s->hops < FEATURE_ROWS ? 0.f : nh_score(&s->nihao,s->features);
}
#endif

static float score(const struct dense *layers,const float *features)
{
    float hidden_a[128],hidden_b[128],value;
    dense(&layers[0],features,hidden_a);
    dense(&layers[1],hidden_a,hidden_b);
    dense(&layers[2],hidden_b,&value);
    return 1.f/(1.f+expf(-value));
}

#ifdef LX06_OWW_EXTENDED
#include "nihao_guanjia-additional-guard.inc"
#ifdef LX06_OWW_GUANJIA_CONTRAST
#include "guanjia-contrast-weights.inc"
#endif
#ifdef LX06_OWW_TWO_WORD_SEPARATION
#include "xiaozhi-contrast-weights.inc"
#include "guanjia-prefix-weights.inc"
#ifdef LX06_OWW_SUFFIX_GATE
#include "paired-suffix-weights.inc"
#ifdef LX06_OWW_TEMPORAL_PREFIX
#include "nihao-prefix-temporal-weights.inc"
#endif
#ifdef LX06_OWW_ALIGNED_WORDS
struct oww_aligned_example { unsigned group, offset, length; };
#include "nihao-aligned-examples.inc"
#endif
#endif
#endif

static float additional_margin(const struct openwakeword *s,const float *weights,float bias)
{
    for (unsigned g=0;g<FEATURE_ROWS/2;++g) {
        const float *frame=s->features+2*g*EMB;
        const float *coef=weights+g*EMB;
        for (unsigned n=0;n<EMB;++n) bias+=coef[n]*(frame[n]+frame[EMB+n])*.5f;
    }
    return bias;
}

#ifdef LX06_OWW_TWO_WORD_SEPARATION
void oww_read_word_evidence(const struct openwakeword *s,
                           struct oww_word_evidence *evidence)
{
    *evidence=(struct oww_word_evidence){
        .guanjia_phrase=-100.f,.guanjia_prefix=-100.f,
        .xiaozhi_phrase=-100.f,.xiaozhi_contrast=-100.f
    };
    if (s->hops<FEATURE_ROWS || !s->additional_mapped) return;
    evidence->guanjia_original=score(s->heads[OWW_NIHAO_GUANJIA],s->features);
    evidence->guanjia_phrase=additional_margin(s,nihao_guanjia_guard_weights,
                                               nihao_guanjia_guard_bias);
    evidence->guanjia_prefix=additional_margin(s,guanjia_prefix_weights,
                                               guanjia_prefix_bias);
#ifdef LX06_OWW_SUFFIX_GATE
    for (unsigned word=0;word<2;++word) {
        float margin=oww_suffix_bias[word];
        for (unsigned g=OWW_SUFFIX_FIRST_GROUP;g<FEATURE_ROWS/2;++g) {
            const float *frame=s->features+2*g*EMB;
            const float *weights=oww_suffix_weight[word]+(g-OWW_SUFFIX_FIRST_GROUP)*EMB;
            for (unsigned n=0;n<EMB;++n)
                margin+=weights[n]*(frame[n]+frame[EMB+n])*.5f;
        }
        evidence->suffix[word]=margin;
    }
#ifdef LX06_OWW_TEMPORAL_PREFIX
    const float *p=s->features+(FEATURE_ROWS-5)*EMB;
    float prefix=oww_nihao_prefix_bias;
    for (unsigned n=0;n<EMB;++n) {
        prefix+=oww_nihao_prefix_weight[n]*(p[n]+p[EMB+n])*.5f;
        prefix+=oww_nihao_prefix_weight[EMB+n]*(p[2*EMB+n]+p[3*EMB+n])*.5f;
        prefix+=oww_nihao_prefix_weight[2*EMB+n]*p[4*EMB+n];
    }
    evidence->nihao_prefix=prefix;
#endif
#ifdef LX06_OWW_ALIGNED_WORDS
    const float *edge=s->features+(FEATURE_ROWS-1)*EMB;
    float normalized[EMB],sum=0.f;
    for (unsigned n=0;n<EMB;++n) {
        float v=(edge[n]-oww_aligned_center[n])*oww_aligned_scale[n];
        normalized[n]=v;
        sum+=v*v;
    }
    const float gain=300.f/fmaxf(.1f,sqrtf(sum));
    for (unsigned n=0;n<EMB;++n) {
        float v=normalized[n]*gain;
        evidence->aligned[n]=(int8_t)lrintf(fmaxf(-127.f,fminf(127.f,v)));
    }
#endif
#endif
    evidence->xiaozhi_phrase=oww_phrase_margin(s,0,1);
    evidence->xiaozhi_contrast=additional_margin(s,xiaozhi_contrast_weights,
                                                xiaozhi_contrast_bias);
}
#endif

int oww_additional_match(const struct openwakeword *s,unsigned word)
{
#ifdef LX06_OWW_GUANJIA_CONTRAST
    /* The contrast head already scores the whole phrase against the other
     * wake word and short conversational near misses. */
    (void)s;
    (void)word;
    return 1;
#else
    return word!=OWW_NIHAO_GUANJIA ||
        additional_margin(s,nihao_guanjia_guard_weights,nihao_guanjia_guard_bias)>=0.f;
#endif
}
#endif

#ifdef LX06_OWW_JOINT_PHRASE_HEAD
#include "joint-phrase-weights.inc"

void oww_joint_phrase_scores(const struct openwakeword *s, float scores[2])
{
    enum { GROUPS=FEATURE_ROWS/2, INPUT_SIZE=GROUPS*EMB };
    scores[0]=scores[1]=0.f;
    if (s->hops<FEATURE_ROWS) return;
    int16_t input[INPUT_SIZE];
    for (unsigned group=0;group<GROUPS;++group) {
        const float *frame=s->features+2*group*EMB;
        for (unsigned i=0;i<EMB;++i) {
            float v=(frame[i]+frame[EMB+i])*16.f;
            input[group*EMB+i]=(int16_t)lrintf(fminf(4095.f,fmaxf(-4095.f,v)));
        }
    }
    float hidden[OWW_JOINT_HIDDEN];
    for (unsigned row=0;row<OWW_JOINT_HIDDEN;++row) {
        int32_t sum=0;
        for (unsigned i=0;i<INPUT_SIZE;++i) sum+=input[i]*oww_joint_weights[row][i];
        hidden[row]=fmaxf(0.f,oww_joint_bias[row]+oww_joint_scale[row]*sum);
    }
    float logits[3];
    for (unsigned label=0;label<3;++label) {
        float score=oww_joint_out_bias[label];
        for (unsigned i=0;i<OWW_JOINT_HIDDEN;++i) score+=oww_joint_out_weights[label][i]*hidden[i];
        logits[label]=score;
    }
    for (unsigned label=0;label<2;++label)
        scores[label]=1.f/(1.f+expf(logits[1-label]-logits[label])+expf(logits[2]-logits[label]));
}
#endif

#ifdef LX06_OWW_ALIGNED_WORDS
static float alignment_distance(const int8_t query[][96],unsigned n,
                                const struct oww_aligned_example *example)
{
    enum { LIMIT=35 };
    const unsigned m=example->length;
    float left[LIMIT],right[LIMIT];
    unsigned steps_left[LIMIT]={0},steps_right[LIMIT]={0};
    for (unsigned j=0;j<=m;++j) left[j]=j<=2 ? .2f*j : 1000.f;
    float best=1000.f;
    for (unsigned i=1;i<=n;++i) {
        right[0]=i<=2 ? .2f*i : 1000.f;
        steps_right[0]=0;
        const unsigned start=i/2>3 ? i/2-3 : 1;
        const unsigned stop=2*i+4<m ? 2*i+4 : m;
        for (unsigned j=1;j<start && j<=m;++j) right[j]=1000.f;
        for (unsigned j=start;j<=stop;++j) {
            const int8_t *ref=oww_aligned_examples[example->offset+j-1];
            const int8_t *frame=query[i-1];
            int dot=0;
            for (unsigned k=0;k<EMB;++k) dot+=(int)frame[k]*ref[k];
            float edge=left[j-1];
            unsigned steps=steps_left[j-1];
            if (left[j]+.09f<edge) {edge=left[j]+.09f;steps=steps_left[j];}
            if (right[j-1]+.09f<edge) {edge=right[j-1]+.09f;steps=steps_right[j-1];}
            right[j]=1.f-(float)dot/90000.f+edge;
            steps_right[j]=steps+1;
            if ((j==m && i+2>=n) || (i==n && j+2>=m)) {
                float score=(right[j]+.10f*(n-i+m-j))/(float)steps_right[j];
                if (score<best) best=score;
            }
        }
        for (unsigned j=stop+1;j<=m;++j) right[j]=1000.f;
        memcpy(left,right,(m+1)*sizeof(*left));
        memcpy(steps_left,steps_right,(m+1)*sizeof(*steps_left));
    }
    return best;
}

static void alignment_scores(const int8_t frames[][96], unsigned count,
                             unsigned first, unsigned last, unsigned step, float best[3])
{
    best[0]=best[1]=best[2]=1000.f;
    if (count<8) return;
    for (unsigned offset=first;offset<=last;offset+=step) {
        const unsigned n=offset<count ? offset : count;
        for (unsigned i=0;i<sizeof(oww_aligned_table)/sizeof(oww_aligned_table[0]);++i) {
            const struct oww_aligned_example *example=oww_aligned_table+i;
            if (example->length>2*n+3 || n>2*example->length+3) continue;
            const float d=alignment_distance(frames+count-n,n,example);
            if (d<best[example->group]) best[example->group]=d;
        }
        if (n==count) break;
    }
}

int oww_alignment_accept(const int8_t frames[][96],unsigned count,unsigned age,unsigned word)
{
    const unsigned wanted=word==0 ? 0u : 1u;
    float best[3];
    alignment_scores(frames,count,age+7,age+13,3,best);
    return best[wanted]+.045f<best[2] && best[wanted]+.012f<best[1-wanted];
}

#ifdef LX06_OWW_JOINT_RESCUE
int oww_alignment_rescue(const int8_t frames[][96], unsigned count, unsigned label,
                         float against_other_word, float against_ordinary_speech)
{
    float best[3];
    alignment_scores(frames,count,10,24,4,best);
    return best[label]+against_ordinary_speech<best[2] &&
           best[label]+against_other_word<best[1-label];
}
void oww_alignment_gaps_fast(const int8_t frames[][96], unsigned count, unsigned label,
                             float *against_other_word, float *against_ordinary_speech)
{
    float best[3];
    alignment_scores(frames,count,6,24,4,best);
    *against_other_word=best[1-label]-best[label];
    *against_ordinary_speech=best[2]-best[label];
}
#endif
#endif

void oww_predict_mask(struct openwakeword *s,const int16_t input[OWW_HOP],
                      unsigned mask,float result[OWW_MODELS])
{
    float next[MEL_HOP*MELS],peak=-100.f;
    for (unsigned i=0;i<OWW_HOP;++i) s->raw[AUDIO_TAIL+i]=input[i];
    for (unsigned i=0;i<MEL_HOP;++i) mel_frame(s,s->raw+160*i,next+i*MELS);
    memmove(s->raw,s->raw+OWW_HOP,AUDIO_TAIL*sizeof(float));
    for (unsigned i=0;i<MEL_HOP*MELS;++i) {
        next[i]=log10f(fmaxf(next[i],1e-10f));
        peak=fmaxf(peak,next[i]);
    }
    memmove(s->mel,s->mel+MEL_HOP*MELS,(MEL_ROWS-MEL_HOP)*MELS*sizeof(float));
    for (unsigned i=0;i<MEL_HOP*MELS;++i)
        s->mel[(MEL_ROWS-MEL_HOP)*MELS+i]=fmaxf(next[i],peak-8.f)+2.f;
#ifdef LX06_OWW_LONG_PHRASE
    memmove(s->earlier_features,s->earlier_features+EMB,7*EMB*sizeof(float));
    memcpy(s->earlier_features+7*EMB,s->features,EMB*sizeof(float));
#endif
    memmove(s->features,s->features+EMB,(FEATURE_ROWS-1)*EMB*sizeof(float));
    memcpy(s->features+(FEATURE_ROWS-1)*EMB,embedding(s),EMB*sizeof(float));
    if (s->hops<FEATURE_ROWS) ++s->hops;

    memset(result,0,OWW_MODELS*sizeof(float));
    if (s->hops<FEATURE_ROWS) return;
#ifdef OWW_NIHAO
    if (mask&1u) result[0]=nh_score(&s->nihao,s->features);
    const unsigned first=1;
#else
    const unsigned first=0;
#endif
    for (unsigned i=first;i<OWW_CORE_MODELS;++i)
        if ((mask&(1u<<i)) && oww_model_active(i) && !oww_additional_model(i))
            result[i]=score(s->heads[i],s->features);
#ifdef LX06_OWW_EXTRA
    if (s->extra_mapped)
        for (unsigned i=OWW_CORE_MODELS;i<OWW_ORIGINAL_EXTRA_END;++i)
            if ((mask&(1u<<i)) && oww_model_active(i)) result[i]=score(s->heads[i],s->features);
#endif
#ifdef LX06_OWW_EXTENDED
    if (s->additional_mapped) {
        for (unsigned i=OWW_ADDITIONAL_FIRST;i<OWW_MODELS;++i)
            if ((mask&(1u<<i)) && oww_additional_model(i))
#ifdef LX06_OWW_GUANJIA_CONTRAST
                result[i]=1.f/(1.f+expf(-3.f*additional_margin(s,guanjia_contrast_weights,guanjia_contrast_bias)));
#else
                result[i]=score(s->heads[i],s->features);
#endif
    }
#endif
    if (result[1]>=.5f) result[1]=score(s->verifier,s->features);
}

void oww_predict(struct openwakeword *s,const int16_t input[OWW_HOP],float result[OWW_MODELS])
{
    oww_predict_mask(s,input,(1u<<OWW_MODELS)-1,result);
}

#if (defined(LX06_OWW_NEAR_SWITCH) && defined(OWW_NIHAO)) || defined(LX06_OWW_EXTRA_VERIFIERS)
#include "phrase-verifier.inc"
#endif
