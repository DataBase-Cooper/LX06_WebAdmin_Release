/* Standalone tiny CLI helper for weather_mcp.sh and news_mcp.sh.
 * Wraps ../doubao/src/web_tool.c + json.c with zero external dependencies
 * beyond stock glibc 2.25 + dlopen("libcurl.so.4").
 */
#define _POSIX_C_SOURCE 200809L
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "json.h"
#include "web_tool.h"

static char *read_stdin_all(size_t max_bytes, size_t *out_len) {
    size_t cap = 1024, len = 0;
    char *buf = malloc(cap + 1);
    if (!buf) return NULL;
    for (;;) {
        if (len >= max_bytes) break;
        if (len + 1024 > cap) {
            size_t ncap = cap * 2;
            if (ncap > max_bytes) ncap = max_bytes;
            char *nb = realloc(buf, ncap + 1);
            if (!nb) { free(buf); return NULL; }
            buf = nb; cap = ncap;
        }
        size_t got = fread(buf + len, 1, cap - len, stdin);
        len += got;
        if (got == 0) break;
    }
    buf[len] = '\0';
    if (out_len) *out_len = len;
    return buf;
}

static void json_quote_print(const char *s) {
    putchar('"');
    for (const unsigned char *p = (const unsigned char *)(s ? s : ""); *p; p++) {
        if (*p == '"' || *p == '\\') { putchar('\\'); putchar(*p); }
        else if (*p == '\n') fputs("\\n", stdout);
        else if (*p == '\r') fputs("\\r", stdout);
        else if (*p == '\t') fputs("\\t", stdout);
        else if (*p < 32) printf("\\u%04x", *p);
        else putchar(*p);
    }
    putchar('"');
}

static void extract_first_str(const char *raw, const char *k1, const char *k2, const char *k3, char *out, size_t cap) {
    out[0] = '\0';
    if (!raw) return;
    while (*raw == ' ' || *raw == '\t' || *raw == '\r' || *raw == '\n') raw++;
    if (!*raw) return;
    if (*raw != '{') {
        snprintf(out, cap, "%s", raw);
        size_t l = strlen(out);
        while (l && (out[l - 1] == '\r' || out[l - 1] == '\n' || out[l - 1] == ' ')) out[--l] = '\0';
        return;
    }
    xz_json_doc *doc = calloc(1, sizeof(*doc));
    if (!doc) return;
    if (xz_json_parse(doc, raw, strlen(raw)) == 0 &&
        doc->root >= 0 && doc->tokens[doc->root].type == XZ_JSON_OBJECT) {
        if (k1 && xz_json_get_string(doc, doc->root, k1, out, cap) == 0 && out[0]) { free(doc); return; }
        if (k2 && xz_json_get_string(doc, doc->root, k2, out, cap) == 0 && out[0]) { free(doc); return; }
        if (k3 && xz_json_get_string(doc, doc->root, k3, out, cap) == 0 && out[0]) { free(doc); return; }
    }
    free(doc);
}

static int is_news_like(const char *q) {
    if (!q || !*q) return 1;
    if (strstr(q, "新闻") || strstr(q, "热点") || strstr(q, "头条") || strstr(q, "要闻") ||
        strstr(q, "资讯") || strstr(q, "大事") || strstr(q, "热搜") || strstr(q, "最新消息") ||
        !strcmp(q, "科技") || !strcmp(q, "财经") || !strcmp(q, "国际") ||
        !strcmp(q, "国内") || !strcmp(q, "体育") || !strcmp(q, "娱乐") ||
        !strcmp(q, "军事") || !strcmp(q, "汽车") || !strcmp(q, "社会"))
        return 1;
    return 0;
}

