/*
 * chrome-fetch.c — Lightweight generic Chrome-compatible HTTPS JSON client for LX06.
 *
 * Designed for low-RAM embedded Linux (ARMv7 / glibc 2.25):
 *   - Pure HTTPS JSON/API transport: never loads HTML UI, JS, CSS, or images.
 *   - Sends consistent desktop Chrome 131 headers (UA, Accept-Language,
 *     sec-ch-ua*, Sec-Fetch-*, Referer, Origin) without duplicates.
 *   - Per-site isolated Netscape cookie jar (<state-dir>/<site>-jar.txt) with
 *     flock + atomic rename, domain/path/expiry matching, and RFC 6265 single
 *     deduplicated Cookie header merging the user's real logged-in account file.
 *   - Direct fork/pipe/execv to system curl (--config -, --proto =https):
 *     zero shell invocation, zero temp body/header/config files on disk,
 *     no 256 KiB RLIMIT_FSIZE truncation, and strict --max-bytes streaming cap.
 *   - No anti-bot bypass or challenge evasion: reports HTTP/network results
 *     faithfully to the caller.
 */
#define _GNU_SOURCE
#include <ctype.h>
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <sys/file.h>
#include <sys/prctl.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/un.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#define CHROME_UA "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
#define MAX_HEADER_BYTES 32768
#define MAX_ACCOUNT_BYTES 4096
#define MAX_JAR_COOKIES 128

typedef struct {
    char *buf;
    size_t len;
    size_t cap;
} StrBuf;

typedef struct Cookie {
    struct Cookie *next;
    char *host;
    char *path;
    char *name;
    char *value;
    long long expires; /* 0 = session cookie */
} Cookie;

typedef struct {
    Cookie *head;
    size_t count;
    int dirty;
} Jar;

static void *xmalloc(size_t n) {
    void *p = malloc(n ? n : 1);
    if (!p) {
        fprintf(stderr, "chrome-fetch: out of memory\n");
        _exit(1);
    }
    return p;
}

static char *xstrdup(const char *s) {
    size_t n = strlen(s) + 1;
    char *p = xmalloc(n);
    memcpy(p, s, n);
    return p;
}

static char *xstrndup(const char *s, size_t n) {
    char *p = xmalloc(n + 1);
    memcpy(p, s, n);
    p[n] = '\0';
    return p;
}

static void sb_reserve(StrBuf *sb, size_t extra) {
    if (sb->len + extra + 1 <= sb->cap) return;
    size_t ncap = sb->cap ? sb->cap : 256;
    while (ncap < sb->len + extra + 1) ncap *= 2;
    char *nb = realloc(sb->buf, ncap);
    if (!nb) {
        fprintf(stderr, "chrome-fetch: out of memory\n");
        _exit(1);
    }
    sb->buf = nb;
    sb->cap = ncap;
}

static void sb_append_mem(StrBuf *sb, const char *s, size_t n) {
    sb_reserve(sb, n);
    memcpy(sb->buf + sb->len, s, n);
    sb->len += n;
    sb->buf[sb->len] = '\0';
}

static void sb_append(StrBuf *sb, const char *s) {
    sb_append_mem(sb, s, strlen(s));
}

static void sb_append_ch(StrBuf *sb, char c) {
    sb_reserve(sb, 1);
    sb->buf[sb->len++] = c;
    sb->buf[sb->len] = '\0';
}

static void sb_appendf(StrBuf *sb, const char *fmt, ...) {
    char tmp[512];
    va_list ap;
    va_start(ap, fmt);
    int n = vsnprintf(tmp, sizeof(tmp), fmt, ap);
    va_end(ap);
    if (n < 0) return;
    if ((size_t)n < sizeof(tmp)) {
        sb_append_mem(sb, tmp, (size_t)n);
        return;
    }
    char *big = xmalloc((size_t)n + 1);
    va_start(ap, fmt);
    vsnprintf(big, (size_t)n + 1, fmt, ap);
    va_end(ap);
    sb_append_mem(sb, big, (size_t)n);
    free(big);
}

static void sb_free(StrBuf *sb) {
    free(sb->buf);
    sb->buf = NULL;
    sb->len = sb->cap = 0;
}

static void sb_append_cfg_quoted(StrBuf *sb, const char *prefix, const char *val) {
    sb_append(sb, prefix);
    for (const char *p = val; *p; p++) {
        if (*p == '\r' || *p == '\n') continue;
        if (*p == '"' || *p == '\\') sb_append_ch(sb, '\\');
        sb_append_ch(sb, *p);
    }
    sb_append(sb, "\"\n");
}

static char *trim_inplace(char *s) {
    while (*s && isspace((unsigned char)*s)) s++;
    size_t len = strlen(s);
    while (len > 0 && isspace((unsigned char)s[len - 1])) s[--len] = '\0';
    return s;
}

static int has_ctrl_or_quote(const char *s) {
    for (const unsigned char *p = (const unsigned char *)s; *p; p++) {
        if (*p < 0x20 || *p == 0x7f || *p == '"' || *p == '\\') return 1;
    }
    return 0;
}

static int site_name_valid(const char *s) {
    if (!s || !*s) return 0;
    size_t n = 0;
    for (const unsigned char *p = (const unsigned char *)s; *p; p++, n++) {
        if (!(isalnum(*p) || *p == '-' || *p == '_')) return 0;
    }
    return n > 0 && n <= 32;
}

static void append_url_encoded(StrBuf *sb, const char *s) {
    static const char hex[] = "0123456789ABCDEF";
    for (const unsigned char *p = (const unsigned char *)s; *p; p++) {
        if (isalnum(*p) || *p == '-' || *p == '_' || *p == '.' || *p == '~') {
            sb_append_ch(sb, (char)*p);
        } else {
            char enc[3] = {'%', hex[*p >> 4], hex[*p & 15]};
            sb_append_mem(sb, enc, 3);
        }
    }
}

static int parse_https_url(const char *url, char **host_out, char **path_out) {
    if (!url || strncmp(url, "https://", 8) != 0) return 0;
    if (has_ctrl_or_quote(url)) return 0;
    for (const unsigned char *p = (const unsigned char *)url; *p; p++) {
        if (*p <= 0x20) return 0;
    }
    const char *h = url + 8;
    const char *slash = strchr(h, '/');
    const char *q = strchr(h, '?');
    const char *hend = slash;
    if (!hend || (q && q < hend)) hend = q;
    if (!hend) hend = h + strlen(h);
    const char *colon = memchr(h, ':', (size_t)(hend - h));
    size_t hlen = colon ? (size_t)(colon - h) : (size_t)(hend - h);
    if (hlen == 0 || hlen > 253) return 0;
    char *host = xmalloc(hlen + 1);
    for (size_t i = 0; i < hlen; i++) {
        unsigned char c = (unsigned char)h[i];
        if (!(isalnum(c) || c == '-' || c == '.')) {
            free(host);
            return 0;
        }
        host[i] = (char)tolower(c);
    }
    host[hlen] = '\0';
    char *path;
    if (slash) {
        const char *pq = strchr(slash, '?');
        path = pq ? xstrndup(slash, (size_t)(pq - slash)) : xstrdup(slash);
    } else {
        path = xstrdup("/");
    }
    *host_out = host;
    *path_out = path;
    return 1;
}

/* ---------- Cookie Jar (RFC 6265 subset, per-site isolated) ---------- */

static const char *norm_host(const char *h) {
    while (*h == '.') h++;
    return h;
}

static int domain_matches(const char *req_host, const char *cookie_host) {
    size_t lh = strlen(req_host), lc = strlen(cookie_host);
    if (lh < lc || lc == 0) return 0;
    if (strcasecmp(req_host, cookie_host) == 0) return 1;
    if (lh > lc && req_host[lh - lc - 1] == '.' &&
        strcasecmp(req_host + lh - lc, cookie_host) == 0)
        return 1;
    return 0;
}

