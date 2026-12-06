/* Offline RED acceptance test for the actual native wake callbacks.
 * The selection file below is a PROPOSED fixture interface, not a claim that
 * production has implemented or agreed on this configuration path. No device,
 * live DATA, keeper, network or subprocess is touched. Pass a private scratch
 * directory as argv[1]. Exit 1 means the requested behavior is not implemented.
 */
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>

static char switch_path[1024], event_path[1024], request_path[1024];
static char session_path[1024], selection_path[1024];
#define LX06_OFFICIAL_FILE switch_path
#define LX06_NATIVE_EVENT event_path
#define LX06_NATIVE_REQUEST request_path
#define LX06_SESSION_FILE session_path
#include "../hooks/xiaoai/native-wake-bridge.c"

static int wakes, uploads;
static void stock_wake(void *ctx,unsigned event,float angle) {
    (void)ctx;(void)angle;if(event==1) wakes++;
}
static void stock_wuw(unsigned flags,const void *pcm,int bytes,unsigned offset,void *extra) {
    (void)flags;(void)pcm;(void)bytes;(void)offset;(void)extra;uploads++;
}
static int put(const char *path,const char *value) {
    FILE *f=fopen(path,"w"); if(!f)return -1;
    int ok=fputs(value,f)>=0; if(fclose(f))ok=0; return ok?0:-1;
}
static int check(const char *name,int expected_wakes,int expected_uploads) {
    unsigned char pcm[320]={0}; wakes=uploads=0;
    forward_wake(NULL,1,0.0f);
    forward_wuw(1,pcm,sizeof(pcm),0,NULL);
    int ok=wakes==expected_wakes && uploads==expected_uploads;
    printf("%s: %s (stock wake=%d, stock WUW=%d; expected %d,%d)\n",
           name,ok?"PASS":"FAIL",wakes,uploads,expected_wakes,expected_uploads);
    return !ok;
}
int main(int argc,char **argv) {
    if(argc!=2 || strlen(argv[1])>900){fprintf(stderr,"private scratch directory required\n");return 2;}
    char dir[1024];snprintf(dir,sizeof(dir),"%s/native-forward-XXXXXX",argv[1]);
    if(!mkdtemp(dir)){perror("mkdtemp");return 2;}
#define PATH(dest,leaf) snprintf(dest,sizeof(dest),"%s/" leaf,dir)
    PATH(switch_path,"switch"); PATH(event_path,"event"); PATH(request_path,"request");
    PATH(session_path,"session"); PATH(selection_path,"proposed-selection");
    callback=stock_wake;upload_wuw=stock_wuw;
    int failed=0;
    /* A missing selection explicitly means the existing stock path. */
    if(put(switch_path,"1"))return 2;
    failed+=check("enabled, default official",1,1);
    if(put(selection_path,"official\n"))return 2;
    failed+=check("enabled, explicit official",1,1);
    if(put(switch_path,"0"))return 2;
    failed+=check("disabled, explicit official",0,0);
    unlink(selection_path);
    failed+=check("disabled, default official",0,0);
    if(put(selection_path,"missing-script.sh\n"))return 2;
    failed+=check("disabled, unavailable selection",0,0);
    if(put(switch_path,"1"))return 2;
    /* No installed destination exists in this fixture. Rejection must not
     * silently hand the wake or WUW to stock. This is intentionally RED until
     * trusted persisted selection and atomic dispatch admission exist. */
    failed+=check("enabled, unavailable selection: no stock fallback",0,0);
    unlink(switch_path);unlink(event_path);unlink(request_path);
    unlink(session_path);unlink(selection_path);rmdir(dir);
    return failed?1:0;
}
