#define _POSIX_C_SOURCE 200809L
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdio.h>
#include <string.h>
#include <sys/file.h>
#include <sys/resource.h>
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
/* 160ms frame cadence + 5.44s serene breathing cycle cuts AW20054 I2C traffic by ~67%
 * while keeping smooth frosted-ring transitions and zero libm overhead. */
enum {
    FRAME_MS = 160,
    IDLE_FRAME_MS = 240,
    FADE = 12,
    DARK = 10,
    CYCLE = 2 * FADE + DARK,
    HEARTBEAT_MS = 3200,
    MIN_RGB_DELTA = 8
};

/* Precomputed cosine easing table (0..256) for FADE=12: (1 + cos(pi*k/12)) * 128 */
static const unsigned short BREATH_LUT[FADE + 1] = {
    256, 252, 239, 219, 192, 161, 128, 95, 64, 37, 17, 4, 0
};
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

static int recent_at(const char *path, int max_age, long long stamp) {
    struct stat st;
    if (stamp<0 || stock_lstat(path,&st)<0 || !S_ISREG(st.st_mode) || st.st_uid!=geteuid()) return 0;
    long long age=stamp-millis(st.st_mtim);
    return age>=-100 && age<=max_age;
}

static int silent_cached(unsigned tick) {
    static int cached = 0;
    if ((tick & 7u) == 0) {
        char b=0;
        int fd=owned_file("/tmp/silent.flag",O_RDONLY);
        if (fd>=0) { (void)read(fd,&b,1); close(fd); }
        cached = (b=='1');
    }
    return cached;
}

static int dialogue(long long rt_now) {
    return exists("/tmp/lx06-music-duck/levels") ||
           exists("/tmp/lx06-music-duck/stock-levels") ||
           recent_at(STATE "pcm-wake-duck", 1500, rt_now) ||
           recent_at("/tmp/lx06-native-wake", 1500, rt_now) ||
           ((exists(STATE "public-a.pcm") || exists(STATE "public-b.pcm")) &&
            recent_at(STATE "pcm-stock-focus", 120000, rt_now)) ||
           recent_at("/tmp/lx06-official-wake", 1300, rt_now);
}

static int frame(int fd, int r, int g, int b) {
    static const char hex[] = "0123456789abcdef";
    char buf[16];
    /* Pre-fill "XX 0xRRGGBB\n" once; only LED index prefix changes across 0..17. */
    char tail[10];
    tail[0] = ' '; tail[1] = '0'; tail[2] = 'x';
    tail[3] = hex[(r >> 4) & 0xf]; tail[4] = hex[r & 0xf];
    tail[5] = hex[(g >> 4) & 0xf]; tail[6] = hex[g & 0xf];
    tail[7] = hex[(b >> 4) & 0xf]; tail[8] = hex[b & 0xf];
    tail[9] = '\n';
    for (int i=0; i<18; i++) {
        size_t len;
        if (i < 10) {
            buf[0] = (char)('0' + i);
            memcpy(buf + 1, tail, 10);
            len = 11;
        } else {
            buf[0] = '1';
            buf[1] = (char)('0' + (i - 10));
            memcpy(buf + 2, tail, 10);
            len = 12;
        }
        if (write(fd, buf, len) != (ssize_t)len) return -1;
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

static int rgb_delta(int a, int b) {
    int dr = ((a >> 16) & 0xff) - ((b >> 16) & 0xff);
    int dg = ((a >> 8) & 0xff) - ((b >> 8) & 0xff);
    int db = (a & 0xff) - (b & 0xff);
    if (dr < 0) dr = -dr;
    if (dg < 0) dg = -dg;
    if (db < 0) db = -db;
    return dr + dg + db;
}

int main(int argc, char **argv) {
    (void)argv;
    if (argc!=1) return 2;
    /* Run LED breathing at low CPU priority so audio and wakeword never stall. */
    (void)setpriority(PRIO_PROCESS, 0, 10);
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
    unsigned tick=0;
    long long deadline=now(CLOCK_MONOTONIC);
    while (!stopping && getppid()==parent) {
        long long rt_now = now(CLOCK_REALTIME);
        int idle_mode = 0;
        if (dialogue(rt_now) || exists(yield)) {
            /* The next owner paints its own effect. Do not blank it. */
            painted=0; step=0; last_rgb=-1; idle_mode=1;
        } else if (flock(lease,LOCK_EX|LOCK_NB)==0) {
            if (!recent_at(ready,HEARTBEAT_MS,rt_now) || silent_cached(tick)) {
                if (painted) (void)frame(fd,0,0,0);
                painted=0; step=0; last_rgb=-1; idle_mode=1;
            } else {
                unsigned level = 0;
                if (step <= FADE) level = BREATH_LUT[step];
                else if (step >= FADE + DARK) level = BREATH_LUT[CYCLE - step];
                int r = (int)((248u * level + 128u) >> 8);
                int g = (int)((216u * level + 128u) >> 8);
                int b = (int)((250u * level + 128u) >> 8);
                int rgb = (r << 16) | (g << 8) | b;
                /* Skip imperceptible near-peak/near-dark steps while always painting
                 * exact peak (step==0), exact dark (rgb==0), and first painted frame. */
                int must_paint = !painted || (rgb == 0 && last_rgb != 0) ||
                                 (step == 0 && rgb != last_rgb) ||
                                 (last_rgb < 0) || (rgb_delta(rgb, last_rgb) >= MIN_RGB_DELTA);
                if (must_paint && (!painted || rgb != last_rgb)) {
                    if (frame(fd, r, g, b) < 0) rc = 3;
                    last_rgb = rgb;
                }
                painted=1; suspended=0;
                if (step==0) phase("peak");
                else if (step==FADE) phase("dark");
                else if (step==FADE+DARK) phase("rising");
                step=(step+1)%CYCLE;
            }
            flock(lease,LOCK_UN);
        } else {
            last_rgb=-1;
            idle_mode=1;
        }
        ++tick;
        /* An idle status check can briefly hold the lease too. Skip a frame
         * without restarting the cycle; actual dialogue resets it above. */
        if (!painted && !suspended) { phase("yield"); suspended=1; }
        if (rc) break;
        deadline += idle_mode ? IDLE_FRAME_MS : FRAME_MS;
        long long current=now(CLOCK_MONOTONIC);
        if (deadline<=current) deadline=current + (idle_mode ? IDLE_FRAME_MS : FRAME_MS);
        struct timespec delay={deadline/1000,(deadline%1000)*1000000L};
        while (!stopping && clock_nanosleep(CLOCK_MONOTONIC,TIMER_ABSTIME,&delay,NULL)==EINTR) {}
    }
    if (painted && !flock(lease,LOCK_EX|LOCK_NB) && !dialogue(now(CLOCK_REALTIME)) && !exists(yield))
        (void)frame(fd,0,0,0);
    unlink(STATE "ring-phase");
    return rc;
}