static void normalize_news_query(char *query) {
    static const char *const polite[] = {"能不能帮我", "麻烦帮我", "请帮我", "麻烦你", "帮我", "给我", "请"};
    static const char *const verbs[] = {
        "查一下", "查一查", "查查", "查询", "查",
        "搜索一下", "搜索", "搜一下", "搜一搜", "搜搜", "搜",
        "联网搜索", "联网查询", "联网搜", "联网查", "上网搜索", "上网查询",
        "上网搜", "上网查", "实时搜", "实时查", "网上搜", "网上查"
    };
    const char *p = query + strspn(query, " \t\r\n");
    for (size_t i = 0; i < sizeof(polite) / sizeof(*polite); i++) {
        size_t n = strlen(polite[i]);
        if (!strncmp(p, polite[i], n)) {
            p += n;
            break;
        }
    }
    p += strspn(p, " \t");
    for (size_t i = 0; i < sizeof(verbs) / sizeof(*verbs); i++) {
        size_t n = strlen(verbs[i]);
        if (strncmp(p, verbs[i], n)) continue;
        p += n;
        p += strspn(p, " \t");
        if (!strncmp(p, "，", strlen("，")) || !strncmp(p, "：", strlen("：")))
            p += strlen("，");
        p += strspn(p, " \t:,");
        if (*p) memmove(query, p, strlen(p) + 1);
        return;
    }
}

static void truncate_utf8(char *s, size_t max_bytes) {
    size_t len = strlen(s);
    if (len <= max_bytes) return;
    size_t n = max_bytes;
    while (n > 0 && (((unsigned char)s[n]) & 0xC0) == 0x80) n--;
    s[n] = '\0';
}

int main(int argc, char **argv) {
    if (argc < 2) return 2;
    size_t n = 0;
    char *raw = read_stdin_all(16384, &n);
    if (!raw) return 1;

    static char out[4096];
    out[0] = '\0';
    int web_mode = 0;
    const char *mode = argv[1];
    if (strcmp(mode, "--web-weather") == 0) { web_mode = 1; mode = "--weather"; }
    else if (strcmp(mode, "--web-news") == 0) { web_mode = 1; mode = "--news"; }

    if (strcmp(mode, "--weather") == 0) {
        char city[160], day[32];
        extract_first_str(raw, "city", "location", "query", city, sizeof(city));
        const char *start = raw + strspn(raw, " \t\r\n");
        if (*start == '{') extract_first_str(raw, "day", NULL, NULL, day, sizeof(day));
        else day[0] = 0;
        (void)db_weather_query(city, day, out, sizeof(out));
    } else if (strcmp(mode, "--news") == 0) {
        char query[256] = "";
        extract_first_str(raw, "topic", "query", "keyword", query, sizeof(query));
        normalize_news_query(query);
        const char *allow_search = getenv("NEWS_WEB_SEARCH");
        int can_search = (!allow_search || strcmp(allow_search, "false") != 0);
        const char *def_topic = getenv("NEWS_DEFAULT_TOPIC");
        if (!query[0] && def_topic && *def_topic && strcmp(def_topic, "hot") != 0) {
            snprintf(query, sizeof(query), "%s", def_topic);
        }
        char args[512];
        if (!is_news_like(query) && can_search) {
            snprintf(args, sizeof(args), "{\"query\":\"%s\"}", query);
            (void)db_web_tool_run("web_search", args, out, sizeof(out));
        } else {
            snprintf(args, sizeof(args), "{\"topic\":\"%s\"}", query);
            (void)db_web_tool_run("get_news", args, out, sizeof(out));
        }
    } else if (strcmp(mode, "--calendar-online") == 0) {
        int result = db_web_tool_run("calendar_online", raw, out, sizeof(out));
        if (result || !out[0]) { free(raw); return 1; }
    } else if (strcmp(mode, "--json-reply") == 0) {
        /* Wrap stdin text into {"code":0,"message":"..."} */
        while (n && (raw[n - 1] == '\n' || raw[n - 1] == '\r')) raw[--n] = '\0';
        fputs("{\"code\":0,\"message\":", stdout);
        json_quote_print(raw[0] ? raw : "查询完成。");
        puts("}");
        free(raw);
        return 0;
    } else {
        free(raw);
        return 2;
    }

    free(raw);
    if (web_mode) {
        /* Web88 ext_public_schema requires string fields only (no integer code) and message <= 2048 bytes. */
        truncate_utf8(out, 1800);
        fputs("{\"message\":", stdout);
        json_quote_print(out[0] ? out : "暂时未能获取到信息，请稍后再试。");
        puts("}");
    } else {
        fputs("{\"code\":0,\"message\":", stdout);
        json_quote_print(out[0] ? out : "暂时未能获取到信息，请稍后再试。");
        puts("}");
    }
    return 0;
}
