#ifndef LX06_WAKE_LOG_H
#define LX06_WAKE_LOG_H

#include <stddef.h>
#include <sys/statvfs.h>
#include "session-epoch.h"

#ifndef LX06_WAKE_LOG_DIR
#define LX06_WAKE_LOG_DIR "/tmp/lx06-wake-history"
#endif

enum { WAKE_LOG_LIMIT = 50, WAKE_LOG_AUDIO_MAX = 96000, WAKE_LOG_SAMPLE_RATE = 16000 };
enum wake_log_word {
    WAKE_LOG_OFFICIAL = 1, WAKE_LOG_NIHAO, WAKE_LOG_HAIBAO, WAKE_LOG_JARVIS,
    WAKE_LOG_MYCROFT, WAKE_LOG_GROK, WAKE_LOG_RHASSPY, WAKE_LOG_ALEXA,
    WAKE_LOG_NOVA, WAKE_LOG_HERMES, WAKE_LOG_TARS, WAKE_LOG_XIAOMEI, WAKE_LOG_GUANJIA
};
enum { WAKE_LOG_ALTERNATES = WAKE_LOG_GUANJIA - 1 };
struct wake_log_candidate {
    uint32_t word, result;
};
struct wake_log_entry {
    uint32_t id, word;
    int64_t when;
    uint32_t bytes, result;
    unsigned alternate_count;
    struct wake_log_candidate alternatives[WAKE_LOG_ALTERNATES];
};

enum { WAKE_LOG_HEADER_BYTES = offsetof(struct wake_log_entry, alternate_count) };
_Static_assert(WAKE_LOG_HEADER_BYTES == 24, "unchanged wake log prefix");

/* Reuse the reserved word so older 24-byte entries remain readable. */
enum { WAKE_LOG_MISSED = 1u << 17, WAKE_LOG_REASON_SHIFT = 18,
       WAKE_LOG_ALT_SHIFT = 24 };
enum wake_log_reason {
    WAKE_LOG_BELOW_THRESHOLD = 1,
    WAKE_LOG_CONFIRMATION,
    WAKE_LOG_COMPETING,
    WAKE_LOG_PHRASE,
    WAKE_LOG_CAPTURE,
};
static inline uint32_t wake_log_scored(unsigned score, unsigned threshold, int missed) {
    if (score > 1000 || !threshold || threshold > 99) return 0;
    return score | (threshold << 10) | (missed ? WAKE_LOG_MISSED : 0);
}

static inline enum wake_log_word wake_log_local_word(const char *word) {
    static const char *const ids[] = { NULL, NULL, "nihao_xiaozhi", "haibao_haibao",
        "hey_jarvis", "hey_mycroft", "hey_grok", "hey_rhasspy", "alexa",
        "hey_nova", "", "hey_tars", "", "nihao_guanjia" };
    for (unsigned i = WAKE_LOG_NIHAO; i < sizeof(ids)/sizeof(*ids); ++i)
        if (*ids[i] && !strcmp(word, ids[i])) return (enum wake_log_word)i;
    return 0;
}

static inline const char *wake_log_label(uint32_t word) {
    static const char *const labels[] = { NULL, "小爱同学", "你好小智", "嗨宝嗨宝",
        "Hey Jarvis", "Hey Mycroft", "Hey Grok", "Hey Rhasspy", "Alexa",
        "Hey Nova", "Hey Hermes", "Hey Tars", "你好小美", "你好管家" };
    return word < sizeof(labels)/sizeof(*labels) ? labels[word] : NULL;
}

static inline int wake_log_private(int fd, unsigned mode, off_t *size) {
#if defined(__arm__) && __SIZEOF_POINTER__ == 4
    struct stat64 st;
#else
    struct stat st;
#endif
    if (LX06_EPOCH_FSTAT(fd, &st) || (st.st_mode & S_IFMT) != mode ||
        st.st_uid != geteuid() || (st.st_mode & 0077) ||
        (mode == S_IFREG && st.st_nlink != 1)) return 0;
    if (size) *size = st.st_size;
    return 1;
}