static int path_matches(const char *req_path, const char *cookie_path) {
    if (!cookie_path || !*cookie_path || strcmp(cookie_path, "/") == 0) return 1;
    if (!req_path || !*req_path) req_path = "/";
    size_t lp = strlen(cookie_path);
    if (strncmp(req_path, cookie_path, lp) != 0) return 0;
    return req_path[lp] == '\0' || req_path[lp] == '/' || cookie_path[lp - 1] == '/';
}

static void jar_free(Jar *j) {
    Cookie *c = j->head;
    while (c) {
        Cookie *next = c->next;
        free(c->host);
        free(c->path);
        free(c->name);
        free(c->value);
        free(c);
        c = next;
    }
    j->head = NULL;
    j->count = 0;
}

static void jar_delete(Jar *j, const char *host, const char *path, const char *name) {
    Cookie **pp = &j->head;
    while (*pp) {
        Cookie *c = *pp;
        if (strcmp(c->name, name) == 0 && strcasecmp(c->host, host) == 0 &&
            strcmp(c->path, path) == 0) {
            *pp = c->next;
            free(c->host);
            free(c->path);
            free(c->name);
            free(c->value);
            free(c);
            if (j->count > 0) j->count--;
            j->dirty = 1;
            return;
        }
        pp = &c->next;
    }
}

static void jar_set(Jar *j, const char *host, const char *path, const char *name,
                    const char *value, long long expires, int mark_dirty) {
    const char *nh = norm_host(host);
    const char *np = (path && *path) ? path : "/";
    long long now = (long long)time(NULL);
    if (expires > 0 && expires <= now) {
        jar_delete(j, nh, np, name);
        return;
    }
    for (Cookie *c = j->head; c; c = c->next) {
        if (strcmp(c->name, name) == 0 && strcasecmp(c->host, nh) == 0 &&
            strcmp(c->path, np) == 0) {
            if (strcmp(c->value, value) != 0 || c->expires != expires) {
                free(c->value);
                c->value = xstrdup(value);
                c->expires = expires;
                if (mark_dirty) j->dirty = 1;
            }
            return;
        }
    }
    if (j->count >= MAX_JAR_COOKIES) return;
    Cookie *c = xmalloc(sizeof(*c));
    c->host = xstrdup(nh);
    for (char *p = c->host; *p; p++) *p = (char)tolower((unsigned char)*p);
    c->path = xstrdup(np);
    c->name = xstrdup(name);
    c->value = xstrdup(value);
    c->expires = expires;
    c->next = j->head;
    j->head = c;
    j->count++;
    if (mark_dirty) j->dirty = 1;
}

static long long parse_ll(const char *s) {
    if (!s) return 0;
    while (*s == ' ' || *s == '\t') s++;
    int neg = 0;
    if (*s == '-') { neg = 1; s++; }
    else if (*s == '+') s++;
    long long v = 0;
    while (*s >= '0' && *s <= '9') {
        if (v > (9223372036854775807LL - (*s - '0')) / 10) break;
        v = v * 10 + (*s - '0');
        s++;
    }
    return neg ? -v : v;
}

static void jar_load(Jar *j, const char *jar_path) {
    FILE *f = fopen(jar_path, "r");
    if (!f) return;
    char line[4096];
    long long now = (long long)time(NULL);
    while (fgets(line, sizeof(line), f)) {
        if (line[0] == '#' || line[0] == '\n' || line[0] == '\r') continue;
        char *fld[7] = {0};
        int nf = 0;
        char *p = line;
        while (nf < 7) {
            fld[nf++] = p;
            char *tab = strchr(p, '\t');
            if (!tab) break;
            *tab = '\0';
            p = tab + 1;
        }
        if (nf < 7) continue;
        long long exp = parse_ll(fld[4]);
        if (exp > 0 && exp <= now) continue;
        char *name = trim_inplace(fld[5]);
        char *val = trim_inplace(fld[6]);
        if (!*name) continue;
        jar_set(j, fld[0], fld[2], name, val, exp, 0);
    }
    fclose(f);
}

static int jar_save_atomic(const Jar *j, const char *jar_path, const char *lock_path) {
    int lfd = open(lock_path, O_CREAT | O_RDWR | O_CLOEXEC | O_NOFOLLOW, 0600);
    if (lfd >= 0) (void)flock(lfd, LOCK_EX);

    char tmp[640];
    int n = snprintf(tmp, sizeof(tmp), "%s.%ld", jar_path, (long)getpid());
    if (n <= 0 || (size_t)n >= sizeof(tmp)) {
        if (lfd >= 0) close(lfd);
        return -1;
    }
    int fd = open(tmp, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC | O_NOFOLLOW, 0600);
    if (fd < 0) {
        if (lfd >= 0) close(lfd);
        return -1;
    }
    FILE *f = fdopen(fd, "w");
    if (!f) {
        close(fd);
        unlink(tmp);
        if (lfd >= 0) close(lfd);
        return -1;
    }
    long long now = (long long)time(NULL);
    fputs("# Netscape HTTP Cookie File\n", f);
    for (const Cookie *c = j->head; c; c = c->next) {
        if (c->expires > 0 && c->expires <= now) continue;
        fprintf(f, ".%s\tTRUE\t%s\tTRUE\t%lld\t%s\t%s\n",
                c->host, c->path, c->expires, c->name, c->value);
    }
    int err = ferror(f);
    if (fclose(f) != 0 || err) {
        unlink(tmp);
        if (lfd >= 0) close(lfd);
        return -1;
    }
    int rc = rename(tmp, jar_path);
    if (rc != 0) unlink(tmp);
    if (lfd >= 0) close(lfd);
    return rc;
}

static long long parse_http_date(const char *v) {
    static const char *const MON[12] = {
        "Jan", "Feb", "Mar", "Apr", "May", "Jun",
        "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
    };
    const char *comma = strchr(v, ',');
    if (comma) v = comma + 1;
    while (*v == ' ') v++;
    int day = 0, year = 0, hh = 0, mm = 0, ss = 0;
    char mon[4] = {0};
    if (sscanf(v, "%d-%3s-%d %d:%d:%d", &day, mon, &year, &hh, &mm, &ss) < 3 &&
        sscanf(v, "%d %3s %d %d:%d:%d", &day, mon, &year, &hh, &mm, &ss) < 3)
        return 0;
    if (year < 100) year += (year >= 70 ? 1900 : 2000);
    int mi = -1;
    for (int i = 0; i < 12; i++) {
        if (strcasecmp(mon, MON[i]) == 0) {
            mi = i;
            break;
        }
    }
    if (mi < 0 || year < 1970 || day < 1 || day > 31) return 0;
    struct tm tm;
    memset(&tm, 0, sizeof(tm));
    tm.tm_mday = day;
    tm.tm_mon = mi;
    tm.tm_year = year - 1900;
    tm.tm_hour = hh;
    tm.tm_min = mm;
    tm.tm_sec = ss;
    time_t t = timegm(&tm);
    return t > 0 ? (long long)t : 0;
}

