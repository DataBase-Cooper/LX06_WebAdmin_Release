#define _POSIX_C_SOURCE 200809L
#include "talk.h"

#include <errno.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <time.h>
#include <unistd.h>

#define XZ_TALK_LIMIT_BYTES 49152 /* 48KB：写到这就转 */
#define XZ_TALK_KEEP_BYTES 16384  /* 保留最近 16KB */

xz_talk *xz_talk_open(const char *path) {
    if (!path || !*path || strcmp(path, "0") == 0 || strcmp(path, "none") == 0)
        return NULL;
    FILE *stream = fopen(path, "a+");
    if (!stream) return NULL;
    xz_talk *talk = calloc(1, sizeof(*talk));
    if (!talk) {
        fclose(stream);
        return NULL;
    }
    talk->stream = stream;
    return talk;
}

void xz_talk_close(xz_talk *talk) {
    if (!talk) return;
    if (talk->stream) fclose(talk->stream);
    free(talk);
}

FILE *xz_talk_stream(const xz_talk *talk) {
    return talk ? talk->stream : NULL;
}

static int keep_recent_lines(int fd, off_t size) {
    char *recent = malloc(XZ_TALK_KEEP_BYTES);
    if (!recent) return -1;
    ssize_t count;
    do {
        count = pread(fd, recent, XZ_TALK_KEEP_BYTES, size - XZ_TALK_KEEP_BYTES);
    } while (count < 0 && errno == EINTR);
    if (count != XZ_TALK_KEEP_BYTES) {
        free(recent);
        return -1;
    }
    /* The byte limit may cut through a line or a UTF-8 character. Keep
     * complete records starting after the first newline in the window. */
    char *first = memchr(recent, '\n', (size_t)count);
    size_t offset = first ? (size_t)(first - recent + 1) : (size_t)count;
    if (ftruncate(fd, 0)) {
        free(recent);
        return -1;
    }
    while (offset < (size_t)count) {
        ssize_t written = write(fd, recent + offset, (size_t)count - offset);
        if (written < 0 && errno == EINTR) continue;
        if (written <= 0) break;
        offset += (size_t)written;
    }
    free(recent);
    return offset == (size_t)count ? 0 : -1;
}

void xz_talk_log(xz_talk *talk, const char *role, const char *text) {
    if (!talk || !talk->stream || !text || !*text) return;

    int fd = fileno(talk->stream);
    if (flock(fd, LOCK_EX)) return;
    off_t size = lseek(fd, 0, SEEK_END);
    if (size < 0 || (size >= XZ_TALK_LIMIT_BYTES && keep_recent_lines(fd, size))) {
        (void)flock(fd, LOCK_UN);
        return;
    }

    time_t now = time(NULL);
    struct tm tmv;
    localtime_r(&now, &tmv);
    fprintf(talk->stream, "[%02d:%02d:%02d] %s: ", tmv.tm_hour, tmv.tm_min,
            tmv.tm_sec, role ? role : "?");
    for (const char *p = text; *p; p++) {
        fputc(*p == '\n' || *p == '\r' ? ' ' : *p, talk->stream);
    }
    fputc('\n', talk->stream);
    fflush(talk->stream);
    (void)flock(fd, LOCK_UN);
}
