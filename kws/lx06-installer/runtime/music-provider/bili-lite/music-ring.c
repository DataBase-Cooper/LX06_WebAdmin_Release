#define _POSIX_C_SOURCE 200809L
#include <errno.h>
#include <fcntl.h>
#include <math.h>
#include <signal.h>
#include <stdio.h>
#include <sys/file.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#ifdef __arm__
extern int __fxstat(int, int, struct stat *);
extern int __lxstat(int, const char *, struct stat *);
#define stock_fstat(fd, st) __fxstat(3, (fd), (st))
#define stock_lstat(path, st) __lxstat(3, (path), (st))
#else
#define stock_fstat(fd, st) fstat((fd), (st))
#define stock_lstat(path, st) lstat((path), (st))
#endif

#define STATE "/tmp/lx06-online-music/"
#define LEASE "/tmp/lx06-dialog-led/lease"
#define LED "/sys/bus/i2c/drivers/AW20054/0-003a/led_rgb"
enum { FRAME_MS=80, FADE=20, DARK=10, CYCLE=2*FADE+DARK, HEARTBEAT_MS=2300 };
static volatile sig_atomic_t stopping;

static void halt(int signal) { (void)signal; stopping=1; }
static long long millis(struct timespec t) { return 1000LL*t.tv_sec+t.tv_nsec/1000000; }
static long long now(clockid_t clock) {
    struct timespec t;
    return clock_gettime(clock,&t)==0 ? millis(t) : -1;
}

static int owned_file(const char *path, int flags) {
    struct stat st;
    int fd=open(path, flags|O_CLOEXEC|O_NOFOLLOW|O_NONBLOCK, 0600);
    if (fd>=0 && (stock_fstat(fd,&st)<0 || !S_ISREG(st.st_mode) || st.st_uid!=geteuid())) {
        close(fd); return -1;
    }
    return fd;
}

static int exists(const char *path) { return access(path,F_OK)==0; }

static int recent(const char *path, int max_age) {
    struct stat st;
    if (stock_lstat(path,&st)<0 || !S_ISREG(st.st_mode) || st.st_uid!=geteuid()) return 0;
    long long stamp=now(CLOCK_REALTIME), age=stamp-millis(st.st_mtim);
    return stamp>=0 && age>=-100 && age<=max_age;
}

static int silent(void) {
    char b=0;
    int fd=owned_file("/tmp/silent.flag",O_RDONLY);
    if (fd>=0) { (void)read(fd,&b,1); close(fd); }
    return b=='1';
}

static int dialogue(void) {
    return exists("/tmp/lx06-music-duck/levels") ||
           exists("/tmp/lx06-music-duck/stock-levels") ||
           ((exists(STATE "public-a.pcm") || exists(STATE "public-b.pcm")) &&
            recent(STATE "pcm-stock-focus",120000)) ||
           recent("/tmp/lx06-official-wake",1300);
}

static int frame(int fd, int r, int g, int b) {
    for (int i=0;i<18;i++) {
        char buf[20];
        int n=snprintf(buf,sizeof(buf),"%d 0x%02x%02x%02x\n",i,r,g,b);
        if (write(fd,buf,(size_t)n)!=n) return -1;
    }
    return 0;
}

/* Bounded diagnostics for QA. The render loop spawns no subprocesses. */
static void phase(const char *name) {
    int fd=owned_file(STATE "ring-phase",O_WRONLY|O_CREAT);
    if (fd>=0) {
        char buf[64];
        int n=snprintf(buf,sizeof(buf),"%s %lld\n",name,now(CLOCK_MONOTONIC));
        if (write(fd,buf,(size_t)n)==n) (void)ftruncate(fd,n);
        close(fd);
    }
}

int main(int argc, char **argv) {
    (void)argv;
    if (argc!=1) return 2;
    struct sigaction action={.sa_handler=halt};
    sigemptyset(&action.sa_mask);
    sigaction(SIGTERM,&action,NULL); sigaction(SIGINT,&action,NULL);
    const pid_t parent=getppid();
    char ready[96], yield[96];
    snprintf(ready,sizeof(ready),STATE "ring-ready.%ld",(long)parent);
    snprintf(yield,sizeof(yield),STATE "ring-yield.%ld",(long)parent);
    int owner=owned_file(STATE "ring-render.lock",O_RDWR|O_CREAT);
    int lease=owned_file(LEASE,O_RDWR);
    int fd=open(LED,O_WRONLY|O_CLOEXEC);
    if (owner<0 || lease<0 || fd<0 || parent<=1) return 2;
    /* procd may start the replacement before the old renderer is reaped. */
    for (int tries=0; flock(owner,LOCK_EX|LOCK_NB)<0; tries++) {
        if (tries==19 || stopping || getppid()!=parent) return 2;
        const struct timespec pause={0,75000000L};
        nanosleep(&pause,NULL);
    }
    int step=0, painted=0, suspended=0, rc=0, last_rgb=-1;
    long long deadline=now(CLOCK_MONOTONIC);
    while (!stopping && getppid()==parent) {
        if (dialogue() || exists(yield)) {
            /* The next owner paints its own effect. Do not blank it. */
            painted=0; step=0;
        } else if (flock(lease,LOCK_EX|LOCK_NB)==0) {
            if (dialogue() || exists(yield)) {
                painted=0; step=0;
            } else if (!recent(ready,HEARTBEAT_MS) || silent()) {
                if (painted) (void)frame(fd,0,0,0);
                painted=0; step=0;
            } else {
                double level=0;
                if (step<FADE) level=(1+cos(step*3.141592653589793/FADE))/2;
                else if (step>=FADE+DARK) level=(1-cos((step-FADE-DARK)*3.141592653589793/FADE))/2;
                int r=(int)(248*level+0.5), g=(int)(216*level+0.5), b=(int)(250*level+0.5);
                int rgb=(r<<16)|(g<<8)|b;
                /* During the dark part of the breath the LEDs already hold
                 * the target colour. Keep timing and ownership checks, but
                 * avoid repeating 18 driver writes per identical frame. */
                if ((!painted || rgb!=last_rgb) && frame(fd,r,g,b)<0) rc=3;
                last_rgb=rgb;
                painted=1; suspended=0;
                if (step==0) phase("peak");
                if (step==FADE) phase("dark");
                if (step==FADE+DARK) phase("rising");
                step=(step+1)%CYCLE;
            }
            flock(lease,LOCK_UN);
        } else {
            last_rgb=-1;
        }
        /* An idle status check can briefly hold the lease too. Skip a frame
         * without restarting the cycle; actual dialogue resets it above. */
        if (!painted && !suspended) { phase("yield"); suspended=1; }
        if (rc) break;
        deadline+=FRAME_MS;
        long long current=now(CLOCK_MONOTONIC);
        if (deadline<=current) deadline=current+FRAME_MS;
        struct timespec delay={deadline/1000,(deadline%1000)*1000000L};
        while (!stopping && clock_nanosleep(CLOCK_MONOTONIC,TIMER_ABSTIME,&delay,NULL)==EINTR) {}
    }
    if (painted && !flock(lease,LOCK_EX|LOCK_NB) && !dialogue() && !exists(yield))
        (void)frame(fd,0,0,0);
    unlink(STATE "ring-phase");
    return rc;
}