static void jar_absorb_set_cookie(Jar *j, const char *req_host, const char *line) {
    const char *p = line;
    while (*p == ' ' || *p == '\t') p++;
    if (strncasecmp(p, "set-cookie:", 11) != 0) return;
    p += 11;
    while (*p == ' ' || *p == '\t') p++;

    const char *semi = strchr(p, ';');
    const char *nv_end = semi ? semi : p + strlen(p);
    const char *eq = memchr(p, '=', (size_t)(nv_end - p));
    if (!eq || eq == p) return;

    char *name = xstrndup(p, (size_t)(eq - p));
    char *value = xstrndup(eq + 1, (size_t)(nv_end - (eq + 1)));
    char *tn = trim_inplace(name);
    char *tv = trim_inplace(value);
    if (!*tn || strpbrk(tn, "\r\n\t ;") || strpbrk(tv, "\r\n\t;")) {
        free(name);
        free(value);
        return;
    }

    char *domain = NULL;
    char *path = NULL;
    long long expires = 0;
    int has_max_age = 0;
    int bad_domain = 0;

    const char *q = semi ? semi + 1 : "";
    while (*q) {
        const char *next = strchr(q, ';');
        size_t slen = next ? (size_t)(next - q) : strlen(q);
        char *seg = xstrndup(q, slen);
        char *st = trim_inplace(seg);
        if (strncasecmp(st, "domain=", 7) == 0) {
            const char *d = norm_host(trim_inplace(st + 7));
            if (!*d || !domain_matches(req_host, d)) {
                bad_domain = 1;
            } else {
                free(domain);
                domain = xstrdup(d);
            }
        } else if (strncasecmp(st, "path=", 5) == 0) {
            const char *pv = trim_inplace(st + 5);
            if (*pv == '/') {
                free(path);
                path = xstrdup(pv);
            }
        } else if (strncasecmp(st, "max-age=", 8) == 0) {
            long long ma = parse_ll(trim_inplace(st + 8));
            has_max_age = 1;
            expires = ma <= 0 ? 1 : ((long long)time(NULL) + ma);
        } else if (!has_max_age && strncasecmp(st, "expires=", 8) == 0) {
            long long ex = parse_http_date(trim_inplace(st + 8));
            if (ex > 0) expires = ex;
        }
        free(seg);
        q = next ? next + 1 : "";
    }

    if (bad_domain) {
        free(name);
        free(value);
        free(domain);
        free(path);
        return;
    }

    const char *target_host = domain ? domain : req_host;
    if (expires == 1) {
        jar_delete(j, target_host, path ? path : "/", tn);
    } else {
        jar_set(j, target_host, path ? path : "/", tn, tv, expires, 1);
    }
    free(name);
    free(value);
    free(domain);
    free(path);
}

/* Parse semicolon-separated Cookie pairs from account file and check if name exists. */
typedef struct {
    char *name;
    char *value;
} CookiePair;

static size_t parse_cookie_line(const char *raw, CookiePair *out, size_t cap) {
    size_t n = 0;
    const char *p = raw;
    while (*p && n < cap) {
        const char *semi = strchr(p, ';');
        size_t len = semi ? (size_t)(semi - p) : strlen(p);
        char *seg = xstrndup(p, len);
        char *st = trim_inplace(seg);
        char *eq = strchr(st, '=');
        if (eq && eq > st) {
            *eq = '\0';
            char *k = trim_inplace(st);
            char *v = trim_inplace(eq + 1);
            if (*k && !strpbrk(k, "\r\n\t ") && !strpbrk(v, "\r\n")) {
                /* Deduplicate within account line itself (last wins). */
                size_t idx = n;
                for (size_t i = 0; i < n; i++) {
                    if (strcmp(out[i].name, k) == 0) {
                        idx = i;
                        break;
                    }
                }
                if (idx == n) {
                    out[n].name = xstrdup(k);
                    out[n].value = xstrdup(v);
                    n++;
                } else {
                    free(out[idx].value);
                    out[idx].value = xstrdup(v);
                }
            }
        }
        free(seg);
        p = semi ? semi + 1 : "";
    }
    return n;
}

static char *read_account_cookie(const char *path) {
    if (!path || !*path) return NULL;
    struct stat st;
    if (lstat(path, &st) != 0 || !S_ISREG(st.st_mode) || st.st_size <= 0 ||
        st.st_size > MAX_ACCOUNT_BYTES)
        return NULL;
    FILE *f = fopen(path, "r");
    if (!f) return NULL;
    char buf[MAX_ACCOUNT_BYTES + 1];
    size_t n = fread(buf, 1, MAX_ACCOUNT_BYTES, f);
    fclose(f);
    buf[n] = '\0';
    char *nl = strpbrk(buf, "\r\n");
    if (nl) *nl = '\0';
    char *t = trim_inplace(buf);
    return *t ? xstrdup(t) : NULL;
}

/* Build ONE single RFC 6265 Cookie header: matching jar cookies + account cookies
 * (account cookies take priority on duplicate names). */
static char *build_merged_cookie_header(const Jar *j, const char *req_host,
                                        const char *req_path, const char *account_raw) {
    CookiePair acct[64];
    size_t nacct = account_raw ? parse_cookie_line(account_raw, acct, 64) : 0;
    StrBuf sb = {0};
    long long now = (long long)time(NULL);
    int first = 1;

    for (const Cookie *c = j->head; c; c = c->next) {
        if (c->expires > 0 && c->expires <= now) continue;
        if (!domain_matches(req_host, c->host)) continue;
        if (!path_matches(req_path, c->path)) continue;
        int overridden = 0;
        for (size_t i = 0; i < nacct; i++) {
            if (strcmp(acct[i].name, c->name) == 0) {
                overridden = 1;
                break;
            }
        }
        if (overridden) continue;
        if (!first) sb_append(&sb, "; ");
        sb_appendf(&sb, "%s=%s", c->name, c->value);
        first = 0;
    }

    for (size_t i = 0; i < nacct; i++) {
        if (!first) sb_append(&sb, "; ");
        sb_appendf(&sb, "%s=%s", acct[i].name, acct[i].value);
        first = 0;
        free(acct[i].name);
        free(acct[i].value);
    }

    if (first) {
        sb_free(&sb);
        return NULL;
    }
    return sb.buf;
}

/* ---------- Header & Content-Type Inspection ---------- */

static int parse_http_status(const char *hdr_block) {
    /* Find the final HTTP/x.y status line in the block (handles 100 Continue). */
    int code = 0;
    const char *p = hdr_block;
    while (*p) {
        const char *eol = strchr(p, '\n');
        size_t len = eol ? (size_t)(eol - p) : strlen(p);
        if (len >= 12 && strncasecmp(p, "HTTP/", 5) == 0) {
            const char *sp = memchr(p, ' ', len);
            if (sp && sp + 4 <= p + len) {
                int c = atoi(sp + 1);
                if (c >= 100 && c <= 599) code = c;
            }
        }
        p = eol ? eol + 1 : p + len;
    }
    return code;
}

static int content_type_allowed_json(const char *hdr_block) {
    const char *p = hdr_block;
    while (*p) {
        const char *eol = strchr(p, '\n');
        size_t len = eol ? (size_t)(eol - p) : strlen(p);
        if (len > 13 && strncasecmp(p, "content-type:", 13) == 0) {
            const char *v = p + 13;
            while (v < p + len && (*v == ' ' || *v == '\t')) v++;
            if (strncasecmp(v, "image/", 6) == 0 ||
                strncasecmp(v, "video/", 6) == 0 ||
                strncasecmp(v, "audio/", 6) == 0 ||
                strncasecmp(v, "font/", 5) == 0 ||
                strncasecmp(v, "text/html", 9) == 0 ||
                strncasecmp(v, "application/octet-stream", 24) == 0)
                return 0;
        }
        p = eol ? eol + 1 : p + len;
    }
    return 1;
}

static void absorb_headers(Jar *j, const char *req_host, const char *hdr_block) {
    const char *p = hdr_block;
    while (*p) {
        const char *eol = strchr(p, '\n');
        size_t len = eol ? (size_t)(eol - p) : strlen(p);
        if (len > 0 && p[len - 1] == '\r') len--;
        if (len > 11 && strncasecmp(p, "set-cookie:", 11) == 0) {
            char *line = xstrndup(p, len);
            jar_absorb_set_cookie(j, req_host, line);
            free(line);
        }
        p = eol ? eol + 1 : p + strlen(p);
    }
}

