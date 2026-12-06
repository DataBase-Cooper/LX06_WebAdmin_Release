/* Offline policy slice only: no DATA, router, audio or keeper access. */
#include <assert.h>
#include <stdio.h>
#include <string.h>
#if __has_include("../hooks/xiaoai/official-forward-policy.h")
#include "../hooks/xiaoai/official-forward-policy.h"
#else
/* RED: model an unavailable implementation as rejection, not a route. */
enum of_result { OF_REJECT, OF_OFF, OF_OFFICIAL, OF_SCRIPT };
static enum of_result of_decide(int sw,int enabled,const char *name,int exists,int eligible) {
    (void)sw;(void)enabled;(void)name;(void)exists;(void)eligible;return OF_REJECT;
}
#endif
int main(void) {
    assert(of_decide(1,1,"official",0,0)==OF_OFFICIAL);
    assert(of_decide(1,1,"assistant.sh",1,1)==OF_SCRIPT);
    assert(of_decide(0,1,"assistant.sh",1,1)==OF_OFF);
    assert(of_decide(0,1,"official",0,0)==OF_OFF);
    assert(of_decide(1,0,"assistant.sh",1,1)==OF_REJECT);
    assert(of_decide(1,1,"missing.sh",0,0)==OF_REJECT);
    assert(of_decide(1,1,"disabled.sh",1,0)==OF_REJECT);
    assert(of_decide(1,1,"../bad.sh",1,1)==OF_REJECT);
    assert(of_decide(1,1,"",1,1)==OF_REJECT);
    assert(of_decide(1,1,NULL,1,1)==OF_REJECT);
    assert(of_decide(2,1,"assistant.sh",1,1)==OF_REJECT);
    assert(of_decide(1,2,"assistant.sh",1,1)==OF_REJECT);
    puts("official forward policy: PASS");
    return 0;
}
