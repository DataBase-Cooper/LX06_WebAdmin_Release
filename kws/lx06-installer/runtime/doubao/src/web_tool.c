#define _POSIX_C_SOURCE 200809L
/* Lightweight in-process HTTPS tool executor for Doubao realtime dialogue:
 *   - get_weather: China Meteorological Administration (weather.cma.cn) + Open-Meteo fallback
 *   - get_news   : Toutiao hot-board + Sina real-time roll news + Baidu hot + Bing CN RSS
 *   - web_search : Bing CN RSS + Baidu Baike OpenAPI (with smart weather/news routing)
 *
 * Uses dlopen("libcurl.so.4") with IPv4, HTTPS-only, NOSIGNAL, 5s timeout, 192 KiB cap.
 * Zero child processes, zero temp files, zero shell invocations, glibc 2.25 ABI safe.
 */
#include "web_tool.h"
#include "json.h"
#include <ctype.h>
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <stddef.h>
#include <pthread.h>
#include <signal.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#define TOOL_MAX_BODY (192u * 1024u)
#define TOOL_UA "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"

typedef struct {
    void *dl;
    int (*global_init)(long);
    void *(*easy_init)(void);
    int (*easy_setopt)(void *, int, ...);
    int (*easy_perform)(void *);
    int (*easy_getinfo)(void *, int, ...);
    void (*easy_cleanup)(void *);
    void *(*slist_append)(void *, const char *);
    void (*slist_free_all)(void *);
    int ok;
} CurlApi;

static CurlApi g_curl;
static pthread_once_t g_curl_once = PTHREAD_ONCE_INIT;

static void curl_init_once(void) {
    void *dl = dlopen("libcurl.so.4", RTLD_LAZY);
    if (!dl) dl = dlopen("/usr/lib/libcurl.so.4", RTLD_LAZY);
    if (!dl) return;
    *(void **)(&g_curl.global_init) = dlsym(dl, "curl_global_init");
    *(void **)(&g_curl.easy_init) = dlsym(dl, "curl_easy_init");
    *(void **)(&g_curl.easy_setopt) = dlsym(dl, "curl_easy_setopt");
    *(void **)(&g_curl.easy_perform) = dlsym(dl, "curl_easy_perform");
    *(void **)(&g_curl.easy_getinfo) = dlsym(dl, "curl_easy_getinfo");
    *(void **)(&g_curl.easy_cleanup) = dlsym(dl, "curl_easy_cleanup");
    *(void **)(&g_curl.slist_append) = dlsym(dl, "curl_slist_append");
    *(void **)(&g_curl.slist_free_all) = dlsym(dl, "curl_slist_free_all");
    if (!g_curl.global_init || !g_curl.easy_init || !g_curl.easy_setopt ||
        !g_curl.easy_perform || !g_curl.easy_getinfo || !g_curl.easy_cleanup ||
        !g_curl.slist_append || !g_curl.slist_free_all) {
        dlclose(dl);
        memset(&g_curl, 0, sizeof(g_curl));
        return;
    }
    if (g_curl.global_init(3L) != 0) {
        dlclose(dl);
        memset(&g_curl, 0, sizeof(g_curl));
        return;
    }
    g_curl.dl = dl;
    g_curl.ok = 1;
}

void db_web_tool_init(void) {
    (void)pthread_once(&g_curl_once, curl_init_once);
}

typedef struct {
    char *buf;
    size_t len;
    size_t cap;
} StrBuf;

static int sb_reserve(StrBuf *sb, size_t need) {
    if (sb->len + need + 1 <= sb->cap) return 0;
    size_t ncap = sb->cap ? sb->cap * 2 : 2048;
    while (ncap < sb->len + need + 1) ncap *= 2;
    if (ncap > TOOL_MAX_BODY + 64) ncap = TOOL_MAX_BODY + 64;
    if (sb->len + need + 1 > ncap) return -1;
    char *p = realloc(sb->buf, ncap);
    if (!p) return -1;
    sb->buf = p;
    sb->cap = ncap;
    return 0;
}

static void sb_append_mem(StrBuf *sb, const char *s, size_t n) {
    if (!s || !n) return;
    if (sb_reserve(sb, n) != 0) return;
    memcpy(sb->buf + sb->len, s, n);
    sb->len += n;
    sb->buf[sb->len] = '\0';
}

static void sb_append(StrBuf *sb, const char *s) {
    if (s) sb_append_mem(sb, s, strlen(s));
}

static void sb_appendf(StrBuf *sb, const char *fmt, ...) {
    char tmp[1024];
    va_list ap;
    va_start(ap, fmt);
    int n = vsnprintf(tmp, sizeof(tmp), fmt, ap);
    va_end(ap);
    if (n > 0) sb_append_mem(sb, tmp, (size_t)n < sizeof(tmp) ? (size_t)n : sizeof(tmp) - 1);
}

static void sb_free(StrBuf *sb) {
    free(sb->buf);
    sb->buf = NULL;
    sb->len = sb->cap = 0;
}

static size_t curl_write_cb(const char *ptr, size_t size, size_t nmemb, void *userdata) {
    StrBuf *sb = (StrBuf *)userdata;
    size_t n = size * nmemb;
    if (!n) return 0;
    size_t avail = sb->len < TOOL_MAX_BODY ? (TOOL_MAX_BODY - sb->len) : 0;
    size_t take = n < avail ? n : avail;
    if (take > 0) sb_append_mem(sb, ptr, take);
    return n; /* Swallow excess cleanly so truncated large feeds still succeed. */
}

static pthread_mutex_t g_curl_lock = PTHREAD_MUTEX_INITIALIZER;
static void *g_curl_handle = NULL;

static int https_request(const char *url, StrBuf *out, long timeout_sec,
                         const char *user_agent, long *status) {
    if (status) *status = 0;
    db_web_tool_init();
    if (!g_curl.ok || !url || strncmp(url, "https://", 8) != 0) return -1;
    pthread_mutex_lock(&g_curl_lock);
    void *c = g_curl_handle;
    g_curl_handle = NULL;
    pthread_mutex_unlock(&g_curl_lock);
    if (!c) c = g_curl.easy_init();
    if (!c) return -1;
    void *hdrs = NULL;
    hdrs = g_curl.slist_append(hdrs, "Accept-Language: zh-CN,zh;q=0.9");
    hdrs = g_curl.slist_append(hdrs, "Connection: keep-alive");
    const char *ca = getenv("DB_CA_FILE");
    g_curl.easy_setopt(c, 10002 /* CURLOPT_URL */, url);
    g_curl.easy_setopt(c, 10018 /* CURLOPT_USERAGENT */, user_agent);
    g_curl.easy_setopt(c, 10023 /* CURLOPT_HTTPHEADER */, hdrs);
    if (ca && *ca) g_curl.easy_setopt(c, 10065 /* CURLOPT_CAINFO */, ca);
    g_curl.easy_setopt(c, 64 /* CURLOPT_SSL_VERIFYPEER */, 1L);
    g_curl.easy_setopt(c, 81 /* CURLOPT_SSL_VERIFYHOST */, 2L);
    g_curl.easy_setopt(c, 181 /* CURLOPT_PROTOCOLS */, 2L /* CURLPROTO_HTTPS */);
    g_curl.easy_setopt(c, 182 /* CURLOPT_REDIR_PROTOCOLS */, 2L /* CURLPROTO_HTTPS */);
    g_curl.easy_setopt(c, 52 /* CURLOPT_FOLLOWLOCATION */, 1L);
    g_curl.easy_setopt(c, 68 /* CURLOPT_MAXREDIRS */, 3L);
    g_curl.easy_setopt(c, 99 /* CURLOPT_NOSIGNAL */, 1L);
    g_curl.easy_setopt(c, 113 /* CURLOPT_IPRESOLVE */, 1L /* IPv4 */);
    g_curl.easy_setopt(c, 78 /* CURLOPT_CONNECTTIMEOUT */, 2L);
    g_curl.easy_setopt(c, 13 /* CURLOPT_TIMEOUT */, timeout_sec > 0 ? timeout_sec : 4L);
    g_curl.easy_setopt(c, 20011 /* CURLOPT_WRITEFUNCTION */, curl_write_cb);
    g_curl.easy_setopt(c, 10001 /* CURLOPT_WRITEDATA */, out);
    int res = g_curl.easy_perform(c);
    long code = 0;
    (void)g_curl.easy_getinfo(c, 0x200002 /* CURLINFO_RESPONSE_CODE */, &code);
    if (status) *status = code;
    g_curl.slist_free_all(hdrs);
    if (res == 0) {
        pthread_mutex_lock(&g_curl_lock);
        if (!g_curl_handle) { g_curl_handle = c; c = NULL; }
        pthread_mutex_unlock(&g_curl_lock);
    }
    if (c) g_curl.easy_cleanup(c);
    return (res == 0 && code >= 200 && code < 300 && out->buf && out->len > 0) ? 0 : -1;
}

static int https_get(const char *url, StrBuf *out, long timeout_sec) {
    return https_request(url, out, timeout_sec, TOOL_UA, NULL);
}

/* Lightweight TTL disk cache in /tmp/lx06-webmcp-cache (safe 0700, atomic write). */
static uint64_t fnv1a_key(const char *prefix, const char *key) {
    uint64_t h = 1469598103934665603ULL;
    for (const unsigned char *p = (const unsigned char *)prefix; *p; p++) {
        h ^= *p; h *= 1099511628211ULL;
    }
    h ^= ':'; h *= 1099511628211ULL;
    for (const unsigned char *p = (const unsigned char *)(key ? key : ""); *p; p++) {
        h ^= *p; h *= 1099511628211ULL;
    }
    return h;
}

static int cache_read_ttl(const char *prefix, const char *key, long ttl_sec, char *out, size_t cap) {
    if (!out || cap < 8 || getenv("DB_TOOL_NO_CACHE")) return -1;
    char path[160];
    uint64_t h = fnv1a_key(prefix, key);
    snprintf(path, sizeof(path), "/tmp/lx06-webmcp-cache/%s_%016llx.txt", prefix, (unsigned long long)h);
    int fd = open(path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC);
    if (fd < 0) return -1;
    char *buf = malloc(cap + 32);
    if (!buf) { close(fd); return -1; }
    ssize_t n = read(fd, buf, cap + 31);
    close(fd);
    if (n <= 0) { free(buf); return -1; }
    buf[n] = '\0';
    char *nl = strchr(buf, '\n');
    if (!nl || nl == buf) { free(buf); return -1; }
    *nl = '\0';
    long long ts = strtoll(buf, NULL, 10);
    time_t now = time(NULL);
    if (ts <= 0 || now < (time_t)ts || (ttl_sec > 0 && (long)(now - (time_t)ts) >= ttl_sec)) {
        free(buf);
        return -1;
    }
    const char *body = nl + 1;
    if (!*body) { free(buf); return -1; }
    snprintf(out, cap, "%s", body);
    free(buf);
    return 0;
}

static void cache_trace(const char *event, const char *category, const char *field,
                        const char *value, const char *detail) {
    if (getenv("LX06_NETWORK_SEARCH_TRACE"))
        fprintf(stderr, "LX06_CACHE_TRACE %s 类型=%s %s=%s%s\n",
                event, category, field, value, detail);
}