static int write_all(int fd, const char *buf, size_t n) {
    while (n > 0) {
        ssize_t w = write(fd, buf, n);
        if (w < 0) {
            if (errno == EINTR) continue;
            return -1;
        }
        buf += w;
        n -= (size_t)w;
    }
    return 0;
}

static const char *find_header_end(const char *buf, size_t len, size_t *sep_len) {
    for (size_t i = 0; i + 3 < len; i++) {
        if (buf[i] == '\r' && buf[i + 1] == '\n' && buf[i + 2] == '\r' && buf[i + 3] == '\n') {
            *sep_len = 4;
            return buf + i;
        }
    }
    for (size_t i = 0; i + 1 < len; i++) {
        if (buf[i] == '\n' && buf[i + 1] == '\n') {
            *sep_len = 2;
            return buf + i;
        }
    }
    return NULL;
}

/* ---------- In-Process libcurl.so.4 Fast Path (Zero Fork/Exec/Pipe) ---------- */

typedef struct {
    Jar *jar;
    const char *req_host;
    int use_jar;
    int json_only;
    size_t max_bytes;
    size_t body_written;
    int status;
    int rejected; /* 0=ok, 1=http/io err, 3=ct/size rejected */
    StrBuf *capture; /* NULL => stream directly to STDOUT_FILENO */
} LibcurlCtx;

static size_t libcurl_header_cb(char *ptr, size_t size, size_t nmemb, void *userdata) {
    LibcurlCtx *ctx = userdata;
    size_t total = size * nmemb;
    if (ctx->rejected) return 0;
    size_t len = total;
    while (len > 0 && (ptr[len - 1] == '\r' || ptr[len - 1] == '\n')) len--;
    if (len == 0) return total;
    if (len >= 12 && strncasecmp(ptr, "HTTP/", 5) == 0) {
        const char *sp = memchr(ptr, ' ', len);
        if (sp && sp + 4 <= ptr + len) {
            int c = atoi(sp + 1);
            if (c >= 100 && c <= 599) ctx->status = c;
        }
        return total;
    }
    if (ctx->json_only && len > 13 && strncasecmp(ptr, "content-type:", 13) == 0) {
        const char *v = ptr + 13;
        while (v < ptr + len && (*v == ' ' || *v == '\t')) v++;
        if (strncasecmp(v, "image/", 6) == 0 ||
            strncasecmp(v, "video/", 6) == 0 ||
            strncasecmp(v, "audio/", 6) == 0 ||
            strncasecmp(v, "font/", 5) == 0 ||
            strncasecmp(v, "text/html", 9) == 0 ||
            strncasecmp(v, "application/octet-stream", 24) == 0) {
            ctx->rejected = 3;
            return 0;
        }
    }
    if (ctx->use_jar && len > 11 && strncasecmp(ptr, "set-cookie:", 11) == 0) {
        char *line = xstrndup(ptr, len);
        jar_absorb_set_cookie(ctx->jar, ctx->req_host, line);
        free(line);
    }
    return total;
}

static size_t libcurl_write_cb(char *ptr, size_t size, size_t nmemb, void *userdata) {
    LibcurlCtx *ctx = userdata;
    size_t total = size * nmemb;
    if (ctx->rejected) return 0;
    if (ctx->status < 200 || ctx->status >= 300) {
        ctx->rejected = 1;
        return 0;
    }
    if (ctx->body_written + total > ctx->max_bytes) {
        ctx->rejected = 3;
        return 0;
    }
    if (total > 0) {
        if (ctx->capture) {
            sb_append_mem(ctx->capture, ptr, total);
        } else if (write_all(STDOUT_FILENO, ptr, total) != 0) {
            ctx->rejected = 1;
            return 0;
        }
    }
    ctx->body_written += total;
    return total;
}

typedef struct {
    void *dl;
    int (*global_init)(long);
    void (*global_cleanup)(void);
    void *(*easy_init)(void);
    void (*easy_reset)(void *);
    void (*easy_cleanup)(void *);
    int (*easy_setopt)(void *, int, ...);
    int (*easy_perform)(void *);
    void *(*slist_append)(void *, const char *);
    void (*slist_free_all)(void *);
} LibcurlApi;

static int libcurl_load(LibcurlApi *api) {
    memset(api, 0, sizeof(*api));
    api->dl = dlopen("libcurl.so.4", RTLD_LAZY);
    if (!api->dl) return 0;
    api->global_init = (int (*)(long))(uintptr_t)dlsym(api->dl, "curl_global_init");
    api->global_cleanup = (void (*)(void))(uintptr_t)dlsym(api->dl, "curl_global_cleanup");
    api->easy_init = (void *(*)(void))(uintptr_t)dlsym(api->dl, "curl_easy_init");
    api->easy_reset = (void (*)(void *))(uintptr_t)dlsym(api->dl, "curl_easy_reset");
    api->easy_cleanup = (void (*)(void *))(uintptr_t)dlsym(api->dl, "curl_easy_cleanup");
    api->easy_setopt = (int (*)(void *, int, ...))(uintptr_t)dlsym(api->dl, "curl_easy_setopt");
    api->easy_perform = (int (*)(void *))(uintptr_t)dlsym(api->dl, "curl_easy_perform");
    api->slist_append = (void *(*)(void *, const char *))(uintptr_t)dlsym(api->dl, "curl_slist_append");
    api->slist_free_all = (void (*)(void *))(uintptr_t)dlsym(api->dl, "curl_slist_free_all");
    if (!api->global_init || !api->global_cleanup || !api->easy_init || !api->easy_reset ||
        !api->easy_cleanup || !api->easy_setopt || !api->easy_perform ||
        !api->slist_append || !api->slist_free_all) {
        dlclose(api->dl);
        memset(api, 0, sizeof(*api));
        return 0;
    }
    return 1;
}

