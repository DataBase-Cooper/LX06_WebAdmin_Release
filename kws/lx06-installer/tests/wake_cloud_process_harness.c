/* Disposable host fixture: exercise the real included detector/helper path. */
#define _POSIX_C_SOURCE 200809L
#include <assert.h>
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
static int16_t cloud_fixture_sample(int i) {
    if (!getenv("CLOUD_PROCESS_DECISION_VERDICT")) return (int16_t)(i%317);
    double t=i/16000.;
    if(t<.08 || t>=1.62) return 0;
    double env=.12+.88*pow(sin(12.566370614*t),2);
    double phase=6.283185307*(145*t+21*t*t+2*sin(8*t));
    return (int16_t)(env*(4500*sin(phase)+3100*sin(2*phase)));
}
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stdarg.h>
#include <stdio.h>
#include <string.h>
#include <sys/resource.h>
#include <sys/socket.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#if defined(CLOUD_PROCESS_CODEC_CANCEL) || defined(CLOUD_PROCESS_CODEC_ODD)
#ifdef CLOUD_PROCESS_CODEC_ODD
static ssize_t odd_read(int fd,void *buffer,size_t count) {
    /* A legal byte-stream read need not end on a PCM sample boundary. */
    return read(fd,buffer,count>1023 ? 1023 : count);
}
#define read odd_read
#endif
#define main original_codec_main
#include "wake_cloud_asr.c"
#undef main
#undef read
#ifdef CLOUD_PROCESS_CODEC_ODD
int main(int argc,char **argv) {return original_codec_main(argc,argv);}
#else
int main(void) {
    int pair[2]; assert(!socketpair(AF_UNIX,SOCK_SEQPACKET,0,pair));
    char packet[1024]={0};
    while(send(pair[0],packet,sizeof(packet),MSG_DONTWAIT|MSG_NOSIGNAL)>0) {}
    assert(errno==EAGAIN || errno==EWOULDBLOCK);
    asr_fd=pair[0]; stop(SIGTERM); return 99;
}
#endif
#elif defined(CLOUD_PROCESS_HELPER)
static int cancel_fd = -1;
static void cancelled(int sig) {
    (void)sig;
    if (cancel_fd >= 0) { char marker = 'C'; (void)write(cancel_fd, &marker, 1); }
    _exit(3);
}
static void pause_ms(int ms) {
    struct timespec delay = {ms / 1000, (ms % 1000) * 1000000L};
    while (nanosleep(&delay, &delay) && errno == EINTR) {}
}
static void official(void) {
    const char *path = getenv("LX06_WAKE_NATIVE");
    assert(path);
    FILE *f = fopen(path, "w"); assert(f);
    assert(fputs("official 1 1\n", f) >= 0); assert(!fclose(f));
}
int main(int argc, char **argv) {
    assert(argc == 4 && atoi(argv[2]) >= 200);
    int expected_samples = atoi(argv[3]);
    assert(expected_samples == 28800 || expected_samples == 40000);
    const char *mode = getenv("CLOUD_PROCESS_MODE"); assert(mode);
    const char *marker = getenv("CLOUD_PROCESS_CANCEL");
    if (marker) { cancel_fd = open(marker, O_WRONLY | O_CREAT | O_TRUNC, 0600); assert(cancel_fd >= 0); }
    if (!strcmp(mode, "blocked-input") || !strcmp(mode, "blocked-output") || !strcmp(mode, "nonexit"))
        assert(signal(SIGTERM, SIG_IGN) != SIG_ERR);
    else assert(signal(SIGTERM, cancelled) != SIG_ERR);
    if (!strcmp(mode, "blocked-input")) { pause_ms(3000); return 2; }
    if (!strcmp(mode, "closed-input")) { close(0); return 2; }
    if (!strcmp(mode, "cancel-input")) { official(); pause_ms(3000); return 2; }
    unsigned char pcm[80000]; size_t used = 0;
    for (;;) {
        unsigned char buf[1024];
        ssize_t n = read(0, buf, !strcmp(mode, "slow-input") ? 256 : sizeof(buf));
        if (!n) break;
        if (n < 0 && errno == EINTR) continue;
        assert(n > 0 && used + (size_t)n <= sizeof(pcm));
        memcpy(pcm + used, buf, (size_t)n); used += (size_t)n;
        if (!strcmp(mode, "slow-input")) pause_ms(1);
    }
    assert(used == (size_t)expected_samples * 2);
    for (size_t i = 0; i < used / 2; i++) {
        int16_t sample = (int16_t)(pcm[2*i] | ((int)pcm[2*i+1] << 8));
        assert(sample == cloud_fixture_sample(i));
    }
    if (!strcmp(mode, "cancel-output")) { official(); pause_ms(3000); return 2; }
    if (!strcmp(mode, "cancel-final")) { official(); puts("小智小智"); return 0; }
    if (!strcmp(mode, "router-final")) {
        FILE *f=fopen(getenv("LX06_WAKE_ROUTER_STATE"),"w");assert(f);
        assert(fputs("recognize\n",f)>=0);assert(!fclose(f));puts("小智小智");return 0;
    }
    if (!strcmp(mode, "cooperative")) { pause_ms(3000); return 2; }
    if (!strcmp(mode, "blocked-output")) { close(1); pause_ms(3000); return 2; }
    if (!strcmp(mode, "slow-final")) pause_ms(1100);
    if (!strcmp(mode, "late")) pause_ms(atoi(argv[2]) + 100);
    if (!strcmp(mode, "fragment")) {
        const char text[] = "小智小智\n";
        for (size_t i = 0; i < sizeof(text)-1; i++) { assert(write(1, text+i, 1) == 1); pause_ms(2); }
        return 0;
    }
    if (!strcmp(mode, "oversized")) { for (int i=0; i<600; i++) assert(write(1,"x",1)==1); return 0; }
    if (!strcmp(mode, "nul")) { assert(write(1, "a\0b\n", 4) == 4); return 0; }
    if (!strcmp(mode, "multiline")) { puts("小智\n豆包"); return 0; }
    if (!strcmp(mode, "empty")) { puts(""); return 0; }
    if (!strcmp(mode, "eof")) { assert(write(1,"小智小智",12)==12); return 0; }
    if (!strcmp(mode, "bad-exit")) { puts("小智小智"); return 2; }
    if (!strcmp(mode, "cancel-exit")) return 3;
    if (!strcmp(mode, "budget-exit")) return 4;
    if (!strcmp(mode, "crash")) { kill(getpid(), SIGKILL); return 2; }
    puts("小智小智"); fflush(stdout);
    if (!strcmp(mode, "nonexit")) pause_ms(3000);
    return 0;
}
#else
static const char *fault;
static int observed_send_eagain, observed_partial;
static int injected_send, injected_poll, injected_recv;
static int fixture_socketpair(int domain, int type, int protocol, int pair[2]) {
    if (fault && !strcmp(fault,"socket")) { errno=EMFILE; return -1; }
    if (socketpair(domain,type,protocol,pair)) return -1;
    /* Deliberately force backpressure below the 57.6KB request size. */
    int size=1024; assert(!setsockopt(pair[0],SOL_SOCKET,SO_SNDBUF,&size,sizeof(size)));
    return 0;
}
static int fixture_fcntl(int fd, int cmd, ...) {
    if (fault && ((!strcmp(fault,"getfl") && cmd==F_GETFL) ||
                  (!strcmp(fault,"setfl") && cmd==F_SETFL))) { errno=EIO; return -1; }
    if (cmd==F_GETFL) return fcntl(fd,cmd);
    va_list args; va_start(args,cmd); int arg=va_arg(args,int); va_end(args);
    return fcntl(fd,cmd,arg);
}
static pid_t fixture_fork(void) {
    if (fault && !strcmp(fault,"fork")) {errno=EAGAIN;return -1;}
    return fork();
}
static int fixture_setsockopt(int fd,int level,int opt,const void *value,socklen_t size) {
    if(fault && !strcmp(fault,"buffer")) {errno=ENOBUFS;return -1;}
    return setsockopt(fd,level,opt,value,size);
}
static ssize_t fixture_send(int fd,const void *buf,size_t n,int flags) {
    if(fault && !strcmp(fault,"send-eintr") && !injected_send++) {errno=EINTR;return -1;}
    if(fault && !strcmp(fault,"send-error")) {errno=EIO;return -1;}
    ssize_t got=send(fd,buf,n,flags);
    if (got<0 && (errno==EAGAIN || errno==EWOULDBLOCK)) observed_send_eagain++;
    if (got>0 && (size_t)got<n) observed_partial++;
    return got;
}
static ssize_t fixture_recv(int fd,void *buf,size_t n,int flags) {
    if(fault && !strcmp(fault,"recv-eintr") && !injected_recv++) {errno=EINTR;return -1;}
    if(fault && !strcmp(fault,"recv-error")) {errno=EIO;return -1;}
    return recv(fd,buf,n,flags);
}
static int fixture_poll(struct pollfd *fds,nfds_t n,int wait) {
    if(fault && !strcmp(fault,"poll-eintr") && !injected_poll++) {errno=EINTR;return -1;}
    if(fault && !strcmp(fault,"poll-error")) {errno=EIO;return -1;}
    return poll(fds,n,wait);
}
#define socketpair fixture_socketpair
#define fcntl fixture_fcntl
#define fork fixture_fork
#define send fixture_send
#define setsockopt fixture_setsockopt
#define recv fixture_recv
#define poll fixture_poll
#define main original_detector_main
#include "wakeword_template.c"
#undef main
#undef socketpair
#undef fcntl
#undef fork
#undef send
#undef setsockopt
#undef recv
#undef poll
static int fd_count(void) {
    DIR *d=opendir("/proc/self/fd"); assert(d); int n=0;
    while(readdir(d)) n++;
    assert(!closedir(d)); return n;
}
int main(int argc,char **argv) {
    assert(argc==5);
    fault=getenv("CLOUD_PROCESS_FAULT");
    int expected=atoi(argv[1]), cap=atoi(argv[2]), rounds=atoi(argv[3]);
    int closed_stdio=atoi(argv[4]);
    if(closed_stdio) {close(0);close(1);}
    int initial=fd_count(), largest=0, pending_count=0;
    int16_t clip[WAKE_CLOUD_MAX_SAMPLES], block[BLOCK_SAMPLES]={0};
    int direct_samples=getenv("CLOUD_PROCESS_LONG_CLIP") ? WAKE_CLOUD_MAX_SAMPLES : 28800;
    for(int i=0;i<WAKE_CLOUD_MAX_SAMPLES;i++) clip[i]=cloud_fixture_sample(i);
    char text[512];
    int invalid_elapsed=-1;
    assert(p05_verify_clip(NULL,28800,text,160,&invalid_elapsed)==-1 && !text[0] && !invalid_elapsed);
    for(int i=0;i<2;i++) assert(p05_verify_clip(clip,i ? WAKE_CLOUD_MAX_SAMPLES+1 : 7999,text,160,NULL)==-1 && !text[0]);
    assert(p05_verify_clip(clip,28800,NULL,160,NULL)==-1);
    text[0]='!'; assert(p05_verify_clip(clip,28800,text,1,NULL)==-1 && text[0]=='!');
    for(int i=0;i<rounds;i++) {
        int elapsed=-1;
        struct sigaction before, after;
        assert(!sigaction(SIGPIPE,NULL,&before));
        memset(text,'!',sizeof(text));
        const char *route=getenv("CLOUD_PROCESS_DECISION_VERDICT");
        if(route) {
            Model models[2]={0};
            strcpy(models[0].label,"alpha");strcpy(models[1].label,"beta");
            float scores[2]={.18f,.22f}, rms[2]={1200,1200}, gates[2]={.24f,.24f};
            const char *tie=getenv("CLOUD_PROCESS_TIE");
            if(tie) scores[1]=.181f;
            float trails[2][3]={{.18f,.18f,.18f},{.22f,.22f,.22f}};
            /* The recognized clip wraps across the history ring and ends
             * before the arbitration wait. The helper validates every sample. */
            for (unsigned pos=0; pos<P05_HISTORY_SAMPLES-10*BLOCK_SAMPLES; pos+=BLOCK_SAMPLES)
                p05_ring_push(block);
            for (int pos=0; pos<28800; pos+=BLOCK_SAMPLES) p05_ring_push(clip+pos);
            int end_ms=(int)(p05_stream_end/(SAMPLE_RATE/1000));
            int wins[2]={28800,28800}, ends[2]={end_ms,end_ms};
            for(int wait=0; wait<8; wait++) p05_ring_push(block);
            int cooldown=0, used=28800;
            p05_decide(models,2,scores,rms,wins,trails,ends,gates,used,(int)(p05_stream_end/BLOCK_SAMPLES),&cooldown,&used);
            if ((tie && !strcmp(tie,"reject")) || !strcmp(route,"timeout") ||
                !strcmp(route,"cancelled") || !strcmp(route,"unconfirmed")) {
                assert(!p05_ev.dispatched[0] && cooldown==0 && used==28800);
            } else {
                const char *winner=tie ? tie : "alpha";
                assert(!strcmp(p05_ev.dispatched,winner));
                assert(cooldown==75 && !used);
            }
            assert(!strcmp(p05_ev.verdict,route));
            elapsed=p05_ev.elapsed_ms;
        } else {
            int rc=p05_verify_clip(clip,direct_samples,text,cap,&elapsed);
            assert(rc==expected);
            if(rc==1) assert(!strcmp(text,"小智小智"));
            else assert(!text[0]);
        }
        if(elapsed>largest) largest=elapsed;
        assert(elapsed>=0 && elapsed<=WAKE_CLOUD_BUDGET_MS+200);
        assert(!sigaction(SIGPIPE,NULL,&after));
        assert(before.sa_handler==after.sa_handler);
        pending_count += p05_cloud_pending>0;
        struct timespec reap_start; assert(!clock_gettime(CLOCK_MONOTONIC,&reap_start));
        while(p05_cloud_pending && p05_cloud_elapsed(&reap_start)<1000) {
            p05_ring_push(block); poll(NULL,0,1);
        }
        assert(!p05_cloud_pending);
        int status; assert(waitpid(-1,&status,WNOHANG)==-1 && errno==ECHILD);
        assert(fd_count()==initial);
    }
    if(!closed_stdio) printf("%d %d %d %d %d\n",largest,observed_partial,observed_send_eagain,pending_count,rounds);
    return 0;
}
#endif
