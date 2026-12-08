/* Initialize only the stock, unused RAM-backed swap device. */
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <sys/stat.h>
#include <sys/swap.h>
#include <sys/sysmacros.h>
#include <unistd.h>

#define ZRAM "/sys/block/zram0/"
#define DEVICE "/dev/zram0"
#define SWAP_BYTES (48u * 1024u * 1024u)
#define PREVIOUS_SWAP_BYTES_32 (32u * 1024u * 1024u)
#define PREVIOUS_SWAP_BYTES (24u * 1024u * 1024u)
#define RAM_LIMIT "16777216\n"
#define RAM_LIMIT_BYTES 16777216ul
#define SWAPPINESS "/proc/sys/vm/swappiness"
#define MIN_FREE "/proc/sys/vm/min_free_kbytes"
#define WATERMARK_SCALE "/proc/sys/vm/watermark_scale_factor"
#define PAGE_CLUSTER "/proc/sys/vm/page-cluster"
#define AUDIO_MIN_FREE_KIB 3072ul
#define MANAGED_SWAPPINESS 30ul

static int set_value(const char *path, const char *value) {
    int fd = open(path, O_WRONLY | O_CLOEXEC | O_NOFOLLOW);
    if (fd < 0) return -1;
    size_t bytes = strlen(value);
    int ok = write(fd, value, bytes) == (ssize_t)bytes;
    close(fd);
    return ok ? 0 : -1;
}

static int read_value(const char *path, unsigned long *value) {
    FILE *file = fopen(path, "r");
    if (!file) return -1;
    int ok = fscanf(file, "%lu", value) == 1;
    fclose(file);
    return ok ? 0 : -1;
}

static int primary_swap_active(void) {
    FILE *file = fopen("/proc/swaps", "r");
    if (!file) return 0;
    char line[256], path[80];
    int active = 0;
    while (fgets(line, sizeof line, file)) {
        if (sscanf(line, "%79s", path) == 1 && !strcmp(path, DEVICE)) {
            active = 1;
            break;
        }
    }
    fclose(file);
    return active;
}

static int configure_reclaim(void) {
    unsigned long policy;
    if (read_value(SWAPPINESS, &policy)) return 1;
    /* Migrate the stock and previous firmware defaults. Compress cold idle
     * stock daemons into zram (LZO ~3.5x) so hot audio/voice code pages stay
     * resident in RAM and avoid flash I/O stalls during concurrent music + voice. */
    if ((policy == 0 || policy == 5 || policy == 60) &&
        (set_value(SWAPPINESS, "30\n") || read_value(SWAPPINESS, &policy) ||
         policy != MANAGED_SWAPPINESS)) {
        fputs("lx06-zram: cannot configure audio reclaim policy\n", stderr);
        return 1;
    }
    /* Give background reclaim time to preserve contiguous pages for the
     * vendor kernel's 16 KiB thread stacks. Keep its minimum watermark and
     * any manually adjusted scale. Some stock kernels lack this control. */
    unsigned long scale;
    if (!read_value(WATERMARK_SCALE, &scale) && scale == 10 &&
        (set_value(WATERMARK_SCALE, "100\n") || read_value(WATERMARK_SCALE, &scale) || scale != 100)) {
        fputs("lx06-zram: cannot configure audio reclaim watermarks\n", stderr);
        return 1;
    }
    /* Swap can retain plenty of logical space while the normal zone cannot
     * allocate a contiguous vendor kernel stack. Raise the stock minimum
     * before voice/audio starts and keep larger administrator values.
     * Background reclaim starts above this minimum via the scale above. */
    unsigned long min_free;
    if (read_value(MIN_FREE, &min_free) ||
        (min_free < AUDIO_MIN_FREE_KIB &&
         (set_value(MIN_FREE, "3072\n") || read_value(MIN_FREE, &min_free) ||
          min_free < AUDIO_MIN_FREE_KIB))) {
        fputs("lx06-zram: cannot reserve free pages for audio stacks\n", stderr);
        return 1;
    }
    /* The managed swap device is compressed RAM. Its single-page reads have
     * no seek penalty, so avoid faulting adjacent cold pages back into RAM.
     * Leave an administrator's non-default read-ahead setting in place. */
    unsigned long cluster;
    if (!read_value(PAGE_CLUSTER, &cluster) && cluster == 3 &&
        (set_value(PAGE_CLUSTER, "0\n") ||
         read_value(PAGE_CLUSTER, &cluster) || cluster != 0)) {
        fputs("lx06-zram: cannot disable stock swap read-ahead\n", stderr);
        return 1;
    }
    return 0;
}

int main(void) {
    int lock = open("/tmp/lx06-zram.lock", O_WRONLY | O_CREAT | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (lock < 0 || flock(lock, LOCK_EX | LOCK_NB)) return 1;
    unsigned int dev_major, dev_minor;
    FILE *sysdev = fopen(ZRAM "dev", "r");
    if (!sysdev) return 1;
    int device_ok = fscanf(sysdev, "%u:%u", &dev_major, &dev_minor) == 2;
    fclose(sysdev);
    struct stat st;
    if (!device_ok || lstat(DEVICE, &st) || !S_ISBLK(st.st_mode) ||
        st.st_rdev != makedev(dev_major, dev_minor)) return 1;

    unsigned long size, limit;
    if (read_value(ZRAM "disksize", &size) || read_value(ZRAM "mem_limit", &limit)) return 1;
    if (size != 0) {
        if ((size != SWAP_BYTES && size != PREVIOUS_SWAP_BYTES_32 && size != PREVIOUS_SWAP_BYTES) ||
            (limit != 8388608ul && limit != 12582912ul && limit != RAM_LIMIT_BYTES) ||
            !primary_swap_active()) return 0;
        if ((limit == 8388608ul || limit == 12582912ul) &&
            (set_value(ZRAM "mem_limit", RAM_LIMIT) ||
             read_value(ZRAM "mem_limit", &limit) || limit != RAM_LIMIT_BYTES)) return 1;
        return configure_reclaim();
    }

    long page = sysconf(_SC_PAGESIZE);
    if (page < 4096 || page > 65536 || SWAP_BYTES % page) return 1;
    unsigned char *header = calloc(1, (size_t)page);
    if (!header) return 1;
    /* Linux swap v1: native-endian version and last page at offset 1024. */
    uint32_t fields[] = { 1, SWAP_BYTES / (uint32_t)page - 1, 0 };
    memcpy(header + 1024, fields, sizeof fields);
    memcpy(header + page - 10, "SWAPSPACE2", 10);
    char capacity[32];
    snprintf(capacity, sizeof capacity, "%u\n", SWAP_BYTES);
    if (set_value(ZRAM "disksize", capacity)) { free(header); return 1; }

    int ready = 0;
    if (!set_value(ZRAM "mem_limit", RAM_LIMIT) &&
        !read_value(ZRAM "mem_limit", &limit) && limit == RAM_LIMIT_BYTES) {
        int fd = open(DEVICE, O_WRONLY | O_CLOEXEC | O_NOFOLLOW);
        if (fd >= 0) {
            ready = !fstat(fd, &st) && S_ISBLK(st.st_mode) &&
                st.st_rdev == makedev(dev_major, dev_minor) &&
                write(fd, header, (size_t)page) == page && !fsync(fd);
            close(fd);
        }
        if (ready) ready = swapon(DEVICE, 0) == 0;
    }
    free(header);
    if (!ready) {
        (void)set_value(ZRAM "reset", "1\n");
        fputs("lx06-zram: compressed swap unavailable\n", stderr);
        return 1;
    }
    return configure_reclaim();
}