static int libcurl_perform_on_handle(const LibcurlApi *api, void *curl,
                                     const char *url, const char *cert, const char *accept,
                                     const char *sec_site, const char *referer, const char *origin,
                                     const char *cookie_hdr, long connect_timeout, long max_time,
                                     LibcurlCtx *ctx) {
    void *hdrs = NULL;
    StrBuf hb = {0};
    sb_appendf(&hb, "Accept: %s", accept);
    hdrs = api->slist_append(hdrs, hb.buf);
    hdrs = api->slist_append(hdrs, "Accept-Language: zh-CN,zh;q=0.9,en;q=0.8");
    hdrs = api->slist_append(hdrs, "sec-ch-ua: \"Google Chrome\";v=\"131\", \"Chromium\";v=\"131\", \"Not_A Brand\";v=\"24\"");
    hdrs = api->slist_append(hdrs, "sec-ch-ua-mobile: ?0");
    hdrs = api->slist_append(hdrs, "sec-ch-ua-platform: \"Windows\"");
    hdrs = api->slist_append(hdrs, "Sec-Fetch-Dest: empty");
    hdrs = api->slist_append(hdrs, "Sec-Fetch-Mode: cors");
    hb.len = 0;
    sb_appendf(&hb, "Sec-Fetch-Site: %s", sec_site);
    hdrs = api->slist_append(hdrs, hb.buf);
    if (referer && *referer) {
        hb.len = 0;
        sb_appendf(&hb, "Referer: %s", referer);
        hdrs = api->slist_append(hdrs, hb.buf);
    }
    if (origin && *origin) {
        hb.len = 0;
        sb_appendf(&hb, "Origin: %s", origin);
        hdrs = api->slist_append(hdrs, hb.buf);
    }
    if (cookie_hdr && *cookie_hdr) {
        hb.len = 0;
        sb_appendf(&hb, "Cookie: %s", cookie_hdr);
        hdrs = api->slist_append(hdrs, hb.buf);
    }
    sb_free(&hb);

    api->easy_setopt(curl, 10002 /* CURLOPT_URL */, url);
    api->easy_setopt(curl, 10018 /* CURLOPT_USERAGENT */, CHROME_UA);
    api->easy_setopt(curl, 10023 /* CURLOPT_HTTPHEADER */, hdrs);
    if (cert && *cert) api->easy_setopt(curl, 10065 /* CURLOPT_CAINFO */, cert);
    api->easy_setopt(curl, 64 /* CURLOPT_SSL_VERIFYPEER */, 1L);
    api->easy_setopt(curl, 81 /* CURLOPT_SSL_VERIFYHOST */, 2L);
    api->easy_setopt(curl, 181 /* CURLOPT_PROTOCOLS */, 2L /* CURLPROTO_HTTPS */);
    api->easy_setopt(curl, 182 /* CURLOPT_REDIR_PROTOCOLS */, 2L /* CURLPROTO_HTTPS */);
    api->easy_setopt(curl, 52 /* CURLOPT_FOLLOWLOCATION */, 0L);
    api->easy_setopt(curl, 99 /* CURLOPT_NOSIGNAL */, 1L);
    api->easy_setopt(curl, 113 /* CURLOPT_IPRESOLVE */, 1L /* CURL_IPRESOLVE_V4 */);
    api->easy_setopt(curl, 121 /* CURLOPT_TCP_NODELAY */, 1L);
    api->easy_setopt(curl, 213 /* CURLOPT_TCP_KEEPALIVE */, 1L);
    api->easy_setopt(curl, 78 /* CURLOPT_CONNECTTIMEOUT */, connect_timeout);
    api->easy_setopt(curl, 13 /* CURLOPT_TIMEOUT */, max_time);
    api->easy_setopt(curl, 20079 /* CURLOPT_HEADERFUNCTION */, libcurl_header_cb);
    api->easy_setopt(curl, 10029 /* CURLOPT_HEADERDATA */, ctx);
    api->easy_setopt(curl, 20011 /* CURLOPT_WRITEFUNCTION */, libcurl_write_cb);
    api->easy_setopt(curl, 10001 /* CURLOPT_WRITEDATA */, ctx);

    signal(SIGPIPE, SIG_IGN);
    int res = api->easy_perform(curl);
    api->slist_free_all(hdrs);
    return res;
}

/* Returns >=0 (exit code 0/1/3) if libcurl.so.4 handled request; -1 to fallback. */
static int try_libcurl_get(const char *url, const char *cert, const char *accept,
                           const char *sec_site, const char *referer, const char *origin,
                           const char *cookie_hdr, long connect_timeout, long max_time,
                           LibcurlCtx *ctx) {
    LibcurlApi api;
    if (!libcurl_load(&api)) return -1;
    if (api.global_init(3L) != 0) {
        dlclose(api.dl);
        return 1;
    }
    void *curl = api.easy_init();
    if (!curl) {
        api.global_cleanup();
        dlclose(api.dl);
        return 1;
    }
    int res = libcurl_perform_on_handle(&api, curl, url, cert, accept, sec_site,
                                        referer, origin, cookie_hdr, connect_timeout, max_time, ctx);
    api.easy_cleanup(curl);
    api.global_cleanup();
    dlclose(api.dl);

    if (ctx->rejected) return ctx->rejected;
    if (res != 0) return 1;
    return (ctx->status >= 200 && ctx->status < 300) ? 0 : 1;
}

/* ---------- Ephemeral Keep-Alive Worker (25s idle auto-exit) ---------- */

static int read_all(int fd, void *buf, size_t n) {
    char *p = buf;
    while (n > 0) {
        ssize_t r = read(fd, p, n);
        if (r < 0) {
            if (errno == EINTR) continue;
            return -1;
        }
        if (r == 0) return -1;
        p += r;
        n -= (size_t)r;
    }
    return 0;
}

static int connect_keepalive_sock(const char *sock_path, long timeout_sec) {
    struct sockaddr_un sa;
    memset(&sa, 0, sizeof(sa));
    if (strlen(sock_path) >= sizeof(sa.sun_path)) return -1;
    sa.sun_family = AF_UNIX;
    strcpy(sa.sun_path, sock_path);
    int fd = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
    if (fd < 0) return -1;
    struct timeval tv = {.tv_sec = timeout_sec, .tv_usec = 0};
    (void)setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv));
    (void)setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &tv, sizeof(tv));
    if (connect(fd, (struct sockaddr *)&sa, sizeof(sa)) != 0) {
        close(fd);
        return -1;
    }
    return fd;
}

static void spawn_keepalive_worker(const char *self_exe, const char *site, const char *state_dir) {
    pid_t pid = fork();
    if (pid < 0) return;
    if (pid == 0) {
        (void)setsid();
        /* Double-fork so parent never leaves a zombie; detach all inherited fds! */
        pid_t pid2 = fork();
        if (pid2 != 0) _exit(0);
        int devnull = open("/dev/null", O_RDWR);
        if (devnull >= 0) {
            dup2(devnull, 0);
            dup2(devnull, 1);
            dup2(devnull, 2);
            if (devnull > 2) close(devnull);
        }
        for (int fd = 3; fd < 64; fd++) close(fd);
        char *const argv[] = {(char *)self_exe, "serve", "--site", (char *)site,
                              "--state-dir", (char *)state_dir, "--idle", "25", NULL};
        execv(self_exe, argv);
        _exit(127);
    }
    int st = 0;
    while (waitpid(pid, &st, 0) < 0 && errno == EINTR) {}
}

/* Returns >=0 (exit code) if Keep-Alive worker handled request; -1 to fallback. */
static int try_keepalive_get(const char *site, const char *state_dir,
                             const char *url, const char *accept, const char *sec_site,
                             const char *referer, const char *origin, const char *cookie_hdr,
                             long connect_timeout, long max_time, size_t max_bytes,
                             int json_only, int use_jar) {
    char sock_path[108];
    int sn = snprintf(sock_path, sizeof(sock_path), "%s/cf-%s.sock", state_dir, site);
    if (sn <= 0 || (size_t)sn >= sizeof(sock_path)) return -1;

    int fd = connect_keepalive_sock(sock_path, max_time + 3);
    if (fd < 0) {
        char self_exe[512];
        ssize_t el = readlink("/proc/self/exe", self_exe, sizeof(self_exe) - 1);
        if (el <= 0) return -1;
        self_exe[el] = '\0';
        spawn_keepalive_worker(self_exe, site, state_dir);
        for (int i = 0; i < 12 && fd < 0; i++) {
            usleep(10000);
            fd = connect_keepalive_sock(sock_path, max_time + 3);
        }
        if (fd < 0) return -1;
    }

    StrBuf req = {0};
    sb_appendf(&req, "url=%s\n", url);
    sb_appendf(&req, "accept=%s\n", accept);
    sb_appendf(&req, "sec_site=%s\n", sec_site);
    if (referer) sb_appendf(&req, "referer=%s\n", referer);
    if (origin) sb_appendf(&req, "origin=%s\n", origin);
    if (cookie_hdr) sb_appendf(&req, "cookie=%s\n", cookie_hdr);
    sb_appendf(&req, "connect_timeout=%ld\n", connect_timeout);
    sb_appendf(&req, "max_time=%ld\n", max_time);
    sb_appendf(&req, "max_bytes=%zu\n", max_bytes);
    sb_appendf(&req, "json_only=%d\n", json_only);
    sb_appendf(&req, "use_jar=%d\n", use_jar);

    uint32_t rlen = (uint32_t)req.len;
    signal(SIGPIPE, SIG_IGN);
    if (rlen == 0 || rlen > 16384 ||
        write_all(fd, (const char *)&rlen, sizeof(rlen)) != 0 ||
        write_all(fd, req.buf, req.len) != 0) {
        sb_free(&req);
        close(fd);
        return -1;
    }
    sb_free(&req);

    uint32_t hdr[2] = {1, 0}; /* [rc, body_len] */
    if (read_all(fd, hdr, sizeof(hdr)) != 0) {
        close(fd);
        return -1;
    }
    uint32_t rc = hdr[0], blen = hdr[1];
    if (blen > max_bytes) {
        close(fd);
        return 3;
    }
    char chunk[8192];
    uint32_t left = blen;
    while (left > 0) {
        size_t want = left < sizeof(chunk) ? left : sizeof(chunk);
        if (read_all(fd, chunk, want) != 0) {
            close(fd);
            return -1;
        }
        if (rc == 0 && write_all(STDOUT_FILENO, chunk, want) != 0) {
            close(fd);
            return 1;
        }
        left -= (uint32_t)want;
    }
    close(fd);
    return (int)rc;
}

