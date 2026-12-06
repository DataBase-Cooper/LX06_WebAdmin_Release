#include <stdio.h>
#include "openwakeword.h"
int main(int argc,char **argv)
{
    if (argc!=2) return 2;
    struct openwakeword *s=oww_load(argv[1]);
    if (!s) return 3;
    int16_t pcm[OWW_HOP];
    unsigned i=0;
    while (fread(pcm,sizeof(*pcm),OWW_HOP,stdin)==OWW_HOP) {
        float scores[OWW_MODELS];
        oww_predict(s,pcm,scores);
        for (unsigned model=0;model<OWW_MODELS;++model)
            printf("%.7f%c",scores[model],model+1==OWW_MODELS ? '\n' : ' ');
        ++i;
    }
    oww_close(s);
    return ferror(stdin) || ferror(stdout) || !i ? 3 : 0;
}
