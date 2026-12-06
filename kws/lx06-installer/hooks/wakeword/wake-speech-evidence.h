/* A bounded, level-independent check on the exact scored 16 kHz window.
 * This is a rejection gate, not a speaker ID or a word recognizer. */
#ifndef LX06_WAKE_SPEECH_EVIDENCE_H
#define LX06_WAKE_SPEECH_EVIDENCE_H
#include <stdint.h>

#define WW_SPEECH_BLOCK 320
#define WW_SPEECH_MAX_BLOCKS 125
#define WW_SPEECH_MIN_AC_RMS 55

static double ww_ac_power(const int16_t *p) {
    int64_t sum=0, squares=0;
    for (int i=0; i<WW_SPEECH_BLOCK; ++i) {
        int x=p[i]; sum+=x; squares+=(int64_t)x*x;
    }
    double mean=(double)sum/WW_SPEECH_BLOCK;
    return (double)squares/WW_SPEECH_BLOCK-mean*mean;
}

static int ww_periodic(const int16_t *p, int *best_lag) {
    /* Average pairs, remove DC, and compare normalized lag correlations.
     * No gain is applied to capture or to the model's original features. */
    int x[WW_SPEECH_BLOCK/2],sum=0;
    for(int i=0;i<WW_SPEECH_BLOCK/2;++i) {
        x[i]=((int)p[2*i]+p[2*i+1])/2; sum+=x[i];
    }
    int mean=sum/(WW_SPEECH_BLOCK/2);
    for(int i=0;i<WW_SPEECH_BLOCK/2;++i) x[i]-=mean;
    double best=0.; int winner=0;
    for(int lag=19;lag<=87;++lag) {
        int64_t xy=0,xx=0,yy=0;
        for(int i=lag;i<WW_SPEECH_BLOCK/2;++i) {
            int a=x[i],b=x[i-lag]; xy+=(int64_t)a*b;
            xx+=(int64_t)a*a; yy+=(int64_t)b*b;
        }
        if(xy<=0 || !xx || !yy) continue;
        double corr=(double)xy*xy/((double)xx*yy);
        /* Prefer the first strong periodic peak over its multiples. */
        if(corr>best+.065) {best=corr; winner=lag;}
    }
    if(best<.48) return 0;
    *best_lag=winner;
    return 1;
}

/* Low-frequency rumble can have a varying, apparently periodic lag, even
 * after the stock noise suppressor. Require some speech-band energy in
 * the same periodic frames. This is only a rejection check: the MFCC input
 * and its thresholds stay untouched. */
static int ww_speech_band(const int16_t *p) {
    Complex bins[FFT_N] = {{0}};
    int sum=0;
    for (int i=0; i<WW_SPEECH_BLOCK; ++i) sum+=p[i];
    const double mean=(double)sum/WW_SPEECH_BLOCK;
    const double c=cos(2.0*PI_F/WW_SPEECH_BLOCK), s=sin(2.0*PI_F/WW_SPEECH_BLOCK);
    double re=1., im=0.;
    for (int i=0; i<WW_SPEECH_BLOCK; ++i) {
        bins[i].r=(p[i]-mean)*(.5-.5*re);
        double next=re*c-im*s;
        im=im*c+re*s;
        re=next;
    }
    fft(bins);
    double band=0., all=0.;
    for (int k=1; k<=FFT_N/2; ++k) {
        double power=bins[k].r*bins[k].r+bins[k].i*bins[k].i;
        all+=power;
        if (k*SAMPLE_RATE>=300*FFT_N && k*SAMPLE_RATE<=2500*FFT_N) band+=power;
    }
    return all>0. && band>=.12*all;
}

static int ww_speech_evidence(const int16_t *p,int samples) {
    int n=samples/WW_SPEECH_BLOCK;
    if(!p || n<25 || n>WW_SPEECH_MAX_BLOCKS) return 0;
    double levels[WW_SPEECH_MAX_BLOCKS], sorted[WW_SPEECH_MAX_BLOCKS];
    for(int i=0;i<n;++i) {
        double power=ww_ac_power(p+i*WW_SPEECH_BLOCK);
        levels[i]=power;
        int j=i;
        while(j>0 && sorted[j-1]>power) {sorted[j]=sorted[j-1];--j;}
        sorted[j]=power;
    }
    const double low=sorted[(n-1)/5], high=sorted[(n-1)*9/10];
    const double floor=WW_SPEECH_MIN_AC_RMS*WW_SPEECH_MIN_AC_RMS;
    /* Steady fan, DC, room hiss, and a broadband noise segment surrounded
     * by padding must not qualify just because their total RMS is high. */
    if(high<floor || high<3.2*low) return 0;
    double gate=high*.075;
    if(gate<floor) gate=floor;
    if(gate<2.2*low) gate=2.2*low;
    int active=0,first=-1,last=-1,periodic=0,lowlag=88,highlag=0;
    for(int i=0; i<n; ++i) if(levels[i]>=gate) {
        if(first<0) first=i;
        last=i; ++active;
    }
    /* Check first/last active position, not padded recording duration. */
    if(active<11 || last-first<16 || active*4<n) return 0;
    unsigned parts=0;
    int run=0, sustained=0;
    for(int i=first;i<=last;++i) {
        int lag=0;
        const int16_t *frame=p+i*WW_SPEECH_BLOCK;
        if(levels[i]<gate || !ww_periodic(frame,&lag) || !ww_speech_band(frame)) {
            run=0;
            continue;
        }
        if(++run>=3) sustained=1;
        ++periodic;
        parts|=1U<<((i-first)*3/(last-first+1));
        if(lag<lowlag) lowlag=lag;
        if(lag>highlag) highlag=lag;
        if(sustained && periodic>=5 && (parts&(parts-1)) && highlag-lowlag>=4) return 1;
    }
    return 0;
}
#endif