static volatile sig_atomic_t g_serve_stop = 0;
static void serve_sig(int sig) { (void)sig; g_serve_stop = 1; }

static int cmd_serve(int argc, char **argv) {
    const char *site = "default";
    const char *state_dir = "/tmp/lx06-online-music";
    int idle_sec = 25;
    for (int i = 0; i < argc; i++) {
        if (strcmp(argv[i], "--site") == 0 && i + 1 < argc) site = argv[++i];
        else if (strcmp(argv[i], "--state-dir") == 0 && i + 1 < argc) state_dir = argv[++i];
        else if (strcmp(argv[i], "--idle") == 0 && i + 1 < argc) idle_sec = atoi(argv[++i]);
    }
    if (!site_name_valid(site)) return 2;
    if (idle_sec < 3 || idle_sec > 120) idle_sec = 25;

    (void)mkdir(state_dir, 0700);
    char lock_path[600], sock_path[108], jar_path[600], jar_lock[600];
    snprintf(lock_path, sizeof(lock_path), "%s/cf-%s.lock", state_dir, site);
    snprintf(jar_path, sizeof(jar_path), "%s/%s-jar.txt", state_dir, site);
    snprintf(jar_lock, sizeof(jar_lock), "%s/%s-jar.lock", state_dir, site);
    int sn = snprintf(sock_path, sizeof(sock_path), "%s/cf-%s.sock", state_dir, site);
    if (sn <= 0 || (size_t)sn >= sizeof(sock_path)) return 2;

    int lfd = open(lock_path, O_CREAT | O_RDWR | O_CLOEXEC | O_NOFOLLOW, 0600);
    if (lfd < 0 || flock(lfd, LOCK_EX | LOCK_NB) != 0) {
        if (lfd >= 0) close(lfd);
        return 0;
    }

    LibcurlApi api;
    if (!libcurl_load(&api) || api.global_init(3L) != 0) {
        close(lfd);
        return 1;
    }
    void *curl = api.easy_init();
    if (!curl) {
        api.global_cleanup();
        dlclose(api.dl);
        close(lfd);
        return 1;
    }

    int sfd = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
    if (sfd < 0) {
        api.easy_cleanup(curl); api.global_cleanup(); dlclose(api.dl); close(lfd);
        return 1;
    }
    struct sockaddr_un sa;
    memset(&sa, 0, sizeof(sa));
    sa.sun_family = AF_UNIX;
    strcpy(sa.sun_path, sock_path);
    unlink(sock_path);
    umask(077);
    if (bind(sfd, (struct sockaddr *)&sa, sizeof(sa)) != 0 || listen(sfd, 8) != 0) {
        close(sfd);
        api.easy_cleanup(curl); api.global_cleanup(); dlclose(api.dl); close(lfd);
        return 1;
    }

    signal(SIGPIPE, SIG_IGN);
    signal(SIGTERM, serve_sig);
    signal(SIGINT, serve_sig);

    const char *cert = getenv("SSL_CERT_FILE");
    if ((!cert || !*cert) && access("/etc/ssl/certs/ca-certificates.crt", R_OK) == 0)
        cert = "/etc/ssl/certs/ca-certificates.crt";

    while (!g_serve_stop) {
        struct pollfd pfd = {.fd = sfd, .events = POLLIN, .revents = 0};
        int pr = poll(&pfd, 1, idle_sec * 1000);
        if (pr <= 0) break; /* idle timeout or signal */

        int cfd = accept(sfd, NULL, NULL);
        if (cfd < 0) continue;
        struct timeval tv = {.tv_sec = 5, .tv_usec = 0};
        (void)setsockopt(cfd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv));
        (void)setsockopt(cfd, SOL_SOCKET, SO_SNDTIMEO, &tv, sizeof(tv));

        uint32_t rlen = 0;
        if (read_all(cfd, &rlen, sizeof(rlen)) != 0 || rlen == 0 || rlen > 16384) {
            close(cfd);
            continue;
        }
        char *rbuf = xmalloc(rlen + 1);
        if (read_all(cfd, rbuf, rlen) != 0) {
            free(rbuf);
            close(cfd);
            continue;
        }
        rbuf[rlen] = '\0';

        const char *url = NULL, *accept = "application/json, text/plain, */*";
        const char *sec_site = "same-origin", *referer = NULL, *origin = NULL, *cookie = NULL;
        long connect_timeout = 3, max_time = 6;
        size_t max_bytes = 524288;
        int json_only = 0, use_jar = 1;

        char *line = rbuf;
        while (line && *line) {
            char *nl = strchr(line, '\n');
            if (nl) *nl = '\0';
            if (strncmp(line, "url=", 4) == 0) url = line + 4;
            else if (strncmp(line, "accept=", 7) == 0) accept = line + 7;
            else if (strncmp(line, "sec_site=", 9) == 0) sec_site = line + 9;
            else if (strncmp(line, "referer=", 8) == 0) referer = line + 8;
            else if (strncmp(line, "origin=", 7) == 0) origin = line + 7;
            else if (strncmp(line, "cookie=", 7) == 0) cookie = line + 7;
            else if (strncmp(line, "connect_timeout=", 16) == 0) connect_timeout = atol(line + 16);
            else if (strncmp(line, "max_time=", 9) == 0) max_time = atol(line + 9);
            else if (strncmp(line, "max_bytes=", 10) == 0) max_bytes = (size_t)parse_ll(line + 10);
            else if (strncmp(line, "json_only=", 10) == 0) json_only = atoi(line + 10);
            else if (strncmp(line, "use_jar=", 8) == 0) use_jar = atoi(line + 8);
            line = nl ? nl + 1 : NULL;
        }

        char *req_host = NULL, *req_path = NULL;
        uint32_t out_rc = 1;
        StrBuf body = {0};
        if (url && parse_https_url(url, &req_host, &req_path)) {
            Jar jar = {0};
            if (use_jar) jar_load(&jar, jar_path);
            for (int attempt = 0; attempt < 2; attempt++) {
                body.len = 0;
                LibcurlCtx ctx = {&jar, req_host, use_jar, json_only, max_bytes, 0, 0, 0, &body};
                int res = libcurl_perform_on_handle(&api, curl, url, cert, accept, sec_site,
                                                    referer, origin, cookie,
                                                    connect_timeout, max_time, &ctx);
                if (ctx.rejected) {
                    out_rc = (uint32_t)ctx.rejected;
                    break;
                }
                if (res == 0) {
                    out_rc = (ctx.status >= 200 && ctx.status < 300) ? 0 : 1;
                    break;
                }
                /* Stale Keep-Alive connection: reset handle and retry once cleanly. */
                if (attempt == 0 && (res == 52 || res == 55 || res == 56) && body.len == 0) {
                    api.easy_reset(curl);
                    continue;
                }
                out_rc = 1;
                break;
            }
            if (use_jar && jar.dirty) (void)jar_save_atomic(&jar, jar_path, jar_lock);
            jar_free(&jar);
            free(req_host);
            free(req_path);
        }

        uint32_t hdr[2] = {out_rc, out_rc == 0 ? (uint32_t)body.len : 0};
        if (write_all(cfd, (const char *)hdr, sizeof(hdr)) == 0 && hdr[1] > 0) {
            (void)write_all(cfd, body.buf, hdr[1]);
        }
        sb_free(&body);
        free(rbuf);
        close(cfd);
    }

    unlink(sock_path);
    close(sfd);
    api.easy_cleanup(curl);
    api.global_cleanup();
    dlclose(api.dl);
    close(lfd);
    return 0;
}