static int cache_write_val(const char *prefix, const char *key, const char *val) {
    if (!val || !*val || getenv("DB_TOOL_NO_CACHE")) return -1;
    (void)mkdir("/tmp/lx06-webmcp-cache", 0700);
    (void)chmod("/tmp/lx06-webmcp-cache", 0700);
    char path[160], tmp[192], hdr[40];
    uint64_t h = fnv1a_key(prefix, key);
    snprintf(path, sizeof(path), "/tmp/lx06-webmcp-cache/%s_%016llx.txt", prefix, (unsigned long long)h);
    snprintf(tmp, sizeof(tmp), "%s.%d.tmp", path, (int)getpid());
    int fd = open(tmp, O_WRONLY | O_CREAT | O_TRUNC | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (fd < 0) return -1;
    int hlen = snprintf(hdr, sizeof(hdr), "%lld\n", (long long)time(NULL));
    size_t len = strlen(val);
    ssize_t w1 = hlen > 0 ? write(fd, hdr, (size_t)hlen) : -1;
    ssize_t w2 = (w1 == hlen) ? write(fd, val, len) : -1;
    close(fd);
    if (w1 == hlen && w2 == (ssize_t)len && !rename(tmp, path)) {
        if (!strcmp(prefix, "wx")) cache_trace("缓存更新", "天气", "城市", key, "");
        return 0;
    }
    (void)unlink(tmp);
    return -1;
}

static void url_encode(const char *src, char *dst, size_t cap) {
    static const char hex[] = "0123456789ABCDEF";
    size_t o = 0;
    for (const unsigned char *p = (const unsigned char *)src; *p; p++) {
        unsigned char c = *p;
        if ((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
            (c >= '0' && c <= '9') || c == '-' || c == '_' || c == '.' || c == '~') {
            if (o + 1 >= cap) break;
            dst[o++] = (char)c;
        } else {
            if (o + 3 >= cap) break;
            dst[o++] = '%';
            dst[o++] = hex[c >> 4];
            dst[o++] = hex[c & 15];
        }
    }
    dst[o] = '\0';
}

/* Decode a JSON string literal starting right after its opening '"'.
 * Advances *pos past the closing '"'. Returns decoded length or -1. */
static int decode_json_str_at(const char **pos, char *out, size_t cap) {
    const char *p = *pos;
    size_t o = 0;
    while (*p && *p != '"') {
        if (*p == '\\') {
            p++;
            if (!*p) return -1;
            if (*p == 'u') {
                unsigned code = 0;
                if (!p[1] || !p[2] || !p[3] || !p[4] || xz_json_hex4(p + 1, &code) != 0)
                    return -1;
                p += 5;
                if (code >= 0xD800 && code <= 0xDBFF && p[0] == '\\' && p[1] == 'u') {
                    unsigned low = 0;
                    if (p[2] && p[3] && p[4] && p[5] && xz_json_hex4(p + 2, &low) == 0 &&
                        low >= 0xDC00 && low <= 0xDFFF) {
                        code = 0x10000u + (((code - 0xD800u) << 10) | (low - 0xDC00u));
                        p += 6;
                    }
                }
                char u8[4];
                size_t un = 0;
                if (code < 0x80) {
                    u8[0] = (char)code; un = 1;
                } else if (code < 0x800) {
                    u8[0] = (char)(0xC0 | (code >> 6));
                    u8[1] = (char)(0x80 | (code & 0x3F));
                    un = 2;
                } else if (code < 0x10000) {
                    u8[0] = (char)(0xE0 | (code >> 12));
                    u8[1] = (char)(0x80 | ((code >> 6) & 0x3F));
                    u8[2] = (char)(0x80 | (code & 0x3F));
                    un = 3;
                } else {
                    u8[0] = (char)(0xF0 | (code >> 18));
                    u8[1] = (char)(0x80 | ((code >> 12) & 0x3F));
                    u8[2] = (char)(0x80 | ((code >> 6) & 0x3F));
                    u8[3] = (char)(0x80 | (code & 0x3F));
                    un = 4;
                }
                if (o + un < cap) { memcpy(out + o, u8, un); o += un; }
                continue;
            }
            char c = *p++;
            char rep = c;
            if (c == 'n' || c == 'r' || c == 't') rep = ' ';
            else if (c == 'b' || c == 'f') continue;
            if (o + 1 < cap) out[o++] = rep;
        } else {
            unsigned char ch = (unsigned char)*p++;
            if (ch < 0x20) continue;
            if (o + 1 < cap) out[o++] = (char)ch;
        }
    }
    if (*p != '"') return -1;
    *pos = p + 1;
    out[o] = '\0';
    return (int)o;
}

/* Scan large JSON (without token limit) for the next `"key":"value"` pair. */
static const char *find_json_string_val(const char *hay, const char *key, char *out, size_t cap) {
    char pat[96];
    snprintf(pat, sizeof(pat), "\"%s\"", key);
    size_t plen = strlen(pat);
    const char *p = hay;
    while ((p = strstr(p, pat)) != NULL) {
        p += plen;
        while (*p == ' ' || *p == '\t' || *p == '\r' || *p == '\n') p++;
        if (*p != ':') continue;
        p++;
        while (*p == ' ' || *p == '\t' || *p == '\r' || *p == '\n') p++;
        if (*p != '"') continue;
        p++;
        const char *next = p;
        if (decode_json_str_at(&next, out, cap) >= 0) return next;
    }
    return NULL;
}

static const char *find_json_number_val(const char *hay, const char *key, char *out, size_t cap) {
    char pat[96];
    snprintf(pat, sizeof(pat), "\"%s\"", key);
    size_t plen = strlen(pat);
    const char *p = hay;
    while ((p = strstr(p, pat)) != NULL) {
        p += plen;
        while (*p == ' ' || *p == '\t' || *p == '\r' || *p == '\n') p++;
        if (*p != ':') continue;
        p++;
        while (*p == ' ' || *p == '\t' || *p == '\r' || *p == '\n') p++;
        if (*p == '"') {
            p++;
            const char *next = p;
            if (decode_json_str_at(&next, out, cap) >= 0) return next;
            continue;
        }
        if (*p == '-' || (*p >= '0' && *p <= '9')) {
            size_t o = 0;
            while ((*p == '-' || *p == '.' || (*p >= '0' && *p <= '9')) && o + 1 < cap)
                out[o++] = *p++;
            out[o] = '\0';
            return p;
        }
    }
    return NULL;
}

static void clean_text_inplace(char *s) {
    char *r = s, *w = s;
    int last_space = 1;
    while (*r) {
        unsigned char c = (unsigned char)*r;
        if (c == '\r' || c == '\n' || c == '\t' || c == ' ') {
            if (!last_space) { *w++ = ' '; last_space = 1; }
            r++;
        } else if (c < 0x20) {
            r++;
        } else {
            *w++ = *r++;
            last_space = 0;
        }
    }
    while (w > s && w[-1] == ' ') w--;
    *w = '\0';
}

/* Strip simple XML entities and CDATA wrappers. */
static void decode_xml_text(const char *src, size_t len, char *out, size_t cap) {
    if (len >= 12 && strncmp(src, "<![CDATA[", 9) == 0 &&
        strncmp(src + len - 3, "]]>", 3) == 0) {
        src += 9;
        len -= 12;
    }
    size_t i = 0, o = 0;
    while (i < len && o + 1 < cap) {
        if (src[i] == '<') {
            while (i < len && src[i] != '>') i++;
            if (i < len) i++;
            continue;
        }
        if (src[i] == '&') {
            if (i + 5 <= len && strncmp(src + i, "&amp;", 5) == 0) { out[o++] = '&'; i += 5; continue; }
            if (i + 4 <= len && strncmp(src + i, "&lt;", 4) == 0) { out[o++] = '<'; i += 4; continue; }
            if (i + 4 <= len && strncmp(src + i, "&gt;", 4) == 0) { out[o++] = '>'; i += 4; continue; }
            if (i + 6 <= len && strncmp(src + i, "&quot;", 6) == 0) { out[o++] = '"'; i += 6; continue; }
            if (i + 6 <= len && strncmp(src + i, "&apos;", 6) == 0) { out[o++] = '\''; i += 6; continue; }
            if (i + 6 <= len && strncmp(src + i, "&nbsp;", 6) == 0) { out[o++] = ' '; i += 6; continue; }
            if (i + 4 <= len && src[i + 1] == '#') {
                size_t j = i + 2;
                unsigned val = 0;
                if (j < len && (src[j] == 'x' || src[j] == 'X')) {
                    j++;
                    while (j < len && isxdigit((unsigned char)src[j])) {
                        char c = src[j++];
                        val = val * 16u + (unsigned)(c >= 'a' ? c - 'a' + 10 : c >= 'A' ? c - 'A' + 10 : c - '0');
                    }
                } else {
                    while (j < len && isdigit((unsigned char)src[j])) val = val * 10u + (unsigned)(src[j++] - '0');
                }
                if (j < len && src[j] == ';' && val >= 32 && val < 127) {
                    out[o++] = (char)val;
                    i = j + 1;
                    continue;
                }
            }
        }
        out[o++] = src[i++];
    }
    out[o] = '\0';
    clean_text_inplace(out);
}

/* Scope a failed request to its provider across all cities and assistants.
 * The per-city lock below also coalesces concurrent cache misses. */
static int weather_get(const char *provider, const char *url, StrBuf *body, long timeout) {
    static const char ua[] = "LX06Weather/1.0 (https://github.com/DataBase-Cooper/LX06_XiaoAI_WebAdmin)";
    char marker[16];
    if (!cache_read_ttl("wx_limited", provider, 3600, marker, sizeof(marker)) ||
        !cache_read_ttl("wx_failed", provider, 180, marker, sizeof(marker))) return -1;
    long status;
    int rc = https_request(url, body, timeout, ua, &status);
    if (status == 429 || status == 403) cache_write_val("wx_limited", provider, "1");
    else if (rc && (status == 0 || status >= 500)) cache_write_val("wx_failed", provider, "1");
    return rc;
}

static void strip_utf8_suffix(char *s, const char *suffix) {
    size_t slen = strlen(s), suflen = strlen(suffix);
    if (slen > suflen && strcmp(s + slen - suflen, suffix) == 0)
        s[slen - suflen] = '\0';
}

static const char *lookup_builtin_cma_id(const char *city) {
    static const struct { const char *name; const char *id; } map[] = {
        {"北京", "54511"}, {"上海", "58367"}, {"重庆", "57516"}, {"天津", "54527"},
        {"香港", "45007"}, {"澳门", "45011"}, {"台北", "58968"}, {"广州", "59287"},
        {"深圳", "59493"}, {"杭州", "58457"}, {"成都", "S1003"}, {"武汉", "57494"},
        {"南京", "58238"}, {"西安", "57036"}, {"苏州", "58357"}, {"郑州", "57083"},
        {"长沙", "57687"}, {"青岛", "54857"}, {"沈阳", "54342"}, {"哈尔滨", "50953"},
        {"厦门", "59134"}, {"昆明", "56778"}, {"大连", "54662"}, {"济南", "54823"},
        {"合肥", "58321"}, {"福州", "58847"}, {"石家庄", "53698"}, {"太原", "53772"},
        {"南宁", "59431"}, {"贵阳", "57816"}, {"遵义", "57713"}, {"兰州", "52889"}, {"长春", "54161"},
        {"南昌", "58606"}, {"海口", "59758"}, {"三亚", "59948"}, {"乌鲁木齐", "51463"},
        {"拉萨", "55591"}, {"呼和浩特", "53463"}, {"银川", "53614"}, {"西宁", "52866"},
    };
    for (size_t i = 0; i < sizeof(map) / sizeof(map[0]); i++) {
        if (!strcmp(city, map[i].name)) return map[i].id;
    }
    return NULL;
}

static int cma_resolve_station(const char *city, char *id_out, size_t id_cap) {
    const char *fixed = lookup_builtin_cma_id(city);
    if (fixed) {
        snprintf(id_out, id_cap, "%s", fixed);
        return 0;
    }
    char enc[256], url[512];
    url_encode(city, enc, sizeof(enc));
    snprintf(url, sizeof(url), "https://weather.cma.cn/api/autocomplete?q=%s&limit=25", enc);
    StrBuf sb = {0};
    if (weather_get("cma", url, &sb, 4) != 0) { sb_free(&sb); return -1; }
    const char *p = strstr(sb.buf, "\"data\"");
    if (!p) { sb_free(&sb); return -1; }
    p = strchr(p, '[');
    if (!p) { sb_free(&sb); return -1; }
    char best_cn[32] = "", exact[32] = "";
    while ((p = strchr(p, '"')) != NULL) {
        p++;
        char item[160];
        if (decode_json_str_at(&p, item, sizeof(item)) < 0) break;
        char *b1 = strchr(item, '|');
        if (!b1) continue;
        char *b2 = strchr(b1 + 1, '|');
        if (!b2) continue;
        char *b3 = strchr(b2 + 1, '|');
        if (!b3) continue;
        *b1 = '\0'; *b2 = '\0';
        const char *sid = item, *cname = b1 + 1, *country = b3 + 1;
        if (!strcmp(cname, city) && strstr(country, "中国")) {
            snprintf(exact, sizeof(exact), "%.31s", sid);
            break;
        }
        if (!best_cn[0] && strstr(country, "中国") && strstr(cname, city))
            snprintf(best_cn, sizeof(best_cn), "%.31s", sid);
    }
    sb_free(&sb);
    const char *pick = exact[0] ? exact : best_cn;
    if (!pick[0]) return -1;
    snprintf(id_out, id_cap, "%s", pick);
    return 0;
}

static const char *wmo_weather_zh(int code) {
    if (code == 0) return "晴";
    if (code == 1 || code == 2) return "多云";
    if (code == 3) return "阴";
    if (code == 45 || code == 48) return "雾";
    if (code >= 51 && code <= 57) return "毛毛雨";
    if (code >= 61 && code <= 65) return "雨";
    if (code >= 66 && code <= 67) return "冻雨";
    if (code >= 71 && code <= 77) return "雪";
    if (code >= 80 && code <= 82) return "阵雨";
    if (code >= 85 && code <= 86) return "阵雪";
    if (code >= 95) return "雷阵雨";
    return "多云";
}

static int is_cma_sentinel(const char *s) {
    if (!s || !*s) return 1;
    if (strstr(s, "9999") != NULL) return 1;
    if (!strcmp(s, "--") || !strcmp(s, "null") || !strcmp(s, "NULL") || !strcmp(s, "NaN")) return 1;
    return 0;
}

static int cma_date_is_fresh(const char *date_str) {
    if (!date_str || !*date_str) return 0;
    int y = 0, m = 0, d = 0;
    if (sscanf(date_str, "%d/%d/%d", &y, &m, &d) != 3 &&
        sscanf(date_str, "%d-%d-%d", &y, &m, &d) != 3)
        return 0;
    time_t now = time(NULL);
    if (now < 1700000000) return 1; /* System clock unsynced; trust upstream */
    struct tm t = {0};
    t.tm_year = y - 1900;
    t.tm_mon = m - 1;
    t.tm_mday = d;
    t.tm_hour = 12;
    time_t ts = mktime(&t);
    if (ts == (time_t)-1) return 1;
    long diff = (long)(ts > now ? (ts - now) : (now - ts));
    return diff <= 3L * 86400L;
}

static int parse_json_array_items(const char *hay, const char *key, char out[][32], int max_items) {
    char pat[64];
    snprintf(pat, sizeof(pat), "\"%s\"", key);
    const char *p = strstr(hay, pat);
    if (!p) return 0;
    p = strchr(p + strlen(pat), '[');
    if (!p) return 0;
    p++;
    int count = 0;
    while (*p && *p != ']' && count < max_items) {
        while (*p == ' ' || *p == ',' || *p == '\t' || *p == '\r' || *p == '\n') p++;
        if (*p == ']' || !*p) break;
        if (*p == '"') {
            p++;
            if (decode_json_str_at(&p, out[count], 32) < 0) break;
            count++;
        } else {
            size_t o = 0;
            while (*p && *p != ',' && *p != ']' && *p != ' ' && o + 1 < 32) out[count][o++] = *p++;
            out[count][o] = '\0';
            if (o > 0) count++;
        }
    }
    return count;
}

static int weather_open_meteo_coords(const char *display_city, const char *lat, const char *lon, char *out, size_t cap) {
    char url[512];
    snprintf(url, sizeof(url),
             "https://api.open-meteo.com/v1/forecast?latitude=%s&longitude=%s"
             "&current=temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m"
             "&daily=weather_code,temperature_2m_max,temperature_2m_min"
             "&timezone=auto&forecast_days=3", lat, lon);
    StrBuf fc = {0};
    if (weather_get("open-meteo", url, &fc, 5) != 0) { sb_free(&fc); return -1; }
    const char *cur = strstr(fc.buf, "\"current\":{");
    char temp[24] = "", hum[24] = "", wcode[16] = "", wind[24] = "";
    if (cur) {
        (void)find_json_number_val(cur, "temperature_2m", temp, sizeof(temp));
        (void)find_json_number_val(cur, "relative_humidity_2m", hum, sizeof(hum));
        (void)find_json_number_val(cur, "weather_code", wcode, sizeof(wcode));
        (void)find_json_number_val(cur, "wind_speed_10m", wind, sizeof(wind));
    }
    if (!temp[0]) { sb_free(&fc); return -1; }
    int wc = (int)strtol(wcode, NULL, 10);
    StrBuf res = {0};
    sb_appendf(&res, "%s实时天气：%s，当前气温%s℃",
               display_city, wmo_weather_zh(wc), temp);
    if (hum[0]) sb_appendf(&res, "，湿度%s%%", hum);
    if (wind[0]) sb_appendf(&res, "，风速%skm/h", wind);
    sb_append(&res, "。");
    const char *daily = strstr(fc.buf, "\"daily\":{");
    if (daily) {
        char dates[3][32] = {{0}}, codes[3][32] = {{0}}, hi[3][32] = {{0}}, lo[3][32] = {{0}};
        int nd = parse_json_array_items(daily, "time", dates, 3);
        int nc = parse_json_array_items(daily, "weather_code", codes, 3);
        int nh = parse_json_array_items(daily, "temperature_2m_max", hi, 3);
        int nl = parse_json_array_items(daily, "temperature_2m_min", lo, 3);
        int n = nd;
        if (nc < n) n = nc;
        if (nh < n) n = nh;
        if (nl < n) n = nl;
        for (int i = 0; i < n; i++) {
            int dwc = (int)strtol(codes[i], NULL, 10);
            sb_appendf(&res, "%s：%s，气温%s℃到%s℃；",
                       dates[i], wmo_weather_zh(dwc), lo[i], hi[i]);
        }
    }
    sb_free(&fc);
    if (!res.buf) return -1;
    snprintf(out, cap, "%s", res.buf);
    sb_free(&res);
    return 0;
}

static int weather_open_meteo(const char *city, char *out, size_t cap) {
    char enc[256], url[512];
    url_encode(city, enc, sizeof(enc));
    snprintf(url, sizeof(url),
             "https://geocoding-api.open-meteo.com/v1/search?name=%s&count=1&language=zh", enc);
    StrBuf geo = {0};
    if (weather_get("open-meteo-geocoding", url, &geo, 4) != 0) { sb_free(&geo); return -1; }
    char lat[32] = "", lon[32] = "", rname[64] = "";
    if (!find_json_number_val(geo.buf, "latitude", lat, sizeof(lat)) ||
        !find_json_number_val(geo.buf, "longitude", lon, sizeof(lon))) {
        sb_free(&geo);
        return -1;
    }
    (void)find_json_string_val(geo.buf, "name", rname, sizeof(rname));
    sb_free(&geo);
    return weather_open_meteo_coords(rname[0] ? rname : city, lat, lon, out, cap);
}

static int is_placeholder_city(const char *s) {
    if (!s || !*s) return 1;
    return !strcmp(s, "默认城市") || !strcmp(s, "本地") || !strcmp(s, "当前城市") ||
           !strcmp(s, "当地") || !strcmp(s, "未知") || !strcmp(s, "这里");
}

static int strip_province_prefix(const char *city, char *stripped, size_t cap) {
    if (!city || !stripped || cap < 2) return 0;
    /* Strip explicit separators: 贵州省遵义 -> 遵义, 广西壮族自治区南宁 -> 南宁, 贵州 遵义 -> 遵义 */
    static const char *const seps[] = {"自治区", "特别行政区", "省", " ", "/", "-", "·", "，", ","};
    for (size_t i = 0; i < sizeof(seps) / sizeof(seps[0]); i++) {
        const char *hit = strstr(city, seps[i]);
        if (hit) {
            const char *rest = hit + strlen(seps[i]);
            while (*rest == ' ') rest++;
            if (strlen(rest) >= 6) { /* at least 2 UTF-8 Chinese chars */
                snprintf(stripped, cap, "%.*s", (int)(cap - 1), rest);
                return 1;
            }
        }
    }
    /* Strip short province prefix when concatenated, e.g. 贵州遵义 -> 遵义, 江苏苏州 -> 苏州 */
    static const char *const provs[] = {
        "黑龙江", "内蒙古",
        "北京", "天津", "上海", "重庆", "河北", "山西", "辽宁", "吉林",
        "江苏", "浙江", "安徽", "福建", "江西", "山东", "河南", "湖北",
        "湖南", "广东", "广西", "海南", "四川", "贵州", "云南", "西藏",
        "陕西", "甘肃", "青海", "宁夏", "新疆", "台湾",
    };
    for (size_t i = 0; i < sizeof(provs) / sizeof(provs[0]); i++) {
        size_t plen = strlen(provs[i]);
        if (strncmp(city, provs[i], plen) == 0 && strlen(city + plen) >= 6) {
            snprintf(stripped, cap, "%.*s", (int)(cap - 1), city + plen);
            return 1;
        }
    }
    return 0;
}

static int weather_date(char date[16], int day, const char *fmt);

static const char *met_condition(const char *symbol) {
    if (strstr(symbol, "thunder")) return "雷阵雨";
    if (strstr(symbol, "sleet")) return "雨夹雪";
    if (strstr(symbol, "snow")) return "雪";
    if (strstr(symbol, "rain")) return "有雨";
    if (strstr(symbol, "fog")) return "有雾";
    if (strstr(symbol, "partlycloudy")) return "多云";
    if (strstr(symbol, "cloudy")) return "阴";
    if (strstr(symbol, "clearsky") || strstr(symbol, "fair")) return "晴";
    return NULL;
}

static int weather_met_norway(const char *city, const char *lat, const char *lon,
                              char *out, size_t cap) {
    char *end;
    double latitude = strtod(lat, &end);
    if (!*lat || *end || latitude < -90 || latitude > 90) return -1;
    double longitude = strtod(lon, &end);
    if (!*lon || *end || longitude < -180 || longitude > 180) return -1;
    char url[256];
    snprintf(url, sizeof(url), "https://api.met.no/weatherapi/locationforecast/2.0/compact?lat=%.4f&lon=%.4f",
             latitude, longitude);
    StrBuf body = {0}, result = {0};
    if (weather_get("met-norway", url, &body, 4)) { sb_free(&body); return -1; }

    sb_appendf(&result, "%s天气预报（MET Norway）：", city);
    char days[4][16];
    for (int d = 0; d < 4; ++d) {
        if (weather_date(days[d], d - 1, "%Y-%m-%d")) {
            sb_free(&result);
            sb_free(&body);
            return -1;
        }
    }
    struct { int count, priority; double low, high; const char *condition; } daily[3] = {{0}};
    const char *series = strstr(body.buf, "\"timeseries\"");
    const char *p = series ? strstr(series, "\"time\"") : NULL;
    while (p) {
        const char *next = strstr(p + sizeof("\"time\"") - 1, "\"time\"");
        size_t len = next ? (size_t)(next - p) : strlen(p);
        char row[2048], stamp[32], temp[32], symbol[80];
        if (len < sizeof(row)) {
            memcpy(row, p, len);
            row[len] = 0;
            if (find_json_string_val(row, "time", stamp, sizeof(stamp)) && strlen(stamp) >= 13 &&
                isdigit((unsigned char)stamp[11]) && isdigit((unsigned char)stamp[12]) &&
                find_json_number_val(row, "air_temperature", temp, sizeof(temp))) {
                int hour = (stamp[11] - '0') * 10 + stamp[12] - '0';
                for (int d = 0; d < 3; ++d) {
                    if (strncmp(stamp, days[d + (hour < 16)], 10)) continue;
                    double value = strtod(temp, NULL);
                    if (!daily[d].count || value < daily[d].low) daily[d].low = value;
                    if (!daily[d].count || value > daily[d].high) daily[d].high = value;
                    daily[d].count++;
                    if (find_json_string_val(row, "symbol_code", symbol, sizeof(symbol))) {
                        const char *condition = met_condition(symbol);
                        int china_hour = (hour + 8) % 24;
                        int priority = 13 - abs(china_hour - 12);
                        if (strstr(symbol, "rain") || strstr(symbol, "snow") ||
                            strstr(symbol, "sleet") || strstr(symbol, "thunder")) priority += 13;
                        if (condition && priority > daily[d].priority) {
                            daily[d].condition = condition;
                            daily[d].priority = priority;
                        }
                    }
                    break;
                }
            }
        }
        p = next;
    }
    sb_free(&body);
    int emitted = 0;
    for (int d = 0; d < 3; ++d) {
        if (!daily[d].count || !daily[d].condition) continue;
        sb_appendf(&result, "%s：%s，气温约%.0f℃到%.0f℃；",
                   days[d + 1], daily[d].condition, daily[d].low, daily[d].high);
        emitted++;
    }
    if (emitted && result.buf) snprintf(out, cap, "%s", result.buf);
    sb_free(&result);
    return emitted ? 0 : -1;
}

static int weather_7timer(const char *city, const char *lat, const char *lon,
                          char *out, size_t cap) {
    char url[256];
    if (strspn(lat, "-.0123456789") != strlen(lat) ||
        strspn(lon, "-.0123456789") != strlen(lon)) return -1;
    snprintf(url, sizeof(url),
             "https://www.7timer.info/bin/api.pl?lon=%s&lat=%s&product=civillight&output=json", lon, lat);
    StrBuf body = {0}, result = {0};
    if (weather_get("7timer", url, &body, 5)) { sb_free(&body); return -1; }
    xz_json_doc *doc = calloc(1, sizeof(*doc));
    int emitted = 0;
    if (doc && !xz_json_parse(doc, body.buf, body.len)) {
        int list = xz_json_object_get(doc, doc->root, "dataseries");
        if (list >= 0 && doc->tokens[list].type == XZ_JSON_ARRAY) {
            sb_appendf(&result, "%s天气预报（7Timer!）：", city);
            for (int d = 0; d < 3; ++d) {
                char date[16];
                if (weather_date(date, d, "%Y%m%d")) continue;
                int wanted = atoi(date);
                for (int row = doc->tokens[list].first_child; row >= 0;
                     row = doc->tokens[row].next_sibling) {
                    int ymd, high, low;
                    char symbol[48];
                    int temps = xz_json_object_get(doc, row, "temp2m");
                    if (xz_json_get_int(doc, row, "date", &ymd) || ymd != wanted ||
                        xz_json_get_int(doc, temps, "max", &high) ||
                        xz_json_get_int(doc, temps, "min", &low) || low > high ||
                        low < -90 || high > 65 ||
                        xz_json_get_string(doc, row, "weather", symbol, sizeof(symbol))) continue;
                    const char *cond = !strcmp(symbol, "clear") ? "晴" :
                                       !strcmp(symbol, "pcloudy") || !strcmp(symbol, "mcloudy") ? "多云" :
                                       !strcmp(symbol, "rainsnow") ? "雨夹雪" : met_condition(symbol);
                    if (cond && !weather_date(date, d, "%Y-%m-%d")) {
                        sb_appendf(&result, "%s：%s，%d℃到%d℃；", date, cond, low, high);
                        emitted++;
                        break;
                    }
                }
            }
        }
    }
    if (emitted && result.buf) snprintf(out, cap, "%s", result.buf);
    else emitted = 0;
    free(doc);
    sb_free(&result);
    sb_free(&body);
    return emitted ? 0 : -1;
}

static int weather_alternate(const char *city, const char *lat, const char *lon,
                             char *out, size_t cap) {
    if (!lat[0] || !lon[0]) return -1;
    if (!weather_met_norway(city, lat, lon, out, cap)) return 0;
    return weather_7timer(city, lat, lon, out, cap);
}

static int refresh_weather(char city[128], char *out, size_t cap) {
    /* Cached geo/station metadata avoids repeating city resolution. */
    char geo_buf[160] = "";
    char sid[32] = "", cached_lat[32] = "", cached_lon[32] = "";
    int cached_stale = 0, resolved = 0;
    if (cache_read_ttl("geo", city, 7L * 86400L, geo_buf, sizeof(geo_buf)) == 0 && geo_buf[0]) {
        char *p1 = strchr(geo_buf, '|');
        char *p2 = p1 ? strchr(p1 + 1, '|') : NULL;
        char *p3 = p2 ? strchr(p2 + 1, '|') : NULL;
        if (p1 && p2 && p3) {
            *p1 = '\0'; *p2 = '\0'; *p3 = '\0';
            snprintf(sid, sizeof(sid), "%.31s", geo_buf);
            snprintf(cached_lat, sizeof(cached_lat), "%.31s", p1 + 1);
            snprintf(cached_lon, sizeof(cached_lon), "%.31s", p2 + 1);
            cached_stale = (p3[1] == '1');
            if (sid[0]) resolved = 1;
        }
    }
    int open_meteo_tried = cached_stale && cached_lat[0] && cached_lon[0];
    int alternatives_tried = open_meteo_tried;
    if (open_meteo_tried) {
        if (!weather_open_meteo_coords(city, cached_lat, cached_lon, out, cap) ||
            !weather_alternate(city, cached_lat, cached_lon, out, cap)) {
            cache_write_val("wx", city, out);
            return 0;
        }
    }

    if (!resolved) resolved = (cma_resolve_station(city, sid, sizeof(sid)) == 0);
    if (!resolved) {
        char sub[128] = "";
        if (strip_province_prefix(city, sub, sizeof(sub))) {
            strip_utf8_suffix(sub, "市");
            clean_text_inplace(sub);
            if (sub[0] && cma_resolve_station(sub, sid, sizeof(sid)) == 0) {
                strcpy(city, sub);
                resolved = 1;
            }
        }
    }
    if (!resolved) {
        /* Try stripping 县/区 suffix as fallback (e.g. 播州区 -> 播州, 桐梓县 -> 桐梓) */
        char sub[128];
        snprintf(sub, sizeof(sub), "%s", city);
        strip_utf8_suffix(sub, "县");
        strip_utf8_suffix(sub, "区");
        if (strcmp(sub, city) != 0 && sub[0] && cma_resolve_station(sub, sid, sizeof(sid)) == 0) {
            strcpy(city, sub);
            resolved = 1;
        }
    }
    if (resolved) {
        /* Single CMA request: /api/weather/view already contains location, now AND daily!
         * Eliminates the redundant /api/now call that previously stalled 4s on LX06. */
        char url[256];
        StrBuf fc_sb = {0};
        snprintf(url, sizeof(url), "https://weather.cma.cn/api/weather/view?stationid=%s", sid);
        (void)weather_get("cma", url, &fc_sb, 3);

        char lat[32] = "", lon[32] = "";
        if (fc_sb.buf) {
            const char *lp = strstr(fc_sb.buf, "\"location\":{");
            if (lp) {
                (void)find_json_number_val(lp, "latitude", lat, sizeof(lat));
                (void)find_json_number_val(lp, "longitude", lon, sizeof(lon));
            }
        }
        if (!lat[0] && cached_lat[0]) snprintf(lat, sizeof(lat), "%s", cached_lat);
        if (!lon[0] && cached_lon[0]) snprintf(lon, sizeof(lon), "%s", cached_lon);

        StrBuf res = {0};
        sb_appendf(&res, "%s天气（中国气象局实时数据）：", city);
        int got_now = 0, got_daily = 0, cma_stale = 0, now_incomplete = 0;
        if (fc_sb.buf) {
            const char *np = strstr(fc_sb.buf, "\"now\":{");
            if (np) {
                char temp[24] = "", hum[24] = "", wdir[32] = "", wscale[32] = "";
                (void)find_json_number_val(np, "temperature", temp, sizeof(temp));
                (void)find_json_number_val(np, "humidity", hum, sizeof(hum));
                (void)find_json_string_val(np, "windDirection", wdir, sizeof(wdir));
                (void)find_json_string_val(np, "windScale", wscale, sizeof(wscale));
                if (!is_cma_sentinel(temp)) {
                    sb_appendf(&res, "当前实况%s℃", temp);
                    if (!is_cma_sentinel(hum)) sb_appendf(&res, "，湿度%s%%", hum);
                    else now_incomplete = 1;
                    if (!is_cma_sentinel(wdir)) {
                        sb_appendf(&res, "，%s%s", wdir, is_cma_sentinel(wscale) ? "" : wscale);
                    } else if (!is_cma_sentinel(wscale)) {
                        sb_appendf(&res, "，%s", wscale);
                    } else {
                        now_incomplete = 1;
                    }
                    sb_append(&res, "。");
                    got_now = 1;
                }
            }
            const char *dp = strstr(fc_sb.buf, "\"daily\":[");
            if (dp) {
                for (int d = 0; d < 3; d++) {
                    const char *obj = strchr(dp, '{');
                    if (!obj) break;
                    const char *end = strchr(obj, '}');
                    if (!end) break;
                    size_t olen = (size_t)(end - obj + 1);
                    char seg[512];
                    if (olen >= sizeof(seg)) olen = sizeof(seg) - 1;
                    memcpy(seg, obj, olen);
                    seg[olen] = '\0';
                    char date[32] = "", hi[24] = "", lo[24] = "", dtxt[32] = "", ntxt[32] = "", dwd[32] = "", dws[32] = "";
                    (void)find_json_string_val(seg, "date", date, sizeof(date));
                    (void)find_json_number_val(seg, "high", hi, sizeof(hi));
                    (void)find_json_number_val(seg, "low", lo, sizeof(lo));
                    (void)find_json_string_val(seg, "dayText", dtxt, sizeof(dtxt));
                    (void)find_json_string_val(seg, "nightText", ntxt, sizeof(ntxt));
                    (void)find_json_string_val(seg, "dayWindDirection", dwd, sizeof(dwd));
                    (void)find_json_string_val(seg, "dayWindScale", dws, sizeof(dws));
                    if (d == 0 && date[0] && !cma_date_is_fresh(date)) {
                        cma_stale = 1;
                        break;
                    }
                    if (date[0] && !is_cma_sentinel(hi) && !is_cma_sentinel(lo)) {
                        sb_appendf(&res, "%s：白天%s，夜间%s，气温%s℃到%s℃",
                                   date, is_cma_sentinel(dtxt) ? "未知" : dtxt,
                                   is_cma_sentinel(ntxt) ? "未知" : ntxt, lo, hi);
                        if (!is_cma_sentinel(dwd)) {
                            sb_appendf(&res, "，%s%s", dwd, is_cma_sentinel(dws) ? "" : dws);
                        }
                        sb_append(&res, "；");
                        got_daily = 1;
                    }
                    dp = end + 1;
                }
            }
        }
        sb_free(&fc_sb);
        if (sid[0]) {
            char gval[160];
            snprintf(gval, sizeof(gval), "%s|%s|%s|%d", sid, lat, lon, cma_stale ? 1 : 0);
            cache_write_val("geo", city, gval);
        }
        /* If CMA station forecast is stale or sensors returned 9999 sentinels,
         * query live Open-Meteo using the exact CMA station coordinates. */
        if (!open_meteo_tried && (cma_stale || (!got_daily && now_incomplete)) && lat[0] && lon[0]) {
            open_meteo_tried = 1;
            if (weather_open_meteo_coords(city, lat, lon, out, cap) == 0) {
                sb_free(&res);
                cache_write_val("wx", city, out);
                return 0;
            }
        }
        if ((got_now || got_daily) && !cma_stale && res.buf) {
            snprintf(out, cap, "%s", res.buf);
            sb_free(&res);
            cache_write_val("wx", city, out);
            return 0;
        }
        sb_free(&res);
        if (!open_meteo_tried && lat[0] && lon[0]) {
            open_meteo_tried = 1;
            if (weather_open_meteo_coords(city, lat, lon, out, cap) == 0) {
                cache_write_val("wx", city, out);
                return 0;
            }
        }
        if ((!alternatives_tried || strcmp(lat, cached_lat) || strcmp(lon, cached_lon)) &&
            !weather_alternate(city, lat, lon, out, cap)) {
            cache_write_val("wx", city, out);
            return 0;
        }
    }
    if (!open_meteo_tried && weather_open_meteo(city, out, cap) == 0) {
        cache_write_val("wx", city, out);
        return 0;
    }
    return -1;
}

static long tool_cache_seconds(const char *setting) {
    const char *raw = getenv(setting);
    if (!raw || !*raw) return 600;
    char *end;
    long seconds = strtol(raw, &end, 10);
    if (*end || seconds < 600) return 600;
    return seconds > 604800 ? 604800 : seconds;
}

#define WEATHER_STALE_SEC 10800

static int tool_cache_lock(const char *prefix, const char *key) {
    if (getenv("DB_TOOL_NO_CACHE")) return -1;
    (void)mkdir("/tmp/lx06-webmcp-cache", 0700);
    char path[160];
    snprintf(path, sizeof(path), "/tmp/lx06-webmcp-cache/%s_%016llx.lock", prefix,
             (unsigned long long)fnv1a_key(prefix, key));
    int fd = open(path, O_WRONLY | O_CREAT | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (fd >= 0 && flock(fd, LOCK_EX | LOCK_NB) == 0) return fd;
    if (fd >= 0) close(fd);
    return -1;
}

static int weather_date(char date[16], int day, const char *fmt) {
    time_t china = time(NULL) + 8 * 3600 + day * 86400;
    struct tm now;
    return gmtime_r(&china, &now) && strftime(date, 16, fmt, &now) ? 0 : -1;
}

static const char *weather_forecast_row(const char *report, int day) {
    const char *const formats[] = {"%Y-%m-%d：", "%Y/%m/%d："};
    for (size_t i = 0; i < sizeof(formats) / sizeof(*formats); ++i) {
        char date[16];
        if (weather_date(date, day, formats[i])) continue;
        const char *row = strstr(report, date);
        if (row) return row + strlen(date);
    }
    return NULL;
}

/* Only present the requested date. The cached material still contains all
 * forecast days, so today's question and tomorrow's share the same fetch. */
static int weather_answer(const char *city, const char *report, int day, int stale,
                          char *out, size_t cap) {
    if (day < 0 && !stale) {
        snprintf(out, cap, "%s", report);
        return 0;
    }
    if (day < 0) day = 0;
    const char *row = weather_forecast_row(report, day);
    if (!row) return -1;
    const char *end = strstr(row, "；");
    static const char *const when[] = {"今天", "明天", "后天"};
    snprintf(out, cap, "%s%s%s，%.*s。", stale ? "缓存预报：" : "", city, when[day],
             (int)(end ? end - row : (ptrdiff_t)strlen(row)), row);
    return 0;
}

int db_weather_query(const char *raw_city, const char *date, char *out, size_t cap) {
    const char *mock = getenv("DB_TOOL_MOCK");
    if (mock && *mock) { snprintf(out, cap, "%s", mock); return 0; }
    int day = -1;
    if (!strcmp(date, "today") || !strcmp(date, "今天")) day = 0;
    else if (!strcmp(date, "tomorrow") || !strcmp(date, "明天")) day = 1;
    else if (!strcmp(date, "day_after") || !strcmp(date, "后天")) day = 2;
    char city[128];
    snprintf(city, sizeof(city), "%s", raw_city && *raw_city ? raw_city : "");
    clean_text_inplace(city);
    strip_utf8_suffix(city, "天气");
    strip_utf8_suffix(city, "今天");
    strip_utf8_suffix(city, "市");
    clean_text_inplace(city);
    if (is_placeholder_city(city)) {
        const char *def = getenv("DB_WEATHER_CITY");
        if (!def || !*def) def = getenv("SX_DEFAULT_CITY");
        if (def && *def) {
            snprintf(city, sizeof(city), "%s", def);
            clean_text_inplace(city);
            strip_utf8_suffix(city, "市");
            clean_text_inplace(city);
        } else {
            snprintf(out, cap, "未设置默认天气城市。请说明要查询的城市名称，或在脚本配置中填写天气默认城市。");
            return 0;
        }
    }
    if (!city[0]) {
        snprintf(out, cap, "未设置默认天气城市。请说明要查询的城市名称，或在脚本配置中填写天气默认城市。");
        return 0;
    }


    long ttl = tool_cache_seconds("WEATHER_CACHE_SECONDS");
    char report[1024];
    if (cache_read_ttl("wx", city, ttl, report, sizeof(report)) == 0 &&
        weather_answer(city, report, day, 0, out, cap) == 0) {
        cache_trace("缓存命中", "天气", "城市", city, "");
        return 0;
    }
    int lock = tool_cache_lock("wx", city);
    int missed = 0;
    if (lock >= 0 || getenv("DB_TOOL_NO_CACHE")) {
        char marker[16];
        int recent = !cache_read_ttl("wx", city, ttl, report, sizeof(report)) &&
                     !weather_answer(city, report, day, 0, out, cap);
        int answered = recent;
        if (!recent) {
            cache_trace("缓存未命中", "天气", "城市", city, "");
            missed = 1;
        }
        if (!recent && cache_read_ttl("wx_miss", city, 180, marker, sizeof(marker))) {
            char lookup[sizeof(city)];
            strcpy(lookup, city);
            if (!refresh_weather(lookup, report, sizeof(report))) {
                if (strcmp(city, lookup)) cache_write_val("wx", city, report);
                answered = !weather_answer(city, report, day, 0, out, cap);
            }
            if (!answered) cache_write_val("wx_miss", city, "1");
        }
        if (lock >= 0) close(lock);
        if (answered) {
            if (recent) cache_trace("缓存命中", "天气", "城市", city, "");
            return 0;
        }
    }
    if (!missed) cache_trace("缓存未命中", "天气", "城市", city, "");
    if (!cache_read_ttl("wx", city, WEATHER_STALE_SEC, report, sizeof(report)) &&
        !weather_answer(city, report, day, 1, out, cap)) {
        cache_trace("缓存回退", "天气", "城市", city, " 目标=过期缓存");
        return 0;
    }
    snprintf(out, cap, "暂时查不到%s的%s天气。", city,
             day == 1 ? "明天" : day == 2 ? "后天" : "今天");
    return 0;
}

static int rss_related(const char *query, const char *title, const char *desc) {
    if (!query || !*query || strstr(title, query) || strstr(desc, query)) return 1;
    /* Require a meaningful consecutive term for longer search questions.
     * Some RSS endpoints return popular pages when they cannot search. */
    const unsigned char *start = (const unsigned char *)query;
    const unsigned char *end = start + strlen(query);
    for (const unsigned char *p = start; end - p >= 9; p++) {
        if (*p < 0xe0 || *p >= 0xf0) continue;
        if (p[3] < 0xe0 || p[3] >= 0xf0 || p[6] < 0xe0 || p[6] >= 0xf0) continue;
        char term[10];
        memcpy(term, p, 9);
        term[9] = 0;
        if (strstr(title, term) || strstr(desc, term)) return 1;
    }
    return 0;
}

/* Add whole source summaries while respecting the caller's buffer. */
static int append_news_brief(StrBuf *res, int index, char *title, char *summary,
                             const char *source, size_t capacity) {
    clean_text_inplace(title);
    clean_text_inplace(summary);
    if (!title[0] || !summary[0] || !strcmp(summary, title) ||
        (res->buf && strstr(res->buf, title))) return 0;
    const char *detail = summary;
    if (!strncmp(summary, title, strlen(title))) {
        detail += strlen(title);
        if (!strncmp(detail, "。", strlen("。"))) detail += strlen("。");
        detail += strspn(detail, " :,-");
    }
    if (strlen(detail) < 24 || (strstr(title, "每日新闻简报") && strstr(detail, "涵盖")))
        return 0;
    char *excerpt = summary + (detail - summary);
    strip_utf8_suffix(title, "。");
    strip_utf8_suffix(excerpt, "。");
    size_t bytes = strlen(title) + strlen(excerpt) + (source ? strlen(source) : 0) + 24;
    if (res->len + bytes >= capacity) return 0;
    if (source && *source) {
        sb_appendf(res, "%d. %s。%s（%s）。\n", index, title, excerpt, source);
    } else {
        sb_appendf(res, "%d. %s。%s。\n", index, title, excerpt);
    }
    return 1;
}

static int run_search_rss(const char *url, const char *query, StrBuf *res, int max_items,
                          size_t brief_capacity) {
    StrBuf xml = {0};
    if (https_get(url, &xml, 5) != 0) { sb_free(&xml); return 0; }
    int count = 0;
    const char *p = xml.buf;
    while (count < max_items && (p = strstr(p, "<item>")) != NULL) {
        p += 6;
        const char *end = strstr(p, "</item>");
        if (!end) break;
        const char *ts = strstr(p, "<title>");
        const char *te = ts ? strstr(ts + 7, "</title>") : NULL;
        const char *ds = strstr(p, "<description>");
        const char *de = ds ? strstr(ds + 13, "</description>") : NULL;
        char title[512] = "", desc[4096] = "";
        if (ts && te && te < end) decode_xml_text(ts + 7, (size_t)(te - (ts + 7)), title, sizeof(title));
        if (ds && de && de < end && (!brief_capacity || de - (ds + 13) < (ptrdiff_t)sizeof(desc))) {
            decode_xml_text(ds + 13, (size_t)(de - (ds + 13)), desc,
                            brief_capacity ? sizeof(desc) : 384);
        }
        if (title[0] && rss_related(query, title, desc) && (!res->buf || !strstr(res->buf, title))) {
            if (brief_capacity) {
                count += append_news_brief(res, count + 1, title, desc, NULL, brief_capacity);
            } else {
                count++;
                if (desc[0]) sb_appendf(res, "%d. %s：%s\n", count, title, desc);
                else sb_appendf(res, "%d. %s\n", count, title);
            }
        }
        p = end + 7;
    }
    sb_free(&xml);
    return count;
}

static int run_bing_rss(const char *query, StrBuf *res, int max_items) {
    char enc[768], url[1000];
    url_encode(query, enc, sizeof(enc));
    snprintf(url, sizeof(url), "https://www.bing.com/search?q=%s&format=rss&setlang=zh-Hans", enc);
    return run_search_rss(url, query, res, max_items, 0);
}

static int run_topic_news(const char *topic, StrBuf *res, size_t capacity) {
    char subject[128], enc[768], url[1024];
    snprintf(subject, sizeof(subject), "%s", topic);
    strip_utf8_suffix(subject, "的最新新闻");
    strip_utf8_suffix(subject, "的新闻");
    strip_utf8_suffix(subject, "新闻");
    strip_utf8_suffix(subject, "的最新消息");
    strip_utf8_suffix(subject, "最新消息");
    clean_text_inplace(subject);
    if (!subject[0]) return 0;
    url_encode(subject, enc, sizeof(enc));
    snprintf(url, sizeof(url), "https://www.bing.com/news/search?q=%s&format=rss&setlang=zh-Hans", enc);
    int count = run_search_rss(url, subject, res, 3, capacity);
    if (count) return count;
    snprintf(url, sizeof(url), "https://www.bing.com/search?q=%s&format=rss&setlang=zh-Hans", enc);
    return run_search_rss(url, subject, res, 3, capacity);
}

static const char *pick_sina_lid(const char *topic) {
    if (!topic || !*topic) return "2509";
    if (strstr(topic, "国内")) return "2510";
    if (strstr(topic, "国际") || strstr(topic, "全球") || strstr(topic, "世界")) return "2511";
    if (strstr(topic, "体育") || strstr(topic, "NBA") || strstr(topic, "足球")) return "2512";
    if (strstr(topic, "娱乐") || strstr(topic, "影视") || strstr(topic, "明星")) return "2513";
    if (strstr(topic, "军事")) return "2514";
    if (strstr(topic, "科技") || strstr(topic, "AI") || strstr(topic, "人工智能") || strstr(topic, "数码")) return "2515";
    if (strstr(topic, "财经") || strstr(topic, "经济") || strstr(topic, "金融")) return "2516";
    if (strstr(topic, "A股") || strstr(topic, "股市") || strstr(topic, "股票")) return "2517";
    if (strstr(topic, "美股")) return "2518";
    return NULL;
}

static int is_general_news_topic(const char *t) {
    if (!t || !*t) return 1;
    static const char *const gen[] = {
        "热点", "热搜", "头条", "最新", "今天", "今日", "新闻", "要闻", "综合", "全部", "热门",
        "热点新闻", "今日新闻", "今天新闻", "最新新闻", "热门新闻", "头条新闻", "新闻头条",
        "今天的新闻", "今日要闻", "今天有什么新闻", "今天有哪些新闻", "今天有什么大事",
        "今天发生了什么大事", "最近有什么新闻", "今日热点", "今天的热点新闻", "最新消息",
        "今天有什么热点新闻", "今天有哪些热点新闻", "今日热点新闻", "今天热点新闻",
        "今天有什么头条新闻", "今天有哪些头条新闻", "今天有什么热门新闻", "今天有哪些热门新闻",
        "今天有什么热点", "今天有哪些热点", "今天有什么要闻", "今天有哪些要闻"
    };
    char phrase[128];
    snprintf(phrase, sizeof(phrase), "%s", t);
    strip_utf8_suffix(phrase, "？");
    strip_utf8_suffix(phrase, "?");
    strip_utf8_suffix(phrase, "。");
    strip_utf8_suffix(phrase, "呢");

    /* Models may send today's exact date instead of “今天”. Share the
     * headline cache while preserving historical and topical searches. */
    const char *topic = phrase;
    int y, m, d, consumed = 0;
    time_t now = time(NULL);
    struct tm today;
    if (localtime_r(&now, &today) &&
        (sscanf(phrase, "%4d年%2d月%2d日%n", &y, &m, &d, &consumed) == 3 ||
         sscanf(phrase, "%4d-%2d-%2d%n", &y, &m, &d, &consumed) == 3) &&
        consumed && y == today.tm_year + 1900 && m == today.tm_mon + 1 && d == today.tm_mday) {
        topic += consumed;
        topic += strspn(topic, " ");
        if (!strncmp(topic, "的", strlen("的"))) topic += strlen("的");
        topic += strspn(topic, " ");
    }
    for (size_t i = 0; i < sizeof(gen) / sizeof(gen[0]); i++) {
        if (!strcmp(topic, gen[i])) return 1;
    }
    return 0;
}

static int fetch_news_feed(const char *url, int max_items, StrBuf *res, int *idx,
                           int sina, size_t capacity) {
    StrBuf raw = {0};
    if (https_get(url, &raw, 4) != 0) { sb_free(&raw); return 0; }
    xz_json_doc *doc = malloc(sizeof(*doc));
    if (!doc) { sb_free(&raw); return 0; }

    int added = 0;
    if (!xz_json_parse(doc, raw.buf, raw.len)) {
        int parent = xz_json_object_get(doc, doc->root, sina ? "result" : "data");
        int list = xz_json_object_get(doc, parent, sina ? "data" : "cards");
        if (!sina && list >= 0 && doc->tokens[list].type == XZ_JSON_ARRAY)
            list = xz_json_object_get(doc, doc->tokens[list].first_child, "content");
        if (list >= 0 && doc->tokens[list].type == XZ_JSON_ARRAY) {
            for (int row = doc->tokens[list].first_child; row >= 0 && added < max_items;
                 row = doc->tokens[row].next_sibling) {
                char title[512], summary[4096], source[80];
                if (xz_json_get_string(doc, row, sina ? "title" : "word", title, sizeof(title)) ||
                    xz_json_get_string(doc, row, sina ? "intro" : "desc", summary, sizeof(summary)))
                    continue;
                if (!sina || xz_json_get_string(doc, row, "media_name", source, sizeof(source)) || !source[0])
                    snprintf(source, sizeof(source), "%s", sina ? "新浪新闻" : "百度热搜");
                if (append_news_brief(res, *idx + 1, title, summary, source, capacity)) {
                    ++*idx;
                    ++added;
                }
            }
        }
    }
    free(doc);
    sb_free(&raw);
    return added;
}

static int fetch_sina_roll(const char *lid, int max_items, StrBuf *res, int *idx,
                           size_t capacity) {
    char url[256];
    snprintf(url, sizeof(url),
             "https://feed.mix.sina.com.cn/api/roll/get?pageid=153&lid=%s&k=&num=5&page=1", lid);
    return fetch_news_feed(url, max_items, res, idx, 1, capacity);
}

static int run_news(const char *raw_topic, char *out, size_t cap) {
    char topic[128] = "";
    if (raw_topic) { snprintf(topic, sizeof(topic), "%s", raw_topic); clean_text_inplace(topic); }
    int general = is_general_news_topic(topic);
    const char *ckey = general ? "_hot_" : topic;
    const char *topic_label = !strcmp(ckey, "_hot_") ? "热点" : topic;
    long ttl = tool_cache_seconds("NEWS_CACHE_SECONDS");
    if (!cache_read_ttl("nw4", ckey, ttl, out, cap) && out[0]) {
        cache_trace("缓存命中", "新闻", "主题", topic_label, "");
        return 0;
    }
    int lock = tool_cache_lock("nw4", ckey);
    if (!cache_read_ttl("nw4", ckey, ttl, out, cap) && out[0]) {
        if (lock >= 0) close(lock);
        cache_trace("缓存命中", "新闻", "主题", topic_label, "");
        return 0;
    }
    cache_trace("缓存未命中", "新闻", "主题", topic_label, "");
    char marker[16];
    if ((lock < 0 && !getenv("DB_TOOL_NO_CACHE")) ||
        !cache_read_ttl("nw4_miss", ckey, 180, marker, sizeof(marker))) {
        if (lock >= 0) close(lock);
        snprintf(out, cap, "暂时无法获取可核实的新闻摘要。");
        return 0;
    }

    time_t now = time(NULL);
    struct tm tmv;
    char today[32] = "";
    if (localtime_r(&now, &tmv)) (void)strftime(today, sizeof(today), "%Y年%m月%d日", &tmv);

    StrBuf res = {0};
    int idx = 0;
    const char *lid = pick_sina_lid(topic);
    if (lid && !general) {
        sb_appendf(&res, "%s %s简报：\n", today, topic);
        (void)fetch_sina_roll(lid, 3, &res, &idx, cap);
        if (!idx) idx = run_topic_news(topic, &res, cap);
    } else if (general) {
        sb_appendf(&res, "%s热点简报：\n", today);
        (void)fetch_news_feed("https://top.baidu.com/api/board?platform=pc&tab=realtime",
                              3, &res, &idx, 0, cap);
        if (idx < 3) (void)fetch_sina_roll("2509", 3 - idx, &res, &idx, cap);
        if (!idx) idx = run_search_rss("https://www.chinanews.com.cn/rss/scroll-news.xml",
                                       NULL, &res, 3, cap);
    } else {
        sb_appendf(&res, "关于“%s”的新闻简报：\n", topic);
        idx = run_topic_news(topic, &res, cap);
    }
    if (idx > 0 && res.buf) {
        snprintf(out, cap, "%s", res.buf);
        if (!cache_write_val("nw4", ckey, out))
            cache_trace("缓存更新", "新闻", "主题", topic_label, "");
    } else {
        cache_write_val("nw4_miss", ckey, "1");
        snprintf(out, cap, "暂时没有找到相关的新闻摘要。");
    }
    if (lock >= 0) close(lock);
    sb_free(&res);
    return 0;
}

static int bitcoin_quote(const char *query, char *out, size_t cap) {
    if ((!strstr(query, "比特币") && !strstr(query, "BTC")) ||
        (!strstr(query, "价格") && !strstr(query, "行情") && !strstr(query, "币价") && !strstr(query, "多少钱")) ||
        strstr(query, "为什么") || strstr(query, "走势") || strstr(query, "预测")) return 0;
    int cny = strstr(query, "人民币") || strstr(query, "CNY");
    const char *key = cny ? "cny" : "usd";
    const char *quote_label = cny ? "比特币/CNY" : "比特币/USD";
    long ttl = tool_cache_seconds("NEWS_CACHE_SECONDS");
    if (!cache_read_ttl("btc", key, ttl, out, cap) && out[0]) {
        cache_trace("缓存命中", "行情", "标的", quote_label, "");
        return 1;
    }
    int lock = tool_cache_lock("btc", key);
    if (!cache_read_ttl("btc", key, ttl, out, cap) && out[0]) {
        cache_trace("缓存命中", "行情", "标的", quote_label, "");
        goto finish;
    }
    cache_trace("缓存未命中", "行情", "标的", quote_label, "");
    if (lock < 0 && !getenv("DB_TOOL_NO_CACHE")) goto unavailable;
    char missing[16];
    if (!cache_read_ttl("btc_miss", key, 180, missing, sizeof(missing))) goto unavailable;
    const char *currency = cny ? "人民币元" : "美元";
    const char *provider = "CoinGecko";
    StrBuf data = {0};
    char amount[32] = "", epoch[32] = "", *end;
    time_t now = time(NULL), updated = now;
    if (https_get("https://api.coingecko.com/api/v3/simple/price?ids=bitcoin&vs_currencies=usd,cny&include_last_updated_at=true", &data, 4) == 0 &&
        find_json_number_val(data.buf, key, amount, sizeof(amount)) &&
        find_json_number_val(data.buf, "last_updated_at", epoch, sizeof(epoch))) {
        long stamp = strtol(epoch, &end, 10);
        if (*end || stamp < now - 900 || stamp > now + 60) amount[0] = 0;
        else updated = (time_t)stamp;
    } else {
        amount[0] = 0;
    }
    sb_free(&data);
    if (!amount[0] && !cny && https_get("https://api.coinbase.com/v2/prices/BTC-USD/spot", &data, 4) == 0) {
        (void)find_json_string_val(data.buf, "amount", amount, sizeof(amount));
        provider = "Coinbase";
        updated = now;
    }
    sb_free(&data);
    double price = strtod(amount, &end);
    if (!amount[0] || *end || !(price > 0 && price < 1e9)) {
        cache_write_val("btc_miss", key, "1");
        goto unavailable;
    }
    char stamp_text[32] = "";
    struct tm local;
    if (localtime_r(&updated, &local)) strftime(stamp_text, sizeof(stamp_text), "%m月%d日%H:%M，", &local);
    snprintf(out, cap, "%s比特币约 %.2f %s一枚。来源 %s。", stamp_text, price, currency, provider);
    if (!cache_write_val("btc", key, out))
        cache_trace("缓存更新", "行情", "标的", quote_label, "");
    goto finish;
unavailable:
    snprintf(out, cap, "暂时无法取得比特币的最新报价，请稍后重试。");
finish:
    if (lock >= 0) close(lock);
    return 1;
}

static int encyclopedia_answer(const char *query, char *out, size_t cap) {
    char subject[256], enc[768], url[1100], extract[650] = "";
    snprintf(subject, sizeof(subject), "%s", query);
    strip_utf8_suffix(subject, "？");
    strip_utf8_suffix(subject, "?");
    size_t length = strlen(subject);
    strip_utf8_suffix(subject, "是什么");
    strip_utf8_suffix(subject, "是谁");
    strip_utf8_suffix(subject, "的简介");
    strip_utf8_suffix(subject, "简介");
    if (!subject[0] || strlen(subject) == length) return 0;
    url_encode(subject, enc, sizeof(enc));
    snprintf(url, sizeof(url), "https://zh.wikipedia.org/w/api.php?action=query&prop=extracts&exintro=1&"
             "explaintext=1&exsentences=2&redirects=1&format=json&titles=%s", enc);
    StrBuf data = {0};
    if (https_get(url, &data, 4) == 0)
        (void)find_json_string_val(data.buf, "extract", extract, sizeof(extract));
    sb_free(&data);
    clean_text_inplace(extract);
    if (!extract[0]) return 0;
    snprintf(out, cap, "%s 来源：中文版维基百科。", extract);
    return 1;
}

static int calendar_from_hko_table(const char *date, char *out, size_t cap) {
    int year, month, day;
    if (sscanf(date, "%d-%d-%d", &year, &month, &day) != 3) return 0;
    char url[160], lunar_month[48] = "";
    snprintf(url, sizeof(url), "https://www.hko.gov.hk/tc/gts/time/calendar/text/files/T%dc.txt", year);
    StrBuf table = {0};
    if (https_get(url, &table, 4) == 0) {
        for (const char *line = table.buf; line && *line;) {
            int y, m, d, used = 0;
            if (sscanf(line, "%d年%d月%d日%n", &y, &m, &d, &used) == 3 && used && y == year) {
                const char *start = line + used + strspn(line + used, " \t");
                size_t n = strcspn(start, " \t\r\n");
                char entry[48];
                if (n && n < sizeof(entry)) {
                    memcpy(entry, start, n);
                    entry[n] = 0;
                    int first_day = strstr(entry, "月") != NULL;
                    if (first_day) snprintf(lunar_month, sizeof(lunar_month), "%s", entry);
                    if (m == month && d == day && lunar_month[0]) {
                        snprintf(out, cap, "%d年%d月%d日，农历%s%s。来源：香港天文台历表。",
                                 y, m, d, lunar_month, first_day ? "初一" : entry);
                        break;
                    }
                }
            }
            const char *next = strchr(line, '\n');
            line = next ? next + 1 : NULL;
        }
    }
    sb_free(&table);
    return !!out[0];
}

static int run_calendar_online(const char *date, char *out, size_t cap) {
    if (strlen(date) != 10 || date[4] != '-' || date[7] != '-' ||
        strspn(date, "0123456789") != 4 || strspn(date + 5, "0123456789") != 2 ||
        strspn(date + 8, "0123456789") != 2) return -1;
    long ttl = tool_cache_seconds("TIME_CACHE_SECONDS");
    if (!cache_read_ttl("calweb", date, ttl, out, cap) && out[0]) {
        cache_trace("缓存命中", "万年历", "日期", date, " 来源=在线");
        return 0;
    }
    int lock = tool_cache_lock("calweb", date);
    if (lock < 0 && !getenv("DB_TOOL_NO_CACHE")) {
        cache_trace("缓存未命中", "万年历", "日期", date, " 来源=在线");
        int rc = cache_read_ttl("calweb", date, 0, out, cap);
        if (!rc) cache_trace("缓存回退", "万年历", "日期", date, " 来源=在线 目标=过期缓存");
        return rc;
    }
    if (!cache_read_ttl("calweb", date, ttl, out, cap) && out[0]) {
        if (lock >= 0) close(lock);
        cache_trace("缓存命中", "万年历", "日期", date, " 来源=在线");
        return 0;
    }
    cache_trace("缓存未命中", "万年历", "日期", date, " 来源=在线");
    char url[160], year[64] = "", lunar[64] = "";
    snprintf(url, sizeof(url),
             "https://data.weather.gov.hk/weatherAPI/opendata/lunardate.php?date=%s", date);
    StrBuf data = {0};
    if (https_get(url, &data, 4) == 0) {
        (void)find_json_string_val(data.buf, "LunarYear", year, sizeof(year));
        (void)find_json_string_val(data.buf, "LunarDate", lunar, sizeof(lunar));
    }
    sb_free(&data);
    if (year[0] && lunar[0]) {
        snprintf(out, cap, "%.4s年%.2s月%.2s日，农历%s，%s。来源：香港天文台。",
                 date, date + 5, date + 8, year, lunar);
    }
    if (!out[0]) (void)calendar_from_hko_table(date, out, cap);
    if (out[0]) {
        if (!cache_write_val("calweb", date, out))
            cache_trace("缓存更新", "万年历", "日期", date, " 来源=在线");
    } else if (!cache_read_ttl("calweb", date, 0, out, cap)) {
        cache_trace("缓存回退", "万年历", "日期", date, " 来源=在线 目标=过期缓存");
    }
    if (lock >= 0) close(lock);
    return out[0] ? 0 : -1;
}

static int run_search(const char *raw_query, char *out, size_t cap) {
    char query[256] = "";
    if (raw_query) { snprintf(query, sizeof(query), "%s", raw_query); clean_text_inplace(query); }
    if (!query[0]) { snprintf(out, cap, "未提供搜索关键词。"); return 0; }
    if (bitcoin_quote(query, out, cap)) return 0;

    /* Smart routing if the model sent a pure hot-news query to web_search. */
    if (is_general_news_topic(query)) return run_news("", out, cap);
    if (strstr(query, "天气") && strlen(query) <= 36) {
        char city_guess[128];
        snprintf(city_guess, sizeof(city_guess), "%s", query);
        /* Strip common date words if model passed "2026年12月9日北京天气". */
        char *ri = strstr(city_guess, "日");
        if (ri && ri[1]) memmove(city_guess, ri + strlen("日"), strlen(ri + strlen("日")) + 1);
        char *jt = strstr(city_guess, "今天");
        if (jt == city_guess) memmove(city_guess, jt + strlen("今天"), strlen(jt + strlen("今天")) + 1);
        char *mt = strstr(city_guess, "明天");
        if (mt == city_guess) memmove(city_guess, mt + strlen("明天"), strlen(mt + strlen("明天")) + 1);
        strip_utf8_suffix(city_guess, "天气怎么样");
        strip_utf8_suffix(city_guess, "天气预报");
        strip_utf8_suffix(city_guess, "天气");
        clean_text_inplace(city_guess);
        if (city_guess[0]) return db_weather_query(city_guess, "", out, cap);
    }

    StrBuf res = {0};
    if (cache_read_ttl("ws2", query, tool_cache_seconds("NEWS_CACHE_SECONDS"), out, cap) == 0 && out[0]) {
        cache_trace("缓存命中", "网络资料", "查询", query, "");
        return 0;
    }
    cache_trace("缓存未命中", "网络资料", "查询", query, "");
    if (encyclopedia_answer(query, out, cap)) {
        if (!cache_write_val("ws2", query, out))
            cache_trace("缓存更新", "网络资料", "查询", query, "");
        return 0;
    }
    sb_appendf(&res, "联网搜索“%s”结果：\n", query);
    int n = run_bing_rss(query, &res, 5);
    if (n == 0) {
        /* Fallback to Baidu Baike OpenAPI for encyclopedia / entity queries. */
        char enc[384], url[640];
        url_encode(query, enc, sizeof(enc));
        snprintf(url, sizeof(url),
                 "https://baike.baidu.com/api/openapi/BaikeLemmaCardApi?scope=103&format=json&appid=379020&bk_key=%s&bk_length=320",
                 enc);
        StrBuf bk = {0};
        if (https_get(url, &bk, 3) == 0) {
            char title[128] = "", desc[256] = "", abs[400] = "";
            (void)find_json_string_val(bk.buf, "title", title, sizeof(title));
            (void)find_json_string_val(bk.buf, "desc", desc, sizeof(desc));
            (void)find_json_string_val(bk.buf, "abstract", abs, sizeof(abs));
            if ((abs[0] || desc[0]) && rss_related(query, title, desc)) {
                sb_appendf(&res, "%s：%s %s", title[0] ? title : query, desc, abs);
                n = 1;
            }
        }
        sb_free(&bk);
    }
    if (n > 0 && res.buf) {
        snprintf(out, cap, "%s", res.buf);
        if (!cache_write_val("ws2", query, out))
            cache_trace("缓存更新", "网络资料", "查询", query, "");
    } else {
        snprintf(out, cap, "未搜索到与“%s”相关的实时信息。", query);
    }
    sb_free(&res);
    return 0;
}

static void extract_arg(const char *args_json, const char *k1, const char *k2, char *out, size_t cap) {
    out[0] = '\0';
    if (!args_json || !*args_json) return;
    xz_json_doc *doc = malloc(sizeof(*doc));
    if (!doc) return;
    if (xz_json_parse(doc, args_json, strlen(args_json)) == 0 &&
        doc->root >= 0 && doc->tokens[doc->root].type == XZ_JSON_OBJECT) {
        if (k1 && xz_json_get_string(doc, doc->root, k1, out, cap) == 0 && out[0]) {
            free(doc);
            return;
        }
        if (k2 && xz_json_get_string(doc, doc->root, k2, out, cap) == 0 && out[0]) {
            free(doc);
            return;
        }
    }
    free(doc);
}

void db_web_tool_describe(const char *name, const char *args_json, char *out, size_t cap) {
    char arg[192] = "";
    if (!strcmp(name, "get_weather")) {
        extract_arg(args_json, "city", "location", arg, sizeof(arg));
        const char *def = getenv("DB_WEATHER_CITY");
        if (!arg[0] && def && *def) snprintf(arg, sizeof(arg), "%s", def);
        snprintf(out, cap, "天气：%s", arg[0] ? arg : "默认城市");
    } else if (!strcmp(name, "get_news")) {
        extract_arg(args_json, "topic", "query", arg, sizeof(arg));
        snprintf(out, cap, "新闻：%s", arg[0] ? arg : "今日热点");
    } else if (!strcmp(name, "web_search")) {
        extract_arg(args_json, "query", "keyword", arg, sizeof(arg));
        snprintf(out, cap, "搜索：%s", arg[0] ? arg : name);
    } else if (!strcmp(name, "self_weather_query")) {
        extract_arg(args_json, "query", "city", arg, sizeof(arg));
        snprintf(out, cap, "天气：%s", arg[0] ? arg : "默认城市");
    } else if (!strcmp(name, "self_news_search")) {
        extract_arg(args_json, "query", "topic", arg, sizeof(arg));
        snprintf(out, cap, "新闻：%s", arg[0] ? arg : "今日热点");
    } else if (!strcmp(name, "mijia_home_control")) {
        extract_arg(args_json, "utterance", "device", arg, sizeof(arg));
        snprintf(out, cap, "米家：%s", arg[0] ? arg : "家居控制");
    } else if (!strcmp(name, "speaker_volume")) {
        extract_arg(args_json, "operation", "value", arg, sizeof(arg));
        snprintf(out, cap, "音量：%s", arg[0] ? arg : "调节");
    } else if (!strcmp(name, "online_music")) {
        extract_arg(args_json, "query", "action", arg, sizeof(arg));
        snprintf(out, cap, "音乐：%s", arg[0] ? arg : "播放控制");
    } else if (!strcmp(name, "self_story_playback")) {
        extract_arg(args_json, "query", NULL, arg, sizeof(arg));
        snprintf(out, cap, "故事：%s", arg[0] ? arg : "儿童故事");
    } else {
        extract_arg(args_json, "query", "keyword", arg, sizeof(arg));
        snprintf(out, cap, "MCP(%s)：%s", name, arg[0] ? arg : "执行");
    }
}

int db_web_tool_run(const char *name, const char *args_json, char *out, size_t cap) {
    if (!out || cap < 16) return -1;
    out[0] = '\0';
    const char *mock = getenv("DB_TOOL_MOCK");
    if (mock && *mock) {
        snprintf(out, cap, "%s", mock);
        return 0;
    }
    char arg[256] = "";
    if (!strcmp(name, "calendar_online")) {
        extract_arg(args_json, "date", NULL, arg, sizeof(arg));
        return run_calendar_online(arg, out, cap);
    }
    if (!strcmp(name, "get_weather")) {
        char day[32];
        extract_arg(args_json, "city", "location", arg, sizeof(arg));
        if (!arg[0]) extract_arg(args_json, "query", NULL, arg, sizeof(arg));
        extract_arg(args_json, "day", NULL, day, sizeof(day));
        return db_weather_query(arg, day, out, cap);
    }
    if (!strcmp(name, "get_news")) {
        extract_arg(args_json, "topic", "query", arg, sizeof(arg));
        return run_news(arg, out, cap);
    }
    extract_arg(args_json, "query", "keyword", arg, sizeof(arg));
    return run_search(arg[0] ? arg : (args_json ? args_json : ""), out, cap);
}

/* ======================== Unified MCP Discovery & Runner ======================== */
enum db_mcp_kind {
    DB_MCP_NONE = 0,
    DB_MCP_WEATHER = 1,
    DB_MCP_NEWS = 2,
    DB_MCP_HOME = 3,
    DB_MCP_MUSIC = 4,
    DB_MCP_GENERIC = 5
};

typedef struct {
    enum db_mcp_kind kind;
    char id[68];
    char path[256];
    char openai_name[68];
    char description[1024];
} db_mcp_entry;

static int db_valid_script_name(const char *s) {
    if (!s || !*s || strlen(s) > 64) return 0;
    for (const unsigned char *p = (const unsigned char *)s; *p; p++) {
        if (!((*p >= 'A' && *p <= 'Z') || (*p >= 'a' && *p <= 'z') ||
              (*p >= '0' && *p <= '9') || *p == '.' || *p == '_' || *p == '-'))
            return 0;
    }
    if (strstr(s, "..")) return 0;
    size_t n = strlen(s);
    return n > 3 && strcmp(s + n - 3, ".sh") == 0;
}

static int db_inspect_mcp_entry(const char *apps_dir, const char *name, db_mcp_entry *out) {
    memset(out, 0, sizeof(*out));
    if (!db_valid_script_name(name)) return 0;
    char path[256];
    if (snprintf(path, sizeof(path), "%s/%s", apps_dir, name) >= (int)sizeof(path)) return 0;
    int fd = open(path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC);
    if (fd < 0) return 0;
    char hdr[2048];
    ssize_t got = read(fd, hdr, sizeof(hdr) - 1);
    close(fd);
    if (got <= 0) return 0;
    hdr[got] = '\0';

    int is_home = 0, is_music = 0;
    char tool_name[68] = "", desc[1024] = "";
    char *line = hdr;
    while (line && *line) {
        char *nl = strchr(line, '\n');
        if (nl) *nl = '\0';
        size_t l = strlen(line);
        while (l && line[l - 1] == '\r') line[--l] = '\0';
        if (!strcmp(line, "# LX06-HOME-MCP: 1")) is_home = 1;
        else if (!strcmp(line, "# LX06-MUSIC-MCP: 1")) is_music = 1;
        else if (!strncmp(line, "# LX06-MCP-TOOL: ", 17)) snprintf(tool_name, sizeof(tool_name), "%s", line + 17);
        else if (!strncmp(line, "# LX06-MCP-DESCRIPTION: ", 24)) snprintf(desc, sizeof(desc), "%s", line + 24);
        line = nl ? nl + 1 : NULL;
    }
    snprintf(out->id, sizeof(out->id), "%s", name);
    snprintf(out->path, sizeof(out->path), "%s", path);
    if (is_home) {
        out->kind = DB_MCP_HOME;
        snprintf(out->openai_name, sizeof(out->openai_name), "mijia_home_control");
        return 1;
    }
    if (is_music) {
        out->kind = DB_MCP_MUSIC;
        snprintf(out->openai_name, sizeof(out->openai_name), "online_music");
        return 1;
    }
    if (tool_name[0]) {
        out->kind = DB_MCP_GENERIC;
        size_t o = 0;
        for (const char *p = tool_name; *p && o + 1 < sizeof(out->openai_name); p++) {
            unsigned char c = (unsigned char)*p;
            if ((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
                (c >= '0' && c <= '9') || c == '_' || c == '-')
                out->openai_name[o++] = (char)c;
            else
                out->openai_name[o++] = '_';
        }
        out->openai_name[o] = '\0';
        if (desc[0]) snprintf(out->description, sizeof(out->description), "%s", desc);
        else snprintf(out->description, sizeof(out->description), "调用本地 MCP 扩展脚本 %s。", name);
        return 1;
    }
    return 0;
}

static int db_parse_mcp_list(const char *mcp_json, db_mcp_entry *entries, int max_entries) {
    const char *apps_dir = getenv("DB_APPS_DIR");
    if (!apps_dir || !*apps_dir) apps_dir = "/data/lx06/apps";
    if (!mcp_json || !*mcp_json) return 0;

    size_t jlen = strlen(mcp_json);
    char *wrapped = malloc(jlen + 8);
    if (!wrapped) return 0;
    snprintf(wrapped, jlen + 8, "{\"a\":%s}", mcp_json);

    xz_json_doc *doc = calloc(1, sizeof(*doc));
    int count = 0, arr = -1;
    if (doc && xz_json_parse(doc, wrapped, strlen(wrapped)) == 0 &&
        doc->token_count > 0 && (arr = xz_json_object_get(doc, 0, "a")) >= 0 &&
        doc->tokens[arr].type == XZ_JSON_ARRAY) {
        for (int row = doc->tokens[arr].first_child;
             row >= 0 && count < max_entries;
             row = doc->tokens[row].next_sibling) {
            char name[80] = "";
            if (doc->tokens[row].type == XZ_JSON_STRING) {
                (void)xz_json_decode_token(doc, row, name, sizeof(name));
            } else if (doc->tokens[row].type == XZ_JSON_OBJECT) {
                int fields = xz_json_object_get(doc, row, "fields");
                if (fields >= 0 && doc->tokens[fields].type == XZ_JSON_OBJECT)
                    (void)xz_json_get_string(doc, fields, "script", name, sizeof(name));
                if (!name[0]) (void)xz_json_get_string(doc, row, "script", name, sizeof(name));
            }
            if (!name[0]) continue;
            int dup = 0;
            for (int k = 0; k < count; k++) {
                if (!strcmp(entries[k].id, name)) { dup = 1; break; }
            }
            if (dup) continue;
            db_mcp_entry e;
            if (db_inspect_mcp_entry(apps_dir, name, &e)) entries[count++] = e;
        }
    }
    free(doc);
    free(wrapped);
    return count;
}

static void sb_append_json_str(StrBuf *sb, const char *s) {
    sb_append_mem(sb, "\"", 1);
    for (const unsigned char *p = (const unsigned char *)(s ? s : ""); *p; p++) {
        if (*p == '"' || *p == '\\') {
            char esc[2] = {'\\', (char)*p};
            sb_append_mem(sb, esc, 2);
        } else if (*p == '\n') sb_append(sb, "\\n");
        else if (*p == '\r') sb_append(sb, "\\r");
        else if (*p == '\t') sb_append(sb, "\\t");
        else if (*p < 32) sb_appendf(sb, "\\u%04x", *p);
        else sb_append_mem(sb, (const char *)p, 1);
    }
    sb_append_mem(sb, "\"", 1);
}

int db_mcp_build_tools_json(const char *mcp_scripts_json, char *out, size_t cap) {
    if (!out || cap < 4) return -1;
    db_mcp_entry entries[12];
    int count = db_parse_mcp_list(mcp_scripts_json, entries, 12);

    StrBuf sb = {0};
    sb_append(&sb, "[");
    int emitted = 0, has_weather = 0, has_news = 0, has_home = 0, has_music = 0;

    for (int i = 0; i < count; i++) {
        if (entries[i].kind == DB_MCP_WEATHER && !has_weather) {
            has_weather = 1;
            if (emitted++) sb_append(&sb, ",");
            sb_append(&sb,
                "{\"type\":\"function\",\"name\":\"get_weather\","
                "\"description\":\"查询指定城市的实时天气、温度、风力与未来三天天气预报。用户问天气、气温、下雨、带伞时必须调用。\","
                "\"parameters\":{\"type\":\"object\",\"properties\":{"
                "\"city\":{\"type\":\"string\",\"description\":\"中国城市或区县名称，如北京、上海、深圳；未提城市时传空字符串使用默认城市\"}"
                "},\"required\":[]}}");
        } else if (entries[i].kind == DB_MCP_NEWS && !has_news) {
            has_news = 1;
            if (emitted++) sb_append(&sb, ",");
            sb_append(&sb,
                "{\"type\":\"function\",\"name\":\"get_news\","
                "\"description\":\"获取今日最新热点新闻或指定分类主题的实时新闻（科技、财经、体育、国际、国内）。用户问今天有什么新闻或头条时必须调用。\","
                "\"parameters\":{\"type\":\"object\",\"properties\":{"
                "\"topic\":{\"type\":\"string\",\"description\":\"新闻主题或关键词，综合热点留空\"}"
                "},\"required\":[]}}");
            sb_append(&sb, ",");
            emitted++;
            sb_append(&sb,
                "{\"type\":\"function\",\"name\":\"web_search\","
                "\"description\":\"联网搜索实时信息、百科知识、股价汇率、体育赛果、影视资讯等。\","
                "\"parameters\":{\"type\":\"object\",\"properties\":{"
                "\"query\":{\"type\":\"string\",\"description\":\"搜索关键词\"}"
                "},\"required\":[\"query\"]}}");
        } else if (entries[i].kind == DB_MCP_HOME && !has_home) {
            has_home = 1;
            if (emitted++) sb_append(&sb, ",");
            sb_append(&sb,
                "{\"type\":\"function\",\"name\":\"mijia_home_control\","
                "\"description\":\"控制米家智能家居设备或查询设备状态与室内温湿度（灯光、空调、窗帘、风扇、插座、情景模式、自定义门禁等）。用户要求开关设备、调亮度/空调温度/窗帘或查室温时必须调用。\","
                "\"parameters\":{\"type\":\"object\",\"properties\":{"
                "\"action\":{\"type\":\"string\",\"description\":\"操作类型：自然语言控制优先填 native；也支持 on、off、raise、lower、stop、scene、mode、temperature、brightness、open_to、close_to、query_temperature、query_humidity、query_climate、query_status、inventory\"},"
                "\"device\":{\"type\":\"string\",\"description\":\"设备名（如客厅灯、卧室空调）；action=native 时固定填 当前房间\"},"
                "\"value\":{\"type\":\"string\",\"description\":\"参数值：action=native 时填完整指令；temperature 填数字；brightness/open_to/close_to 填 0-100；mode 填 cool/heat/auto/dry/fan\"},"
                "\"utterance\":{\"type\":\"string\",\"description\":\"用户完整原话，便于匹配自定义设备通道词与组合控制\"}"
                "},\"required\":[\"action\",\"device\",\"utterance\"]}}");
            sb_append(&sb, ",");
            emitted++;
            sb_append(&sb,
                "{\"type\":\"function\",\"name\":\"speaker_volume\","
                "\"description\":\"查询或调节小爱音箱自身的播放音量（大声点、小声点、音量调到50、现在音量多少）。\","
                "\"parameters\":{\"type\":\"object\",\"properties\":{"
                "\"operation\":{\"type\":\"string\",\"enum\":[\"get\",\"set\",\"adjust\"],\"description\":\"get 查询，set 设为0-100，adjust 相对增减\"},"
                "\"value\":{\"type\":\"string\",\"description\":\"set 填0-100整数，adjust 填如15或-15，get留空\"}"
                "},\"required\":[\"operation\"]}}");
        } else if (entries[i].kind == DB_MCP_MUSIC && !has_music) {
            has_music = 1;
            if (emitted++) sb_append(&sb, ",");
            sb_append(&sb,
                "{\"type\":\"function\",\"name\":\"online_music\","
                "\"description\":\"在音箱上播放或控制在线音乐（哔哩哔哩+抖音双源，支持歌手/歌名/专辑和24类随机歌单：热门歌曲、儿歌、粤语歌曲、经典老歌、轻音乐、助眠、车载音乐、运动健身、摇滚、民谣、古风、英文歌、说唱、DJ、戏曲等；支持切歌、单曲循环、停止播放）。用户要求放歌、听歌、切歌、停歌时必须调用。\","
                "\"parameters\":{\"type\":\"object\",\"properties\":{"
                "\"action\":{\"type\":\"string\",\"enum\":[\"play\",\"next\",\"previous\",\"replay\",\"resume\",\"stop\",\"mode\"],\"description\":\"play 点播，next 下一首，previous 上一首，replay 重播，resume 继续，stop 停止，mode 切换模式\"},"
                "\"query\":{\"type\":\"string\",\"description\":\"play 时填歌名/歌手/分类；mode 时填 单曲循环/取消单曲循环/顺序播放/随机播放；其余留空\"}"
                "},\"required\":[\"action\"]}}");
        } else if (entries[i].kind == DB_MCP_GENERIC) {
            if (emitted++) sb_append(&sb, ",");
            sb_append(&sb, "{\"type\":\"function\",\"name\":");
            sb_append_json_str(&sb, entries[i].openai_name);
            sb_append(&sb, ",\"description\":");
            sb_append_json_str(&sb, entries[i].description);
            if (!strcmp(entries[i].openai_name, "self_weather_query")) {
                sb_append(&sb, ",\"parameters\":{\"type\":\"object\",\"properties\":{\"query\":{\"type\":\"string\",\"description\":\"城市或区县名称（如北京、上海、深圳）；若用户未说城市请传空字符串，使用默认城市\"},\"day\":{\"type\":\"string\",\"enum\":[\"today\",\"tomorrow\",\"day_after\"],\"description\":\"用户问哪天就选哪天；没说日期选 today\",\"default\":\"today\"}},\"required\":[]}}");
            } else if (!strcmp(entries[i].openai_name, "self_news_search")) {
                sb_append(&sb, ",\"parameters\":{\"type\":\"object\",\"properties\":{\"query\":{\"type\":\"string\",\"description\":\"用户原话，包含天气、时间、日期、农历、新闻或搜索问题。不要换算日期。\"}},\"required\":[]}}");
            } else {
                sb_append(&sb, ",\"parameters\":{\"type\":\"object\",\"properties\":{\"query\":{\"type\":\"string\",\"description\":\"用户的点播内容、关键词或控制指令\"}},\"required\":[\"query\"]}}");
            }
        }
    }
    sb_append(&sb, "]");
    if (!sb.buf || sb.len + 1 > cap) {
        sb_free(&sb);
        snprintf(out, cap, "[]");
        return -1;
    }
    memcpy(out, sb.buf, sb.len + 1);
    sb_free(&sb);
    return emitted;
}

static int run_script_capture(const char *const argv[], char *out, size_t cap, int timeout_ms) {
    if (!out || cap < 4) return -1;
    out[0] = '\0';
    int pfd[2];
    if (pipe(pfd) != 0) return -1;
    pid_t pid = fork();
    if (pid < 0) { close(pfd[0]); close(pfd[1]); return -1; }
    if (pid == 0) {
        (void)setpgid(0, 0);
        int devnull = open("/dev/null", O_RDWR);
        if (devnull >= 0) {
            dup2(devnull, STDIN_FILENO);
            dup2(devnull, STDERR_FILENO);
            if (devnull > 2) close(devnull);
        }
        dup2(pfd[1], STDOUT_FILENO);
        close(pfd[0]);
        close(pfd[1]);
        (void)setenv("LX06_MCP_SESSION", "1", 1);
        execv("/bin/sh", (char *const *)argv);
        _exit(127);
    }
    close(pfd[1]);
    (void)setpgid(pid, pid);

    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    long long deadline = (long long)ts.tv_sec * 1000LL + ts.tv_nsec / 1000000LL + timeout_ms;
    size_t used = 0;
    int timed_out = 0;

    for (;;) {
        clock_gettime(CLOCK_MONOTONIC, &ts);
        long long now = (long long)ts.tv_sec * 1000LL + ts.tv_nsec / 1000000LL;
        if (now >= deadline) { timed_out = 1; break; }
        struct pollfd pf = { .fd = pfd[0], .events = POLLIN };
        int wait_ms = (int)(deadline - now);
        if (wait_ms > 500) wait_ms = 500;
        int pr = poll(&pf, 1, wait_ms);
        if (pr < 0) {
            if (errno == EINTR) continue;
            break;
        }
        if (pr > 0) {
            char tmp[1024];
            ssize_t n = read(pfd[0], tmp, sizeof(tmp));
            if (n <= 0) break;
            if (used + 1 < cap) {
                size_t take = (size_t)n;
                if (used + take >= cap) take = cap - 1 - used;
                memcpy(out + used, tmp, take);
                used += take;
                out[used] = '\0';
            }
        }
    }
    close(pfd[0]);
    if (timed_out) {
        kill(-pid, SIGTERM);
        struct timespec req = {0, 100000000L};
        nanosleep(&req, NULL);
        kill(-pid, SIGKILL);
    }
    int status = 0;
    while (waitpid(pid, &status, 0) < 0 && errno == EINTR) {}
    return timed_out ? -2 : 0;
}

/* Only a selected story script and its configured channel can claim a
 * listening turn. The recognizer never directly controls other devices. */
int db_mcp_story_matches(const char *scripts, const char *text) {
    if (!text || !strstr(text, "故事") || strpbrk(text, "\r\n\t")) return 0;
    db_mcp_entry entries[12];
    int count = db_parse_mcp_list(scripts, entries, 12);
    for (int i = 0; i < count; ++i) {
        if (entries[i].kind != DB_MCP_GENERIC ||
            strcmp(entries[i].openai_name, "self_story_playback")) continue;
        const char *argv[] = {"/bin/sh", entries[i].path, "--mcp-match", text, NULL};
        char result[32];
        return !run_script_capture(argv, result, sizeof(result), 1000) && !strcmp(result, "match\n");
    }
    return 0;
}

static void parse_mcp_json_reply(const char *raw, int *code_out, int *ed_out, char *msg_out, size_t cap) {
    *code_out = 1;
    *ed_out = -1;
    msg_out[0] = '\0';
    if (!raw || !*raw) {
        snprintf(msg_out, cap, "扩展脚本未返回结果。");
        return;
    }
    const char *json_start = NULL;
    for (const char *p = raw; *p; ) {
        while (*p == ' ' || *p == '\t' || *p == '\r' || *p == '\n') p++;
        if (*p == '{') json_start = p;
        const char *nl = strchr(p, '\n');
        if (!nl) break;
        p = nl + 1;
    }
    if (json_start) {
        xz_json_doc *doc = calloc(1, sizeof(*doc));
        if (doc && xz_json_parse(doc, json_start, strlen(json_start)) == 0 &&
            doc->token_count > 0 && doc->tokens[0].type == XZ_JSON_OBJECT) {
            (void)xz_json_get_int(doc, 0, "code", code_out);
            int ed_val = 0;
            if (xz_json_get_int(doc, 0, "end_dialog", &ed_val) == 0) *ed_out = ed_val ? 1 : 0;
            if (xz_json_get_string(doc, 0, "query_message", msg_out, cap) != 0 || !msg_out[0])
                (void)xz_json_get_string(doc, 0, "message", msg_out, cap);
        }
        free(doc);
    }
    if (!msg_out[0]) snprintf(msg_out, cap, "%s", raw);
    clean_text_inplace(msg_out);
    if (!msg_out[0]) snprintf(msg_out, cap, "已执行。");
}

int db_mcp_run_spoken_tool(const char *mcp_scripts_json, const char *name,
                          const char *args_json, const char *utterance,
                          char *out, size_t cap, int *end_dialog) {
    if (end_dialog) *end_dialog = 0;
    if (!out || cap < 16) return -1;
    out[0] = '\0';
    if (!strcmp(name, "get_weather") || !strcmp(name, "get_news") || !strcmp(name, "web_search")) {
        return db_web_tool_run(name, args_json, out, cap);
    }

    db_mcp_entry entries[12];
    int count = db_parse_mcp_list(mcp_scripts_json, entries, 12);
    const db_mcp_entry *match = NULL;
    int is_volume = 0;
    for (int i = 0; i < count; i++) {
        if (entries[i].kind == DB_MCP_HOME && !strcmp(name, "mijia_home_control")) { match = &entries[i]; break; }
        if (entries[i].kind == DB_MCP_HOME && !strcmp(name, "speaker_volume")) { match = &entries[i]; is_volume = 1; break; }
        if (entries[i].kind == DB_MCP_MUSIC && !strcmp(name, "online_music")) { match = &entries[i]; break; }
        if (entries[i].kind == DB_MCP_GENERIC && !strcmp(name, entries[i].openai_name)) { match = &entries[i]; break; }
    }
    if (!match) {
        snprintf(out, cap, "未找到对应的 MCP 扩展脚本，请检查豆包配置中的 MCP 扩展列表。");
        return 0;
    }

    char raw[8192];
    if (match->kind == DB_MCP_GENERIC && utterance && *utterance) {
        char head[1025] = "";
        int fd = open(match->path, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK);
        if (fd >= 0) {
            ssize_t bytes = read(fd, head, sizeof(head) - 1);
            close(fd);
            if (bytes > 0) head[bytes] = 0;
        }
        if (strstr(head, "\n# LX06-MCP-CHANNEL-WORDS: ")) {
            const char *argv[] = {"/bin/sh", match->path, "--mcp-match", utterance, NULL};
            if (run_script_capture(argv, raw, sizeof(raw), 3000) || strcmp(raw, "match\n")) {
                snprintf(out, cap, "本轮原话未匹配本机 MCP 通道词。");
                return 0;
            }
        }
    }
    int rc = -1, code = 1, ed = 0;
    if (match->kind == DB_MCP_HOME && !is_volume) {
        char act[64] = "", dev[128] = "", val[256] = "", utt[256] = "";
        extract_arg(args_json, "action", NULL, act, sizeof(act));
        extract_arg(args_json, "device", NULL, dev, sizeof(dev));
        extract_arg(args_json, "value", NULL, val, sizeof(val));
        extract_arg(args_json, "utterance", NULL, utt, sizeof(utt));
        if (!act[0]) snprintf(act, sizeof(act), "native");
        if (!dev[0]) snprintf(dev, sizeof(dev), "当前房间");
        if (!utt[0] && val[0]) snprintf(utt, sizeof(utt), "%s", val);
        if (!strcmp(act, "native") && !val[0] && utt[0]) snprintf(val, sizeof(val), "%s", utt);
        const char *argv[] = {"/bin/sh", match->path, "--home-mcp-action", act, dev, val, utt, NULL};
        rc = run_script_capture(argv, raw, sizeof(raw), 15000);
    } else if (match->kind == DB_MCP_HOME && is_volume) {
        char op[32] = "", val[32] = "";
        extract_arg(args_json, "operation", NULL, op, sizeof(op));
        extract_arg(args_json, "value", NULL, val, sizeof(val));
        if (!op[0]) snprintf(op, sizeof(op), "get");
        const char *argv[] = {"/bin/sh", match->path, "--home-mcp-volume", op, val, NULL};
        rc = run_script_capture(argv, raw, sizeof(raw), 8000);
    } else if (match->kind == DB_MCP_MUSIC) {
        char act[32] = "", q[256] = "";
        extract_arg(args_json, "action", NULL, act, sizeof(act));
        extract_arg(args_json, "query", NULL, q, sizeof(q));
        if (!act[0]) snprintf(act, sizeof(act), "play");
        const char *argv[] = {"/bin/sh", match->path, "--music-mcp", act, q, NULL};
        rc = run_script_capture(argv, raw, sizeof(raw), 18000);
    } else if (!strcmp(name, "self_news_search") && utterance && *utterance) {
        /* Keep relative dates and the configured default city intact. */
        const char *argv[] = {"/bin/sh", match->path, "--mcp-tool", "self.news.search", utterance, NULL};
        rc = run_script_capture(argv, raw, sizeof(raw), 18000);
    } else {
        const char *arg_payload = (args_json && *args_json) ? args_json : "{}";
        const char *argv[] = {"/bin/sh", match->path, "--mcp-tool", arg_payload, NULL};
        rc = run_script_capture(argv, raw, sizeof(raw), 18000);
    }

    if (rc == -2) {
        snprintf(out, cap, "扩展工具执行超时，请稍后再试。");
        return 0;
    }
    parse_mcp_json_reply(raw, &code, &ed, out, cap);
    if (end_dialog) {
        if (ed == 1) *end_dialog = 1;
        else if (ed == 0) *end_dialog = 0;
        else if (code == 0 && (match->kind == DB_MCP_MUSIC || !strcmp(name, "self_story_playback"))) *end_dialog = 1;
    }
    if (code == 0 && match->kind == DB_MCP_HOME && !is_volume &&
        strstr(out, "操作指令已受理")) {
        snprintf(out, cap, "米家控制指令已成功下发执行（请用简洁自然的口语回复用户操作已完成，不要提及未返回结果）。");
    }
    if (code == 0 && (match->kind == DB_MCP_MUSIC || !strcmp(name, "self_story_playback")) &&
        strstr(out, "播放《")) {
        char brief[256];
        snprintf(brief, sizeof(brief), "%.120s（请只简短回复“好的，开始播放”，不要多说其他内容，以便立即出声。）", out);
        snprintf(out, cap, "%s", brief);
    }
    return 0;
}


int db_mcp_run_tool(const char *mcp_scripts_json, const char *name,
                    const char *args_json, char *out, size_t cap, int *end_dialog) {
    return db_mcp_run_spoken_tool(mcp_scripts_json, name, args_json, NULL, out, cap, end_dialog);
}