static inline int wake_log_open(int create) {
    if (create && mkdir(LX06_WAKE_LOG_DIR, 0700) && errno != EEXIST) return -1;
    int fd = open(LX06_WAKE_LOG_DIR, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    if (fd >= 0 && !wake_log_private(fd, S_IFDIR, NULL)) {
        close(fd);
        return -1;
    }
    return fd;
}

static inline void wake_log_slot(char name[12], unsigned slot) {
    snprintf(name, 12, "%02u.entry", slot % WAKE_LOG_LIMIT);
}

/* Opening a slot pins that version even if another wake rolls the slot over. */
static inline int wake_log_read(int dir, unsigned slot, struct wake_log_entry *entry) {
    char name[12];
    wake_log_slot(name, slot);
    int fd = openat(dir, name, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK);
    if (fd < 0) return -1;
    off_t size;
    *entry = (struct wake_log_entry){0};
    if (!wake_log_private(fd, S_IFREG, &size) ||
        read(fd, entry, WAKE_LOG_HEADER_BYTES) != WAKE_LOG_HEADER_BYTES ||
        !entry->id || entry->id % WAKE_LOG_LIMIT != slot || !wake_log_label(entry->word) ||
        entry->when <= 0 || entry->bytes > WAKE_LOG_AUDIO_MAX || (entry->bytes & 1) ||
        size != (off_t)(WAKE_LOG_HEADER_BYTES + entry->bytes)) {
        close(fd);
        return -1;
    }
    /* Extra candidates follow the PCM. Include them in the stored payload
     * size so the original stock writer can still find the newest ID. */
    unsigned count = entry->result >> WAKE_LOG_ALT_SHIFT;
    unsigned extra = count * sizeof(entry->alternatives[0]);
    if (count > WAKE_LOG_ALTERNATES || extra > entry->bytes ||
        (count && pread(fd, entry->alternatives, extra, (off_t)(size - extra)) != (ssize_t)extra)) {
        close(fd);
        return -1;
    }
    for (unsigned i = 0; i < count; ++i) {
        if (!wake_log_label(entry->alternatives[i].word)) {
            close(fd);
            return -1;
        }
    }
    entry->bytes -= extra;
    entry->result &= (1u << WAKE_LOG_ALT_SHIFT) - 1;
    entry->alternate_count = count;
    return fd;
}

static inline int wake_log_write_all(int fd, const void *data, size_t size) {
    const unsigned char *p = data;
    while (size) {
        ssize_t n = write(fd, p, size);
        if (n < 0 && errno == EINTR) continue;
        if (n <= 0) return -1;
        p += n;
        size -= (size_t)n;
    }
    return 0;
}

/* One tmpfs file per record, with an atomic swap of the oldest slot. Supplying
 * an existing ID attaches confirmed vendor PCM to the same wake, at most once.
 * A busy log or full tmpfs must never wait on or reject the actual wake. */
static inline uint32_t wake_log_store_candidates(enum wake_log_word word, uint32_t existing,
                                                 uint32_t result, const void *a, size_t na,
                                                 const void *b, size_t nb,
                                                 const struct wake_log_candidate *alternates,
                                                 unsigned count) {
    if (count > WAKE_LOG_ALTERNATES || (count && (!alternates || existing))) return 0;
    size_t extra = count * sizeof(*alternates);
    size_t max_pcm = WAKE_LOG_AUDIO_MAX - extra;
    if (!wake_log_label(word) || na > max_pcm || nb > max_pcm-na ||
        ((na | nb) & 1) || (na && !a) || (nb && !b)) return 0;
    int dir = wake_log_open(1);
    if (dir < 0) return 0;
    int lock = openat(dir, ".lock", O_RDWR | O_CREAT | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK, 0600);
    uint32_t saved = 0;
    if (lock < 0 || !wake_log_private(lock, S_IFREG, NULL) || flock(lock, LOCK_EX | LOCK_NB))
        goto out;
    struct wake_log_entry next = { .word = word, .when = time(NULL), .result = result };
    if (existing) {
        int old = wake_log_read(dir, existing % WAKE_LOG_LIMIT, &next);
        if (old < 0) goto out;
        close(old);
        if (next.id != existing || next.word != word || next.bytes || next.alternate_count) goto out;
    } else {
        for (unsigned slot = 0; slot < WAKE_LOG_LIMIT; ++slot) {
            struct wake_log_entry last;
            int old = wake_log_read(dir, slot, &last);
            if (old < 0) continue;
            close(old);
            if (last.id > next.id) next.id = last.id;
        }
        if (next.id == UINT32_MAX || next.when <= 0) goto out;
        ++next.id;
    }
    next.bytes = (uint32_t)(na + nb);
    /* Preserve a metadata row when there is too little space for the clip. */
    if (next.bytes) {
        struct statvfs disk;
        if (fstatvfs(dir, &disk) || !disk.f_frsize ||
            disk.f_bavail <= (next.bytes + 256u * 1024u) / disk.f_frsize) {
            if (existing) goto out;
            next.bytes = 0;
            na = nb = 0;
        }
    }
    next.bytes += extra;
    next.result |= count << WAKE_LOG_ALT_SHIFT;
    (void)unlinkat(dir, ".next", 0);
    int stage = openat(dir, ".next", O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW, 0600);
    if (stage < 0) goto out;
    int ok = !wake_log_write_all(stage, &next, WAKE_LOG_HEADER_BYTES) &&
        !wake_log_write_all(stage, a, na) && !wake_log_write_all(stage, b, nb) &&
        !wake_log_write_all(stage, alternates, extra);
    if (close(stage)) ok = 0;
    char name[12];
    wake_log_slot(name, next.id);
    if (ok && !renameat(dir, ".next", dir, name)) saved = next.id;
    else unlinkat(dir, ".next", 0);
out:
    if (lock >= 0) close(lock);
    close(dir);
    return saved;
}


static inline uint32_t wake_log_store_result(enum wake_log_word word, uint32_t existing,
                                             uint32_t result, const void *a, size_t na,
                                             const void *b, size_t nb) {
    return wake_log_store_candidates(word, existing, result, a, na, b, nb, NULL, 0);
}

static inline uint32_t wake_log_store(enum wake_log_word word, uint32_t existing,
                                      const void *a, size_t na, const void *b, size_t nb) {
    return wake_log_store_result(word, existing, 0, a, na, b, nb);
}

#endif