/* ---------- Core HTTPS Streaming Execution via System curl ---------- */

static int cmd_get(int argc, char **argv) {
    const char *site = "default";
    const char *base_url = NULL;
    const char *account_file = NULL;
    const char *state_dir = "/tmp/lx06-online-music";
    const char *referer = NULL;
    const char *origin = NULL;
    const char *sec_site = "same-origin";
    const char *accept = "application/json, text/plain, */*";
    long connect_timeout = 3;
    long max_time = 6;
    size_t max_bytes = 524288;
    int json_only = 0;
    int use_jar = 1;
    int keepalive = 0;
    const char *params[32];
    size_t nparams = 0;

    for (int i = 0; i < argc; i++) {
        if (strcmp(argv[i], "--site") == 0 && i + 1 < argc) site = argv[++i];
        else if (strcmp(argv[i], "--url") == 0 && i + 1 < argc) base_url = argv[++i];
        else if (strcmp(argv[i], "--account") == 0 && i + 1 < argc) account_file = argv[++i];
        else if (strcmp(argv[i], "--state-dir") == 0 && i + 1 < argc) state_dir = argv[++i];
        else if (strcmp(argv[i], "--referer") == 0 && i + 1 < argc) referer = argv[++i];
        else if (strcmp(argv[i], "--origin") == 0 && i + 1 < argc) origin = argv[++i];
        else if (strcmp(argv[i], "--sec-site") == 0 && i + 1 < argc) sec_site = argv[++i];
        else if (strcmp(argv[i], "--accept") == 0 && i + 1 < argc) accept = argv[++i];
        else if (strcmp(argv[i], "--connect-timeout") == 0 && i + 1 < argc) connect_timeout = atol(argv[++i]);
        else if (strcmp(argv[i], "--max-time") == 0 && i + 1 < argc) max_time = atol(argv[++i]);
        else if (strcmp(argv[i], "--max-bytes") == 0 && i + 1 < argc) {
            long long mb = parse_ll(argv[++i]);
            max_bytes = mb > 0 ? (size_t)mb : 0;
        }
        else if (strcmp(argv[i], "--data-urlencode") == 0 && i + 1 < argc) {
            if (nparams >= 32) return 2;
            params[nparams++] = argv[++i];
        } else if (strcmp(argv[i], "--json-only") == 0) json_only = 1;
        else if (strcmp(argv[i], "--no-jar") == 0) use_jar = 0;
        else if (strcmp(argv[i], "--keepalive") == 0) keepalive = 1;
        else return 2;
    }

    if (!base_url || !site_name_valid(site)) return 2;
    if (connect_timeout < 1 || connect_timeout > 15) connect_timeout = 3;
    if (max_time < 1 || max_time > 30) max_time = 6;
    if (max_bytes < 1024 || max_bytes > 2097152) max_bytes = 524288;
    if (strcmp(sec_site, "same-origin") != 0 && strcmp(sec_site, "same-site") != 0 &&
        strcmp(sec_site, "cross-site") != 0 && strcmp(sec_site, "none") != 0)
        return 2;
    if (referer && (strncmp(referer, "https://", 8) != 0 || has_ctrl_or_quote(referer))) return 2;
    if (origin && (strncmp(origin, "https://", 8) != 0 || has_ctrl_or_quote(origin))) return 2;
    if (has_ctrl_or_quote(accept)) return 2;

    StrBuf full_url = {0};
    sb_append(&full_url, base_url);
    int has_q = (strchr(base_url, '?') != NULL);
    for (size_t i = 0; i < nparams; i++) {
        const char *eq = strchr(params[i], '=');
        if (!eq || eq == params[i]) {
            sb_free(&full_url);
            return 2;
        }
        sb_append_ch(&full_url, has_q ? '&' : '?');
        has_q = 1;
        char *key = xstrndup(params[i], (size_t)(eq - params[i]));
        append_url_encoded(&full_url, key);
        free(key);
        sb_append_ch(&full_url, '=');
        append_url_encoded(&full_url, eq + 1);
    }

    char *req_host = NULL, *req_path = NULL;
    if (!parse_https_url(full_url.buf, &req_host, &req_path)) {
        sb_free(&full_url);
        return 2;
    }

    (void)mkdir(state_dir, 0700);
    char jar_path[600], lock_path[600];
    snprintf(jar_path, sizeof(jar_path), "%s/%s-jar.txt", state_dir, site);
    snprintf(lock_path, sizeof(lock_path), "%s/%s-jar.lock", state_dir, site);

    Jar jar = {0};
    if (use_jar) jar_load(&jar, jar_path);

    char *acct_raw = read_account_cookie(account_file);
    char *cookie_hdr = build_merged_cookie_header(&jar, req_host, req_path, acct_raw);
    free(acct_raw);

    const char *cert = getenv("SSL_CERT_FILE");
    if ((!cert || !*cert) && access("/etc/ssl/certs/ca-certificates.crt", R_OK) == 0)
        cert = "/etc/ssl/certs/ca-certificates.crt";

    if (!getenv("LX06_CURL_BIN")) {
        if (keepalive) {
            int krc = try_keepalive_get(site, state_dir, full_url.buf, accept, sec_site,
                                        referer, origin, cookie_hdr, connect_timeout, max_time,
                                        max_bytes, json_only, use_jar);
            if (krc >= 0) {
                free(cookie_hdr);
                sb_free(&full_url);
                jar_free(&jar);
                free(req_host);
                free(req_path);
                return krc;
            }
        }
        LibcurlCtx lctx = {&jar, req_host, use_jar, json_only, max_bytes, 0, 0, 0, NULL};
        int lrc = try_libcurl_get(full_url.buf, cert, accept, sec_site, referer, origin,
                                  cookie_hdr, connect_timeout, max_time, &lctx);
        if (lrc >= 0) {
            if (use_jar && jar.dirty) (void)jar_save_atomic(&jar, jar_path, lock_path);
            free(cookie_hdr);
            sb_free(&full_url);
            jar_free(&jar);
            free(req_host);
            free(req_path);
            return lrc;
        }
    }

    StrBuf cfg = {0};
    sb_append(&cfg, "# chrome-fetch\n");
    sb_append_cfg_quoted(&cfg, "url = \"", full_url.buf);
    sb_append(&cfg, "proto = \"=https\"\n");
    sb_append(&cfg, "ipv4\n");
    sb_append(&cfg, "include\n");
    sb_append(&cfg, "silent\n");
    sb_append(&cfg, "show-error\n");
    sb_appendf(&cfg, "connect-timeout = %ld\n", connect_timeout);
    sb_appendf(&cfg, "max-time = %ld\n", max_time);

    if (cert && *cert && !has_ctrl_or_quote(cert))
        sb_append_cfg_quoted(&cfg, "cacert = \"", cert);

    sb_append_cfg_quoted(&cfg, "user-agent = \"", CHROME_UA);
    sb_append_cfg_quoted(&cfg, "header = \"Accept: ", accept);
    sb_append(&cfg, "header = \"Accept-Language: zh-CN,zh;q=0.9,en;q=0.8\"\n");
    sb_append(&cfg, "header = \"sec-ch-ua: \\\"Google Chrome\\\";v=\\\"131\\\", \\\"Chromium\\\";v=\\\"131\\\", \\\"Not_A Brand\\\";v=\\\"24\\\"\"\n");
    sb_append(&cfg, "header = \"sec-ch-ua-mobile: ?0\"\n");
    sb_append(&cfg, "header = \"sec-ch-ua-platform: \\\"Windows\\\"\"\n");
    sb_append(&cfg, "header = \"Sec-Fetch-Dest: empty\"\n");
    sb_append(&cfg, "header = \"Sec-Fetch-Mode: cors\"\n");
    sb_appendf(&cfg, "header = \"Sec-Fetch-Site: %s\"\n", sec_site);
    if (referer) sb_append_cfg_quoted(&cfg, "header = \"Referer: ", referer);
    if (origin) sb_append_cfg_quoted(&cfg, "header = \"Origin: ", origin);
    if (cookie_hdr) sb_append_cfg_quoted(&cfg, "header = \"Cookie: ", cookie_hdr);

    free(cookie_hdr);
    sb_free(&full_url);

    int in_pipe[2], out_pipe[2];
    if (pipe(in_pipe) != 0) {
        sb_free(&cfg);
        jar_free(&jar);
        free(req_host);
        free(req_path);
        return 1;
    }
    if (pipe(out_pipe) != 0) {
        close(in_pipe[0]); close(in_pipe[1]);
        sb_free(&cfg);
        jar_free(&jar);
        free(req_host);
        free(req_path);
        return 1;
    }

    const char *curl_bin = getenv("LX06_CURL_BIN");
    if (!curl_bin || !*curl_bin) curl_bin = "/usr/bin/curl";

    pid_t pid = fork();
    if (pid < 0) {
        close(in_pipe[0]); close(in_pipe[1]);
        close(out_pipe[0]); close(out_pipe[1]);
        sb_free(&cfg);
        jar_free(&jar);
        free(req_host);
        free(req_path);
        return 1;
    }
    if (pid == 0) {
        (void)prctl(PR_SET_PDEATHSIG, SIGTERM);
        dup2(in_pipe[0], STDIN_FILENO);
        dup2(out_pipe[1], STDOUT_FILENO);
        close(in_pipe[0]); close(in_pipe[1]);
        close(out_pipe[0]); close(out_pipe[1]);
        int devnull = open("/dev/null", O_WRONLY);
        if (devnull >= 0) {
            dup2(devnull, STDERR_FILENO);
            close(devnull);
        }
        char *const cargv[] = {(char *)curl_bin, "-q", "--config", "-", NULL};
        execv(curl_bin, cargv);
        _exit(127);
    }

    close(in_pipe[0]);
    close(out_pipe[1]);

    signal(SIGPIPE, SIG_IGN);
    int cfg_ok = (write_all(in_pipe[1], cfg.buf, cfg.len) == 0);
    close(in_pipe[1]);
    sb_free(&cfg);

    int ret = 1;
    int headers_done = 0;
    size_t body_written = 0;
    StrBuf hbuf = {0};
    char chunk[8192];

    if (cfg_ok) {
        for (;;) {
            ssize_t n = read(out_pipe[0], chunk, sizeof(chunk));
            if (n < 0) {
                if (errno == EINTR) continue;
                ret = 1;
                break;
            }
            if (n == 0) {
                if (headers_done) ret = 0;
                break;
            }
            if (!headers_done) {
                if (hbuf.len + (size_t)n > MAX_HEADER_BYTES + sizeof(chunk)) {
                    ret = 3;
                    break;
                }
                sb_append_mem(&hbuf, chunk, (size_t)n);
                for (;;) {
                    size_t sep_len = 0;
                    const char *sep = find_header_end(hbuf.buf, hbuf.len, &sep_len);
                    if (!sep) break;
                    size_t hlen = (size_t)(sep - hbuf.buf);
                    char *block = xstrndup(hbuf.buf, hlen);
                    int status = parse_http_status(block);
                    size_t consume = hlen + sep_len;
                    size_t remain = hbuf.len - consume;
                    memmove(hbuf.buf, hbuf.buf + consume, remain);
                    hbuf.len = remain;
                    hbuf.buf[remain] = '\0';

                    if (status >= 100 && status < 200) {
                        free(block);
                        continue;
                    }
                    if (use_jar) absorb_headers(&jar, req_host, block);
                    int ok_ct = !json_only || content_type_allowed_json(block);
                    free(block);

                    if (status < 200 || status >= 300) {
                        ret = 1;
                        goto stop_stream;
                    }
                    if (!ok_ct) {
                        ret = 3;
                        goto stop_stream;
                    }
                    headers_done = 1;
                    if (hbuf.len > 0) {
                        if (hbuf.len > max_bytes) {
                            ret = 3;
                            goto stop_stream;
                        }
                        if (write_all(STDOUT_FILENO, hbuf.buf, hbuf.len) != 0) {
                            ret = 1;
                            goto stop_stream;
                        }
                        body_written += hbuf.len;
                        hbuf.len = 0;
                    }
                    break;
                }
            } else {
                if (body_written + (size_t)n > max_bytes) {
                    ret = 3;
                    goto stop_stream;
                }
                if (write_all(STDOUT_FILENO, chunk, (size_t)n) != 0) {
                    ret = 1;
                    goto stop_stream;
                }
                body_written += (size_t)n;
            }
        }
    }

stop_stream:
    close(out_pipe[0]);
    sb_free(&hbuf);

    if (ret != 0) {
        (void)kill(pid, SIGTERM);
    }
    int wstatus = 0;
    while (waitpid(pid, &wstatus, 0) < 0 && errno == EINTR) {}
    if (ret == 0 && (!WIFEXITED(wstatus) || WEXITSTATUS(wstatus) != 0)) {
        ret = 1;
    }

    if (use_jar && jar.dirty) {
        (void)jar_save_atomic(&jar, jar_path, lock_path);
    }

    jar_free(&jar);
    free(req_host);
    free(req_path);
    return ret;
}

static int cmd_status(int argc, char **argv) {
    const char *site = "douyin";
    const char *state_dir = "/tmp/lx06-online-music";
    const char *account_file = NULL;
    for (int i = 0; i < argc; i++) {
        if (strcmp(argv[i], "--site") == 0 && i + 1 < argc) site = argv[++i];
        else if (strcmp(argv[i], "--state-dir") == 0 && i + 1 < argc) state_dir = argv[++i];
        else if (strcmp(argv[i], "--account") == 0 && i + 1 < argc) account_file = argv[++i];
    }
    if (!site_name_valid(site)) return 2;
    char jar_path[600];
    snprintf(jar_path, sizeof(jar_path), "%s/%s-jar.txt", state_dir, site);
    Jar jar = {0};
    jar_load(&jar, jar_path);
    char *acct = read_account_cookie(account_file);
    printf("site=%s jar=%s cookies=%zu account=%s\n",
           site, access(jar_path, R_OK) == 0 ? "ok" : "none",
           jar.count, acct ? "loaded" : "none");
    free(acct);
    jar_free(&jar);
    return 0;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: chrome-fetch get --site SITE --url HTTPS_URL [options] | status --site SITE\n");
        return 2;
    }
    if (strcmp(argv[1], "get") == 0) return cmd_get(argc - 2, argv + 2);
    if (strcmp(argv[1], "serve") == 0) return cmd_serve(argc - 2, argv + 2);
    if (strcmp(argv[1], "status") == 0) return cmd_status(argc - 2, argv + 2);
    return 2;
}
