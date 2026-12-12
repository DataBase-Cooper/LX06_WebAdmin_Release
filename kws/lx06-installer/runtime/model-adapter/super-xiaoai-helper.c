/* Embedded helper for super_xiaoai_account.sh (Xiaomi Super XiaoAI / MiMo).
 * Zero external crypto dependencies (inline RFC1321 MD5 + RFC3174 SHA1 + Base64).
 * Linked with ../doubao/src/json.c and ../doubao/src/web_tool.c for:
 *   - Xiaomi Passport auth helpers + OpenAI SSE & tool_calls streaming
 *   - Real-time web tools: get_weather, get_news, web_search
 *   - Safe local MCP extension discovery, schema generation & dispatch resolution
 */
#define _GNU_SOURCE
#include <ctype.h>
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>
#include "json.h"

/* ======================== Inline MD5 (RFC 1321) ======================== */
static uint32_t md5_rotl(uint32_t x, uint32_t n) { return (x << n) | (x >> (32 - n)); }

static void md5_compute(const uint8_t *msg, size_t len, uint8_t out[16]) {
    static const uint32_t K[64] = {
        0xd76aa478,0xe8c7b756,0x242070db,0xc1bdceee,0xf57c0faf,0x4787c62a,0xa8304613,0xfd469501,
        0x698098d8,0x8b44f7af,0xffff5bb1,0x895cd7be,0x6b901122,0xfd987193,0xa679438e,0x49b40821,
        0xf61e2562,0xc040b340,0x265e5a51,0xe9b6c7aa,0xd62f105d,0x02441453,0xd8a1e681,0xe7d3fbc8,
        0x21e1cde6,0xc33707d6,0xf4d50d87,0x455a14ed,0xa9e3e905,0xfcefa3f8,0x676f02d9,0x8d2a4c8a,
        0xfffa3942,0x8771f681,0x6d9d6122,0xfde5380c,0xa4beea44,0x4bdecfa9,0xf6bb4b60,0xbebfbc70,
        0x289b7ec6,0xeaa127fa,0xd4ef3085,0x04881d05,0xd9d4d039,0xe6db99e5,0x1fa27cf8,0xc4ac5665,
        0xf4292244,0x432aff97,0xab9423a7,0xfc93a039,0x655b59c3,0x8f0ccc92,0xffeff47d,0x85845dd1,
        0x6fa87e4f,0xfe2ce6e0,0xa3014314,0x4e0811a1,0xf7537e82,0xbd3af235,0x2ad7d2bb,0xeb86d391
    };
    static const uint32_t S[64] = {
        7,12,17,22,7,12,17,22,7,12,17,22,7,12,17,22,
        5, 9,14,20,5, 9,14,20,5, 9,14,20,5, 9,14,20,
        4,11,16,23,4,11,16,23,4,11,16,23,4,11,16,23,
        6,10,15,21,6,10,15,21,6,10,15,21,6,10,15,21
    };
    size_t new_len = len + 1;
    while (new_len % 64 != 56) new_len++;
    uint8_t *buf = calloc(new_len + 8, 1);
    if (!buf) return;
    if (len) memcpy(buf, msg, len);
    buf[len] = 0x80;
    uint64_t bits = (uint64_t)len * 8;
    for (int i = 0; i < 8; i++) buf[new_len + i] = (uint8_t)(bits >> (8 * i));

    uint32_t a0 = 0x67452301, b0 = 0xefcdab89, c0 = 0x98badcfe, d0 = 0x10325476;
    for (size_t off = 0; off < new_len + 8; off += 64) {
        uint32_t M[16];
        for (int i = 0; i < 16; i++) {
            const uint8_t *p = buf + off + i * 4;
            M[i] = (uint32_t)p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24);
        }
        uint32_t A = a0, B = b0, C = c0, D = d0;
        for (int i = 0; i < 64; i++) {
            uint32_t F, g;
            if (i < 16) { F = (B & C) | ((~B) & D); g = (uint32_t)i; }
            else if (i < 32) { F = (D & B) | ((~D) & C); g = (uint32_t)(5 * i + 1) & 15; }
            else if (i < 48) { F = B ^ C ^ D; g = (uint32_t)(3 * i + 5) & 15; }
            else { F = C ^ (B | (~D)); g = (uint32_t)(7 * i) & 15; }
            F += A + K[i] + M[g];
            A = D; D = C; C = B; B += md5_rotl(F, S[i]);
        }
        a0 += A; b0 += B; c0 += C; d0 += D;
    }
    free(buf);
    uint32_t h[4] = { a0, b0, c0, d0 };
    for (int i = 0; i < 4; i++) {
        out[i*4+0] = (uint8_t)(h[i] & 0xff);
        out[i*4+1] = (uint8_t)((h[i] >> 8) & 0xff);
        out[i*4+2] = (uint8_t)((h[i] >> 16) & 0xff);
        out[i*4+3] = (uint8_t)((h[i] >> 24) & 0xff);
    }
}

/* ======================== Inline SHA1 (RFC 3174) ======================== */
static uint32_t sha1_rotl(uint32_t x, uint32_t n) { return (x << n) | (x >> (32 - n)); }

static void sha1_compute(const uint8_t *msg, size_t len, uint8_t out[20]) {
    size_t new_len = len + 1;
    while (new_len % 64 != 56) new_len++;
    uint8_t *buf = calloc(new_len + 8, 1);
    if (!buf) return;
    if (len) memcpy(buf, msg, len);
    buf[len] = 0x80;
    uint64_t bits = (uint64_t)len * 8;
    for (int i = 0; i < 8; i++) buf[new_len + 7 - i] = (uint8_t)(bits >> (8 * i));

    uint32_t h0 = 0x67452301, h1 = 0xEFCDAB89, h2 = 0x98BADCFE, h3 = 0x10325476, h4 = 0xC3D2E1F0;
    for (size_t off = 0; off < new_len + 8; off += 64) {
        uint32_t W[80];
        for (int i = 0; i < 16; i++) {
            const uint8_t *p = buf + off + i * 4;
            W[i] = ((uint32_t)p[0] << 24) | ((uint32_t)p[1] << 16) | ((uint32_t)p[2] << 8) | (uint32_t)p[3];
        }
        for (int i = 16; i < 80; i++) W[i] = sha1_rotl(W[i-3] ^ W[i-8] ^ W[i-14] ^ W[i-16], 1);
        uint32_t a = h0, b = h1, c = h2, d = h3, e = h4;
        for (int i = 0; i < 80; i++) {
            uint32_t f, k;
            if (i < 20) { f = (b & c) | ((~b) & d); k = 0x5A827999; }
            else if (i < 40) { f = b ^ c ^ d; k = 0x6ED9EBA1; }
            else if (i < 60) { f = (b & c) | (b & d) | (c & d); k = 0x8F1BBCDC; }
            else { f = b ^ c ^ d; k = 0xCA62C1D6; }
            uint32_t t = sha1_rotl(a, 5) + f + e + k + W[i];
            e = d; d = c; c = sha1_rotl(b, 30); b = a; a = t;
        }
        h0 += a; h1 += b; h2 += c; h3 += d; h4 += e;
    }
    free(buf);
    uint32_t h[5] = { h0, h1, h2, h3, h4 };
    for (int i = 0; i < 5; i++) {
        out[i*4+0] = (uint8_t)((h[i] >> 24) & 0xff);
        out[i*4+1] = (uint8_t)((h[i] >> 16) & 0xff);
        out[i*4+2] = (uint8_t)((h[i] >> 8) & 0xff);
        out[i*4+3] = (uint8_t)(h[i] & 0xff);
    }
}

static void b64_print(const uint8_t *in, size_t n) {
    static const char T[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    for (size_t i = 0; i < n; i += 3) {
        uint32_t v = ((uint32_t)in[i] << 16) |
                     (i + 1 < n ? ((uint32_t)in[i + 1] << 8) : 0) |
                     (i + 2 < n ? (uint32_t)in[i + 2] : 0);
        putchar(T[(v >> 18) & 63]);
        putchar(T[(v >> 12) & 63]);
        putchar(i + 1 < n ? T[(v >> 6) & 63] : '=');
        putchar(i + 2 < n ? T[v & 63] : '=');
    }
    putchar('\n');
}

/* ======================== File & JSON Helpers ======================== */
static char *read_all_fp(FILE *fp, size_t max_bytes, size_t *out_len) {
    size_t cap = 4096, len = 0;
    char *buf = malloc(cap + 1);
    if (!buf) return NULL;
    for (;;) {
        if (len >= max_bytes) break;
        if (len + 4096 > cap) {
            size_t ncap = cap * 2;
            if (ncap > max_bytes) ncap = max_bytes;
            char *nb = realloc(buf, ncap + 1);
            if (!nb) { free(buf); return NULL; }
            buf = nb; cap = ncap;
        }
        size_t want = cap - len;
        size_t got = fread(buf + len, 1, want, fp);
        len += got;
        if (got == 0) break;
    }
    buf[len] = 0;
    if (out_len) *out_len = len;
    return buf;
}

static char *read_all_stdin(size_t max_bytes, size_t *out_len) {
    return read_all_fp(stdin, max_bytes, out_len);
}

static char *read_all_file(const char *path, size_t max_bytes, size_t *out_len) {
    if (!path || !*path) return NULL;
    FILE *fp = fopen(path, "rb");
    if (!fp) return NULL;
    char *s = read_all_fp(fp, max_bytes, out_len);
    fclose(fp);
    return s;
}

static void json_quote_out(const char *s, FILE *fp) {
    fputc('"', fp);
    for (const unsigned char *p = (const unsigned char *)(s ? s : ""); *p; p++) {
        if (*p == '"' || *p == '\\') { fputc('\\', fp); fputc(*p, fp); }
        else if (*p == '\n') fputs("\\n", fp);
        else if (*p == '\r') fputs("\\r", fp);
        else if (*p == '\t') fputs("\\t", fp);
        else if (*p < 32) fprintf(fp, "\\u%04x", *p);
        else fputc(*p, fp);
    }
    fputc('"', fp);
}

static const char *strip_xiaomi_prefix(const char *s) {
    while (*s == ' ' || *s == '\t' || *s == '\r' || *s == '\n') s++;
    if (strncmp(s, "&&&START&&&", 11) == 0) s += 11;
    while (*s == ' ' || *s == '\t' || *s == '\r' || *s == '\n') s++;
    return s;
}

static int valid_script_name(const char *s) {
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

/* ======================== Auth Subcommands ======================== */
static int cmd_md5_upper(void) {
    size_t n = 0;
    char *s = read_all_stdin(65536, &n);
    if (!s) return 1;
    uint8_t d[16];
    md5_compute((const uint8_t *)s, n, d);
    free(s);
    for (int i = 0; i < 16; i++) printf("%02X", d[i]);
    putchar('\n');
    return 0;
}

static int cmd_sha1_b64(void) {
    size_t n = 0;
    char *s = read_all_stdin(65536, &n);
    if (!s) return 1;
    uint8_t d[20];
    sha1_compute((const uint8_t *)s, n, d);
    free(s);
    b64_print(d, 20);
    return 0;
}

static int cmd_urlencode(void) {
    size_t n = 0;
    char *s = read_all_stdin(65536, &n);
    if (!s) return 1;
    static const char H[] = "0123456789ABCDEF";
    for (size_t i = 0; i < n; i++) {
        unsigned char b = (unsigned char)s[i];
        if ((b >= '0' && b <= '9') || (b >= 'A' && b <= 'Z') || (b >= 'a' && b <= 'z') ||
            b == '-' || b == '_' || b == '.' || b == '~') {
            putchar(b);
        } else {
            putchar('%'); putchar(H[b >> 4]); putchar(H[b & 15]);
        }
    }
    putchar('\n');
    free(s);
    return 0;
}

static int cmd_strip_json(void) {
    size_t n = 0;
    char *s = read_all_stdin(524288, &n);
    if (!s) return 1;
    const char *p = strip_xiaomi_prefix(s);
    fputs(p, stdout);
    free(s);
    return 0;
}

static int cmd_raw_int(const char *key) {
    size_t n = 0;
    char *s = read_all_stdin(524288, &n);
    if (!s) return 1;
    const char *p = strip_xiaomi_prefix(s);
    char pat[128];
    if (snprintf(pat, sizeof(pat), "\"%s\"", key) >= (int)sizeof(pat)) { free(s); return 1; }
    const char *at = strstr(p, pat);
    if (!at) { free(s); return 1; }
    at += strlen(pat);
    while (*at == ' ' || *at == '\t' || *at == '\r' || *at == '\n') at++;
    if (*at != ':') { free(s); return 1; }
    at++;
    while (*at == ' ' || *at == '\t' || *at == '\r' || *at == '\n') at++;
    int quoted = 0;
    if (*at == '"') { quoted = 1; at++; }
    const char *start = at;
    if (*at == '-') at++;
    if (!isdigit((unsigned char)*at)) { free(s); return 1; }
    while (isdigit((unsigned char)*at)) at++;
    if (quoted && *at != '"') { free(s); return 1; }
    fwrite(start, 1, (size_t)(at - start), stdout);
    putchar('\n');
    free(s);
    return 0;
}

static int cmd_first_2fa_option(void) {
    size_t n = 0;
    char *s = read_all_stdin(524288, &n);
    if (!s) return 1;
    const char *p = strip_xiaomi_prefix(s);
    xz_json_doc *doc = calloc(1, sizeof(*doc));
    if (!doc) { free(s); return 1; }
    if (xz_json_parse(doc, p, strlen(p)) != 0 || doc->token_count < 1 || doc->tokens[0].type != XZ_JSON_OBJECT) {
        free(doc); free(s); return 1;
    }
    int tfa = xz_json_object_get(doc, 0, "twoFactorAuth");
    if (tfa >= 0 && doc->tokens[tfa].end - doc->tokens[tfa].start == 4 &&
        memcmp(doc->source + doc->tokens[tfa].start, "true", 4) == 0) {
        puts("HARDWARE_2FA");
        free(doc); free(s);
        return 2;
    }
    int opts = xz_json_object_get(doc, 0, "options");
    if (opts < 0 || doc->tokens[opts].type != XZ_JSON_ARRAY) { free(doc); free(s); return 1; }
    int first = -1, has_sms = 0;
    for (int c = doc->tokens[opts].first_child; c >= 0; c = doc->tokens[c].next_sibling) {
        char num[32];
        size_t len = (size_t)(doc->tokens[c].end - doc->tokens[c].start);
        if (len == 0 || len >= sizeof(num)) continue;
        memcpy(num, doc->source + doc->tokens[c].start, len);
        num[len] = 0;
        int v = atoi(num);
        if (first < 0) first = v;
        if (v == 4) has_sms = 1;
    }
    free(doc); free(s);
    if (first < 0) return 1;
    printf("%d\n", has_sms ? 4 : first);
    return 0;
}

static int cmd_extract_cookie(const char *name) {
    size_t n = 0;
    char *s = read_all_stdin(262144, &n);
    if (!s) return 1;
    size_t nlen = strlen(name);
    char found[2048] = "";
    char *line = s;
    while (line && *line) {
        char *nl = strchr(line, '\n');
        if (nl) *nl = 0;
        size_t l = strlen(line);
        while (l && (line[l-1] == '\r' || line[l-1] == ' ')) line[--l] = 0;
        if (strncasecmp(line, "Set-Cookie:", 11) == 0) {
            char *p = line + 11;
            while (*p == ' ' || *p == '\t') p++;
            if (strncmp(p, name, nlen) == 0 && p[nlen] == '=') {
                char *v = p + nlen + 1;
                char *semi = strchr(v, ';');
                size_t vlen = semi ? (size_t)(semi - v) : strlen(v);
                while (vlen && (v[vlen-1] == ' ' || v[vlen-1] == '\t')) vlen--;
                if (vlen > 0 && vlen < sizeof(found) &&
                    !(vlen == 7 && memcmp(v, "EXPIRED", 7) == 0) &&
                    !(vlen == 2 && memcmp(v, "\"\"", 2) == 0)) {
                    memcpy(found, v, vlen);
                    found[vlen] = 0;
                }
            }
        }
        line = nl ? nl + 1 : NULL;
    }
    free(s);
    if (!found[0]) return 1;
    puts(found);
    return 0;
}

static int cmd_extract_location(void) {
    size_t n = 0;
    char *s = read_all_stdin(262144, &n);
    if (!s) return 1;
    char found[2048] = "";
    char *line = s;
    while (line && *line) {
        char *nl = strchr(line, '\n');
        if (nl) *nl = 0;
        size_t l = strlen(line);
        while (l && (line[l-1] == '\r' || line[l-1] == ' ')) line[--l] = 0;
        if (strncasecmp(line, "Location:", 9) == 0) {
            char *p = line + 9;
            while (*p == ' ' || *p == '\t') p++;
            if (*p && strlen(p) < sizeof(found)) strcpy(found, p);
        }
        line = nl ? nl + 1 : NULL;
    }
    free(s);
    if (!found[0]) return 1;
    puts(found);
    return 0;
}

/* ======================== MCP Discovery & Schemas ======================== */
enum sx_mcp_kind {
    MCP_NONE = 0,
    MCP_HOME = 1,
    MCP_MUSIC = 2,
    MCP_GENERIC = 3
};

struct sx_mcp_entry {
    enum sx_mcp_kind kind;
    char script[68];
    char path[256];
    char tool_name[68];       /* original LX06-MCP-TOOL name */
    char openai_name[68];     /* OpenAI-safe name (dots -> underscores) */
    char description[1024];
};

static int inspect_mcp_script(const char *apps_dir, const char *script_name, struct sx_mcp_entry *out) {
    memset(out, 0, sizeof(*out));
    if (!valid_script_name(script_name)) return 0;
    char path[256];
    if (snprintf(path, sizeof(path), "%s/%s", apps_dir, script_name) >= (int)sizeof(path)) return 0;
    struct stat st;
    if (lstat(path, &st) != 0 || !S_ISREG(st.st_mode)) return 0;
    FILE *fp = fopen(path, "rb");
    if (!fp) return 0;
    char hdr[2048];
    size_t got = fread(hdr, 1, sizeof(hdr) - 1, fp);
    fclose(fp);
    hdr[got] = 0;

    int is_home = 0, is_music = 0;
    char tool_name[68] = "";
    char desc[1024] = "";

    char *line = hdr;
    while (line && *line) {
        char *nl = strchr(line, '\n');
        if (nl) *nl = 0;
        size_t l = strlen(line);
        while (l && line[l - 1] == '\r') line[--l] = 0;
        if (strcmp(line, "# LX06-HOME-MCP: 1") == 0) is_home = 1;
        else if (strcmp(line, "# LX06-MUSIC-MCP: 1") == 0) is_music = 1;
        else if (strncmp(line, "# LX06-MCP-TOOL: ", 17) == 0) {
            snprintf(tool_name, sizeof(tool_name), "%s", line + 17);
        } else if (strncmp(line, "# LX06-MCP-DESCRIPTION: ", 24) == 0) {
            snprintf(desc, sizeof(desc), "%s", line + 24);
        }
        line = nl ? nl + 1 : NULL;
    }

    snprintf(out->script, sizeof(out->script), "%s", script_name);
    snprintf(out->path, sizeof(out->path), "%s", path);
    if (is_home) {
        out->kind = MCP_HOME;
        snprintf(out->openai_name, sizeof(out->openai_name), "mijia_home_control");
        return 1;
    }
    if (is_music) {
        out->kind = MCP_MUSIC;
        snprintf(out->openai_name, sizeof(out->openai_name), "online_music");
        return 1;
    }
    if (tool_name[0]) {
        out->kind = MCP_GENERIC;
        snprintf(out->tool_name, sizeof(out->tool_name), "%s", tool_name);
        size_t o = 0;
        for (const char *p = tool_name; *p && o + 1 < sizeof(out->openai_name); p++) {
            unsigned char c = (unsigned char)*p;
            if ((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '_' || c == '-')
                out->openai_name[o++] = (char)c;
            else
                out->openai_name[o++] = '_';
        }
        out->openai_name[o] = 0;
        if (desc[0]) snprintf(out->description, sizeof(out->description), "%s", desc);
        else snprintf(out->description, sizeof(out->description), "调用本地扩展脚本 %s 执行操作。", script_name);
        return 1;
    }
    return 0;
}

static int parse_mcp_scripts_list(const char *json_text, struct sx_mcp_entry *entries, int max_entries) {
    const char *apps_dir = getenv("SX_APPS_DIR");
    if (!apps_dir || !*apps_dir) apps_dir = "/data/lx06/apps";
    int count = 0;
    if (!json_text || !*json_text) return 0;

    size_t jlen = strlen(json_text);
    char *wrapped = malloc(jlen + 8);
    if (!wrapped) return 0;
    snprintf(wrapped, jlen + 8, "{\"a\":%s}", json_text);

    xz_json_doc *doc = calloc(1, sizeof(*doc));
    if (!doc) { free(wrapped); return 0; }
    int arr = -1;
    if (xz_json_parse(doc, wrapped, strlen(wrapped)) == 0 &&
        doc->token_count > 0 && (arr = xz_json_object_get(doc, 0, "a")) >= 0 &&
        doc->tokens[arr].type == XZ_JSON_ARRAY) {
        for (int row = doc->tokens[arr].first_child; row >= 0 && count < max_entries; row = doc->tokens[row].next_sibling) {
            char name[80] = "";
            if (doc->tokens[row].type == XZ_JSON_STRING) {
                (void)xz_json_decode_token(doc, row, name, sizeof(name));
            } else if (doc->tokens[row].type == XZ_JSON_OBJECT) {
                int fields = xz_json_object_get(doc, row, "fields");
                if (fields >= 0 && doc->tokens[fields].type == XZ_JSON_OBJECT) {
                    (void)xz_json_get_string(doc, fields, "script", name, sizeof(name));
                }
                if (!name[0]) (void)xz_json_get_string(doc, row, "script", name, sizeof(name));
            }
            if (!name[0]) continue;
            /* Deduplicate */
            int dup = 0;
            for (int k = 0; k < count; k++) {
                if (strcmp(entries[k].script, name) == 0) { dup = 1; break; }
            }
            if (dup) continue;
            struct sx_mcp_entry e;
            if (inspect_mcp_script(apps_dir, name, &e)) {
                entries[count++] = e;
            }
        }
    }
    free(doc);
    free(wrapped);
    return count;
}

static void emit_tool_sep(int *emitted) {
    if (*emitted) fputc(',', stdout);
    *emitted = 1;
}

static int cmd_build_tools_json(void) {
    size_t n = 0;
    char *s = read_all_stdin(65536, &n);
    struct sx_mcp_entry entries[12];
    int count = parse_mcp_scripts_list(s ? s : "", entries, 12);
    free(s);

    int emitted = 0, has_home = 0, has_music = 0;
    fputc('[', stdout);

    for (int i = 0; i < count; i++) {
        if (entries[i].kind == MCP_HOME && !has_home) {
            has_home = 1;
            emit_tool_sep(&emitted);
            fputs("{\"type\":\"function\",\"function\":{\"name\":\"mijia_home_control\","
                  "\"description\":\"控制米家智能家居设备或查询设备状态与室内温湿度（灯光、空调、窗帘、风扇、插座、情景模式、门禁等）。当用户要求开关电器、调节亮度/温度/模式、拉开窗帘、执行情景或查询室温湿度时必须调用。\","
                  "\"parameters\":{\"type\":\"object\",\"properties\":{"
                  "\"action\":{\"type\":\"string\",\"description\":\"操作类型：常规自然语言控制优先填 native；也可填 on、off、raise、lower、stop、scene、mode、temperature、brightness、open_to、close_to、light_color、light_mode、fresh_air_on、fresh_air_off、comfort、query_temperature、query_target_temperature、query_humidity、query_climate、query_status、inventory\"},"
                  "\"device\":{\"type\":\"string\",\"description\":\"设备或情景名称（如客厅灯、卧室空调、窗帘）；当 action 为 native 时固定填 当前房间\"},"
                  "\"value\":{\"type\":\"string\",\"description\":\"参数值：action 为 native 时填完整指令（如打开客厅灯、把卧室空调调到26度）；temperature 填摄氏度数字；brightness/open_to/close_to 填 0 到 100；mode 填 cool/heat/auto/dry/fan；其余留空\"},"
                  "\"utterance\":{\"type\":\"string\",\"description\":\"用户的完整原话，便于精准匹配自定义设备通道词与多设备组合指令\"}"
                  "},\"required\":[\"action\",\"device\",\"utterance\"]}}}", stdout);

            emit_tool_sep(&emitted);
            fputs("{\"type\":\"function\",\"function\":{\"name\":\"speaker_volume\","
                  "\"description\":\"查询或调节小爱音箱自身的播放音量（如调大声音、调小一点、音量设为50、现在音量是多少）。\","
                  "\"parameters\":{\"type\":\"object\",\"properties\":{"
                  "\"operation\":{\"type\":\"string\",\"enum\":[\"get\",\"set\",\"adjust\"],\"description\":\"get 查询当前音量，set 设为指定百分比，adjust 相对增减音量\"},"
                  "\"value\":{\"type\":\"string\",\"description\":\"set 时填 0 到 100 的整数；adjust 时填整数如 15 或 -15；get 时留空\"}"
                  "},\"required\":[\"operation\"]}}}", stdout);
        } else if (entries[i].kind == MCP_MUSIC && !has_music) {
            has_music = 1;
            emit_tool_sep(&emitted);
            fputs("{\"type\":\"function\",\"function\":{\"name\":\"online_music\","
                  "\"description\":\"在音箱上播放或控制在线音乐（哔哩哔哩+抖音双源，支持歌手/歌名/专辑点播，以及24类随机歌单：热门歌曲、儿歌、粤语歌曲、流行、经典老歌、轻音乐、助眠、车载音乐、运动健身、摇滚、民谣、古风、英文歌、日韩动漫、说唱、DJ、爵士、伤感情歌、广场舞、戏曲等；支持下一首、上一首、重播、单曲循环、停止播放）。用户要求放歌、听歌、切歌、停歌时必须调用。\","
                  "\"parameters\":{\"type\":\"object\",\"properties\":{"
                  "\"action\":{\"type\":\"string\",\"enum\":[\"play\",\"next\",\"previous\",\"replay\",\"resume\",\"stop\",\"mode\"],\"description\":\"play 点播歌曲或歌单，next 下一首，previous 上一首，replay 重播，resume 继续，stop 停止播放，mode 切换模式\"},"
                  "\"query\":{\"type\":\"string\",\"description\":\"action=play 时填歌名/歌手或分类名（如周杰伦的枫、热门歌曲、儿歌、粤语歌曲）；action=mode 时填 单曲循环、取消单曲循环、顺序播放 或 随机播放；其余留空\"}"
                  "},\"required\":[\"action\"]}}}", stdout);
        } else if (entries[i].kind == MCP_GENERIC) {
            emit_tool_sep(&emitted);
            fputs("{\"type\":\"function\",\"function\":{\"name\":", stdout);
            json_quote_out(entries[i].openai_name, stdout);
            fputs(",\"description\":", stdout);
            json_quote_out(entries[i].description, stdout);
            if (strcmp(entries[i].openai_name, "self_weather_query") == 0) {
                fputs(",\"parameters\":{\"type\":\"object\",\"properties\":{\"query\":{\"type\":\"string\",\"description\":\"城市或区县名（如北京、上海、深圳）；若用户未说城市名请传空字符串，使用默认城市\"}}}}}", stdout);
            } else if (strcmp(entries[i].openai_name, "self_news_search") == 0) {
                fputs(",\"parameters\":{\"type\":\"object\",\"properties\":{\"query\":{\"type\":\"string\",\"description\":\"新闻主题（如科技、财经、国际）或联网搜索关键词；问今日热点新闻传空字符串\"}}}}}", stdout);
            } else {
                fputs(",\"parameters\":{\"type\":\"object\",\"properties\":{\"query\":{\"type\":\"string\",\"description\":\"用户的点播内容、关键词或控制指令\"}},\"required\":[\"query\"]}}}", stdout);
            }
        }
    }

    fputs("]\n", stdout);
    return 0;
}

static int cmd_resolve_mcp_tool(const char *tool_name) {
    size_t n = 0;
    char *s = read_all_stdin(65536, &n);
    struct sx_mcp_entry entries[12];
    int count = parse_mcp_scripts_list(s ? s : "", entries, 12);
    free(s);

    for (int i = 0; i < count; i++) {
        if (entries[i].kind == MCP_HOME && strcmp(tool_name, "mijia_home_control") == 0) {
            printf("home\t%s\n", entries[i].path);
            return 0;
        }
        if (entries[i].kind == MCP_HOME && strcmp(tool_name, "speaker_volume") == 0) {
            printf("volume\t%s\n", entries[i].path);
            return 0;
        }
        if (entries[i].kind == MCP_MUSIC && strcmp(tool_name, "online_music") == 0) {
            printf("music\t%s\n", entries[i].path);
            return 0;
        }
        if (entries[i].kind == MCP_GENERIC && strcmp(tool_name, entries[i].openai_name) == 0) {
            printf("generic\t%s\n", entries[i].path);
            return 0;
        }
    }
    return 1;
}

/* ======================== Chat Request Builder ======================== */
static void build_default_sys_prompt(char *buf, size_t cap, int has_tools, const char *default_city) {
    time_t now = time(NULL);
    struct tm tmv;
    char tstr[96] = "";
    static const char *const wdays[7] = {"星期日", "星期一", "星期二", "星期三", "星期四", "星期五", "星期六"};
    if (localtime_r(&now, &tmv)) {
        int wd = (tmv.tm_wday >= 0 && tmv.tm_wday < 7) ? tmv.tm_wday : 0;
        snprintf(tstr, sizeof(tstr), "当前时间：%04d年%02d月%02d日 %02d:%02d（%s）。",
                 tmv.tm_year + 1900, tmv.tm_mon + 1, tmv.tm_mday, tmv.tm_hour, tmv.tm_min, wdays[wd]);
    }
    char city_hint[160] = "";
    if (default_city && *default_city) {
        snprintf(city_hint, sizeof(city_hint), "用户默认所在城市：%s（问天气未提城市时优先查该城市）。", default_city);
    }
    if (has_tools) {
        snprintf(buf, cap,
                 "你是运行在小米智能音箱上的超级小爱语音助手。%s%s"
                 "请用自然、简洁的中文口语直接回答，严禁使用Markdown符号、星号、井号、加粗或项目列表排版。"
                 "当用户询问天气、新闻、实时资讯，或要求播放音乐、讲故事、调节音量、控制米家智能家居时，必须主动调用对应工具获取实时数据或执行操作，切勿凭空编造或推托无法做到。"
                 "拿到工具结果后，请直接用简短自然的口语向用户汇报。",
                 tstr, city_hint);
    } else {
        snprintf(buf, cap,
                 "你是运行在小米智能音箱上的超级小爱语音助手。%s"
                 "请用自然、简洁的中文口语直接回答，不要使用Markdown符号、星号、井号或列表排版。",
                 tstr);
    }
}

static int cmd_build_chat(int argc, char **argv) {
    const char *model = argv[2];
    int with_sys = 1;
    const char *tools_file = NULL;
    const char *tool_hist_file = NULL;
    const char *default_city = getenv("SX_DEFAULT_CITY");

    for (int i = 3; i < argc; i++) {
        if (strcmp(argv[i], "--no-sys") == 0) with_sys = 0;
        else if (strcmp(argv[i], "--tools-file") == 0 && i + 1 < argc) tools_file = argv[++i];
        else if (strcmp(argv[i], "--tool-history") == 0 && i + 1 < argc) tool_hist_file = argv[++i];
        else if (strcmp(argv[i], "--default-city") == 0 && i + 1 < argc) default_city = argv[++i];
    }

    size_t n = 0;
    char *s = read_all_stdin(131072, &n);
    if (!s) return 1;
    xz_json_doc *doc = calloc(1, sizeof(*doc));
    if (!doc) { free(s); return 1; }
    if (xz_json_parse(doc, s, n) != 0 || doc->token_count < 1 || doc->tokens[0].type != XZ_JSON_OBJECT) {
        free(doc); free(s); return 1;
    }
    int input = xz_json_object_get(doc, 0, "input");
    if (input < 0 || doc->tokens[input].type != XZ_JSON_ARRAY) { free(doc); free(s); return 1; }

    size_t tools_len = 0;
    char *tools_json = tools_file ? read_all_file(tools_file, 65536, &tools_len) : NULL;
    int has_tools = 0;
    if (tools_json) {
        const char *tp = tools_json;
        while (*tp == ' ' || *tp == '\t' || *tp == '\r' || *tp == '\n') tp++;
        if (tp[0] == '[' && tp[1] != ']' && tp[1] != '\0') has_tools = 1;
    }

    int has_sys = 0;
    for (int item = doc->tokens[input].first_child; item >= 0; item = doc->tokens[item].next_sibling) {
        char role[32] = "";
        if (xz_json_get_string(doc, item, "role", role, sizeof(role)) == 0 && strcmp(role, "system") == 0) {
            has_sys = 1;
            break;
        }
    }

    fputs("{\"model\":", stdout);
    json_quote_out(model, stdout);
    fputs(",\"stream\":true,\"messages\":[", stdout);
    int emitted = 0;
    if (with_sys && !has_sys) {
        char sys_buf[1024];
        build_default_sys_prompt(sys_buf, sizeof(sys_buf), has_tools, default_city);
        fputs("{\"role\":\"system\",\"content\":", stdout);
        json_quote_out(sys_buf, stdout);
        fputc('}', stdout);
        emitted = 1;
    }
    for (int item = doc->tokens[input].first_child; item >= 0; item = doc->tokens[item].next_sibling) {
        char role[32] = "";
        static char content[16384];
        if (xz_json_get_string(doc, item, "role", role, sizeof(role)) != 0) continue;
        if (xz_json_get_string(doc, item, "content", content, sizeof(content)) != 0) continue;
        if (!content[0]) continue;
        if (emitted) fputc(',', stdout);
        fputs("{\"role\":", stdout);
        json_quote_out(role, stdout);
        fputs(",\"content\":", stdout);
        json_quote_out(content, stdout);
        fputc('}', stdout);
        emitted = 1;
    }
    free(doc);
    free(s);

    if (tool_hist_file && *tool_hist_file) {
        FILE *hf = fopen(tool_hist_file, "rb");
        if (hf) {
            static char hline[65536];
            while (fgets(hline, sizeof(hline), hf)) {
                size_t hl = strlen(hline);
                while (hl && (hline[hl - 1] == '\n' || hline[hl - 1] == '\r')) hline[--hl] = 0;
                if (!hl || hline[0] != '{') continue;
                if (emitted) fputc(',', stdout);
                fwrite(hline, 1, hl, stdout);
                emitted = 1;
            }
            fclose(hf);
        }
    }

    fputc(']', stdout);
    if (has_tools) {
        fputs(",\"tools\":", stdout);
        /* Trim trailing whitespace */
        while (tools_len && (tools_json[tools_len - 1] == '\n' || tools_json[tools_len - 1] == '\r' || tools_json[tools_len - 1] == ' '))
            tools_json[--tools_len] = 0;
        fwrite(tools_json, 1, tools_len, stdout);
        fputs(",\"tool_choice\":\"auto\"", stdout);
    }
    free(tools_json);
    fputs("}\n", stdout);
    return emitted ? 0 : 1;
}

/* ======================== SSE + Tool-Calls Stream Parser ======================== */
#define MAX_TOOL_CALLS 8

struct tool_call_acc {
    int active;
    char id[128];
    char name[96];
    char args[4096];
    size_t args_len;
};

static void write_error_file(const char *path, const char *msg) {
    if (!path || !*path || !msg || !*msg) return;
    int fd = open(path, O_WRONLY | O_CREAT | O_TRUNC | O_NOFOLLOW, 0600);
    if (fd >= 0) {
        (void)!write(fd, msg, strlen(msg));
        close(fd);
    }
}

static int write_tool_calls_file(const char *path, const struct tool_call_acc *calls, int n_slots) {
    if (!path || !*path) return -1;
    int fd = open(path, O_WRONLY | O_CREAT | O_TRUNC | O_NOFOLLOW, 0600);
    if (fd < 0) return -1;
    FILE *fp = fdopen(fd, "wb");
    if (!fp) { close(fd); return -1; }

    fputs("{\"assistant_msg\":{\"role\":\"assistant\",\"content\":null,\"tool_calls\":[", fp);
    int emitted = 0;
    for (int i = 0; i < n_slots; i++) {
        if (!calls[i].active || !calls[i].name[0]) continue;
        char fallback_id[32];
        const char *id = calls[i].id[0] ? calls[i].id : (snprintf(fallback_id, sizeof(fallback_id), "call_%d", i), fallback_id);
        const char *args = calls[i].args_len ? calls[i].args : "{}";
        if (emitted) fputc(',', fp);
        fputs("{\"id\":", fp); json_quote_out(id, fp);
        fputs(",\"type\":\"function\",\"function\":{\"name\":", fp); json_quote_out(calls[i].name, fp);
        fputs(",\"arguments\":", fp); json_quote_out(args, fp);
        fputs("}}", fp);
        emitted++;
    }
    fputs("]},\"calls\":[", fp);
    emitted = 0;
    for (int i = 0; i < n_slots; i++) {
        if (!calls[i].active || !calls[i].name[0]) continue;
        char fallback_id[32];
        const char *id = calls[i].id[0] ? calls[i].id : (snprintf(fallback_id, sizeof(fallback_id), "call_%d", i), fallback_id);
        const char *args = calls[i].args_len ? calls[i].args : "{}";
        if (emitted) fputc(',', fp);
        fputs("{\"id\":", fp); json_quote_out(id, fp);
        fputs(",\"name\":", fp); json_quote_out(calls[i].name, fp);
        fputs(",\"arguments\":", fp); json_quote_out(args, fp);
        fputc('}', fp);
        emitted++;
    }
    fputs("]}\n", fp);
    int ok = !ferror(fp) && emitted > 0;
    fclose(fp);
    return ok ? 0 : -1;
}

static int cmd_sse(int preview, const char *error_file, const char *tool_out) {
    static char line[65536];
    static char answer[16385];
    static char delta_buf[16385];
    static struct tool_call_acc tcalls[MAX_TOOL_CALLS];
    memset(tcalls, 0, sizeof(tcalls));

    xz_json_doc *doc = calloc(1, sizeof(*doc));
    if (!doc) return 1;

    int total = 0, finished = 0, got_sse = 0, saw_tool_calls = 0;

    while (fgets(line, sizeof(line), stdin)) {
        size_t len = strlen(line);
        while (len && (line[len - 1] == '\n' || line[len - 1] == '\r')) line[--len] = 0;
        if (!len) continue;
        const char *payload = NULL;
        if (strncmp(line, "data:", 5) == 0) {
            got_sse = 1;
            payload = line + 5;
            while (*payload == ' ') payload++;
            if (strcmp(payload, "[DONE]") == 0) { finished = 1; break; }
        } else if (!got_sse && line[0] == '{') {
            payload = line;
        } else {
            continue;
        }
        if (!payload || !*payload) continue;
        if (xz_json_parse(doc, payload, strlen(payload)) != 0 || doc->token_count < 1 || doc->tokens[0].type != XZ_JSON_OBJECT)
            continue;
        int err_tok = xz_json_object_get(doc, 0, "error");
        if (err_tok >= 0) {
            char emsg[256] = "";
            if (doc->tokens[err_tok].type == XZ_JSON_OBJECT) {
                (void)xz_json_get_string(doc, err_tok, "message", emsg, sizeof(emsg));
            } else if (doc->tokens[err_tok].type == XZ_JSON_STRING) {
                (void)xz_json_get_string(doc, 0, "error", emsg, sizeof(emsg));
            }
            write_error_file(error_file, emsg[0] ? emsg : "upstream_error");
            free(doc);
            return 2;
        }
        int code = 0;
        int choices = xz_json_object_get(doc, 0, "choices");
        if (choices < 0 && xz_json_get_int(doc, 0, "code", &code) == 0 && code != 0) {
            char emsg[256] = "";
            if (xz_json_get_string(doc, 0, "message", emsg, sizeof(emsg)) != 0)
                (void)xz_json_get_string(doc, 0, "msg", emsg, sizeof(emsg));
            char buf[300];
            snprintf(buf, sizeof(buf), "code=%d %s", code, emsg);
            write_error_file(error_file, buf);
            free(doc);
            return 2;
        }
        if (choices < 0 || doc->tokens[choices].type != XZ_JSON_ARRAY) continue;
        int c0 = doc->tokens[choices].first_child;
        if (c0 < 0 || doc->tokens[c0].type != XZ_JSON_OBJECT) continue;

        int holder = xz_json_object_get(doc, c0, "delta");
        if (holder < 0) holder = xz_json_object_get(doc, c0, "message");
        if (holder >= 0 && doc->tokens[holder].type == XZ_JSON_OBJECT) {
            /* Parse tool_calls if present */
            int tc_arr = xz_json_object_get(doc, holder, "tool_calls");
            if (tc_arr >= 0 && doc->tokens[tc_arr].type == XZ_JSON_ARRAY) {
                int slot_fallback = 0;
                for (int tc = doc->tokens[tc_arr].first_child; tc >= 0; tc = doc->tokens[tc].next_sibling) {
                    if (doc->tokens[tc].type != XZ_JSON_OBJECT) continue;
                    int idx = slot_fallback++;
                    (void)xz_json_get_int(doc, tc, "index", &idx);
                    if (idx < 0 || idx >= MAX_TOOL_CALLS) continue;
                    struct tool_call_acc *acc = &tcalls[idx];
                    acc->active = 1;
                    saw_tool_calls = 1;
                    char id_tmp[128] = "";
                    if (xz_json_get_string(doc, tc, "id", id_tmp, sizeof(id_tmp)) == 0 && id_tmp[0]) {
                        snprintf(acc->id, sizeof(acc->id), "%s", id_tmp);
                    }
                    int fn = xz_json_object_get(doc, tc, "function");
                    if (fn >= 0 && doc->tokens[fn].type == XZ_JSON_OBJECT) {
                        char name_tmp[96] = "";
                        if (xz_json_get_string(doc, fn, "name", name_tmp, sizeof(name_tmp)) == 0 && name_tmp[0]) {
                            size_t cur = strlen(acc->name), add = strlen(name_tmp);
                            if (cur + add < sizeof(acc->name)) memcpy(acc->name + cur, name_tmp, add + 1);
                        }
                        static char arg_chunk[4096];
                        arg_chunk[0] = 0;
                        if (xz_json_get_string(doc, fn, "arguments", arg_chunk, sizeof(arg_chunk)) == 0 && arg_chunk[0]) {
                            size_t add = strlen(arg_chunk);
                            if (acc->args_len + add < sizeof(acc->args)) {
                                memcpy(acc->args + acc->args_len, arg_chunk, add + 1);
                                acc->args_len += add;
                            }
                        }
                    }
                }
            }
            /* Stream text content if no tool calls started */
            if (!saw_tool_calls) {
                delta_buf[0] = 0;
                if (xz_json_get_string(doc, holder, "content", delta_buf, sizeof(delta_buf)) == 0 && delta_buf[0]) {
                    size_t dn = strlen(delta_buf);
                    if (total + (int)dn <= 16384) {
                        memcpy(answer + total, delta_buf, dn + 1);
                        total += (int)dn;
                    }
                    if (!preview) {
                        fputs("{\"delta\":", stdout);
                        json_quote_out(delta_buf, stdout);
                        puts("}");
                        fflush(stdout);
                    }
                }
            }
        }
        char fr[32] = "";
        if (xz_json_get_string(doc, c0, "finish_reason", fr, sizeof(fr)) == 0 && fr[0]) {
            if (strcmp(fr, "tool_calls") == 0) {
                saw_tool_calls = 1;
                finished = 1;
            } else if (strcmp(fr, "stop") == 0 || strcmp(fr, "length") == 0 || strcmp(fr, "content_filter") == 0) {
                finished = 1;
            }
        }
    }
    free(doc);

    if (saw_tool_calls && tool_out && *tool_out) {
        if (write_tool_calls_file(tool_out, tcalls, MAX_TOOL_CALLS) == 0)
            return 3;
        return 1;
    }

    if (!finished && total == 0) return 1;
    if (preview) {
        if (total == 0) return 1;
        size_t cap = (size_t)total;
        if (cap > 1800) {
            cap = 1800;
            while (cap > 0 && (((unsigned char)answer[cap] & 0xC0) == 0x80)) cap--;
            answer[cap] = 0;
        }
        fputs("{\"message\":", stdout);
        json_quote_out(answer, stdout);
        puts("}");
    }
    return ferror(stdout) ? 1 : 0;
}

/* ======================== Tool Call Inspection & History Helpers ======================== */
static int cmd_tool_call_count(const char *path) {
    size_t n = 0;
    char *s = read_all_file(path, 65536, &n);
    if (!s) { puts("0"); return 1; }
    xz_json_doc *doc = calloc(1, sizeof(*doc));
    int cnt = 0;
    if (doc && xz_json_parse(doc, s, n) == 0 && doc->token_count > 0 && doc->tokens[0].type == XZ_JSON_OBJECT) {
        int calls = xz_json_object_get(doc, 0, "calls");
        if (calls >= 0 && doc->tokens[calls].type == XZ_JSON_ARRAY) {
            for (int c = doc->tokens[calls].first_child; c >= 0; c = doc->tokens[c].next_sibling) cnt++;
        }
    }
    free(doc);
    free(s);
    printf("%d\n", cnt);
    return 0;
}

static int cmd_tool_call_get(const char *path, int idx, const char *field) {
    size_t n = 0;
    char *s = read_all_file(path, 65536, &n);
    if (!s) return 1;
    xz_json_doc *doc = calloc(1, sizeof(*doc));
    if (!doc) { free(s); return 1; }
    int rc = 1;
    if (xz_json_parse(doc, s, n) == 0 && doc->token_count > 0 && doc->tokens[0].type == XZ_JSON_OBJECT) {
        int calls = xz_json_object_get(doc, 0, "calls");
        if (calls >= 0 && doc->tokens[calls].type == XZ_JSON_ARRAY) {
            int cur = 0;
            for (int c = doc->tokens[calls].first_child; c >= 0; c = doc->tokens[c].next_sibling, cur++) {
                if (cur != idx) continue;
                static char buf[4096];
                buf[0] = 0;
                if (strcmp(field, "id") == 0 || strcmp(field, "name") == 0) {
                    if (xz_json_get_string(doc, c, field, buf, sizeof(buf)) == 0) {
                        fputs(buf, stdout);
                        rc = 0;
                    }
                } else if (strcmp(field, "args") == 0) {
                    if (xz_json_get_string(doc, c, "arguments", buf, sizeof(buf)) == 0) {
                        fputs(buf, stdout);
                        rc = 0;
                    }
                } else if (strncmp(field, "arg:", 4) == 0) {
                    if (xz_json_get_string(doc, c, "arguments", buf, sizeof(buf)) == 0) {
                        xz_json_doc *adoc = calloc(1, sizeof(*adoc));
                        if (adoc && xz_json_parse(adoc, buf, strlen(buf)) == 0 &&
                            adoc->token_count > 0 && adoc->tokens[0].type == XZ_JSON_OBJECT) {
                            const char *akey = field + 4;
                            int tok = xz_json_object_get(adoc, 0, akey);
                            if (tok >= 0) {
                                static char vbuf[2048];
                                vbuf[0] = 0;
                                if (adoc->tokens[tok].type == XZ_JSON_STRING) {
                                    (void)xz_json_decode_token(adoc, tok, vbuf, sizeof(vbuf));
                                    fputs(vbuf, stdout);
                                    rc = 0;
                                } else if (adoc->tokens[tok].type == XZ_JSON_PRIMITIVE) {
                                    size_t tl = (size_t)(adoc->tokens[tok].end - adoc->tokens[tok].start);
                                    if (tl > 0 && tl < sizeof(vbuf) &&
                                        !(tl == 4 && memcmp(adoc->source + adoc->tokens[tok].start, "null", 4) == 0)) {
                                        fwrite(adoc->source + adoc->tokens[tok].start, 1, tl, stdout);
                                        rc = 0;
                                    }
                                }
                            }
                        }
                        free(adoc);
                    }
                }
                break;
            }
        }
    }
    free(doc);
    free(s);
    return rc;
}

static int cmd_append_tool_turn(const char *hist_path, const char *tcalls_path, const char *res_dir) {
    size_t n = 0;
    char *s = read_all_file(tcalls_path, 65536, &n);
    if (!s) return 1;
    xz_json_doc *doc = calloc(1, sizeof(*doc));
    if (!doc) { free(s); return 1; }
    if (xz_json_parse(doc, s, n) != 0 || doc->token_count < 1 || doc->tokens[0].type != XZ_JSON_OBJECT) {
        free(doc); free(s); return 1;
    }
    int amsg = xz_json_object_get(doc, 0, "assistant_msg");
    int calls = xz_json_object_get(doc, 0, "calls");
    if (amsg < 0 || calls < 0 || doc->tokens[calls].type != XZ_JSON_ARRAY) {
        free(doc); free(s); return 1;
    }
    FILE *hf = fopen(hist_path, "ab");
    if (!hf) { free(doc); free(s); return 1; }
    fwrite(doc->source + doc->tokens[amsg].start, 1,
           (size_t)(doc->tokens[amsg].end - doc->tokens[amsg].start), hf);
    fputc('\n', hf);

    int idx = 0;
    for (int c = doc->tokens[calls].first_child; c >= 0; c = doc->tokens[c].next_sibling, idx++) {
        char id[128] = "";
        (void)xz_json_get_string(doc, c, "id", id, sizeof(id));
        char rpath[320];
        snprintf(rpath, sizeof(rpath), "%s/%d.txt", res_dir, idx);
        size_t rn = 0;
        char *rtext = read_all_file(rpath, 8192, &rn);
        if (!rtext || !*rtext) {
            free(rtext);
            rtext = strdup("操作已执行。");
        }
        /* Trim trailing whitespace */
        size_t rl = strlen(rtext);
        while (rl && (rtext[rl - 1] == '\n' || rtext[rl - 1] == '\r')) rtext[--rl] = 0;
        fputs("{\"role\":\"tool\",\"tool_call_id\":", hf);
        json_quote_out(id, hf);
        fputs(",\"content\":", hf);
        json_quote_out(rtext, hf);
        fputs("}\n", hf);
        free(rtext);
    }
    fclose(hf);
    free(doc);
    free(s);
    return 0;
}

static int cmd_parse_mcp_reply(void) {
    size_t n = 0;
    char *s = read_all_stdin(65536, &n);
    if (!s) {
        printf("1\t0\t未收到工具返回。\n");
        return 0;
    }
    /* Find last JSON object line in case script printed warnings before JSON */
    const char *json_start = NULL;
    for (const char *p = s; *p; ) {
        while (*p == ' ' || *p == '\t' || *p == '\r' || *p == '\n') p++;
        if (*p == '{') json_start = p;
        const char *nl = strchr(p, '\n');
        if (!nl) break;
        p = nl + 1;
    }
    int code = 1, end_dialog = -1;
    static char msg[2048];
    msg[0] = 0;
    if (json_start) {
        xz_json_doc *doc = calloc(1, sizeof(*doc));
        if (doc && xz_json_parse(doc, json_start, strlen(json_start)) == 0 &&
            doc->token_count > 0 && doc->tokens[0].type == XZ_JSON_OBJECT) {
            (void)xz_json_get_int(doc, 0, "code", &code);
            int ed_val = 0;
            if (xz_json_get_int(doc, 0, "end_dialog", &ed_val) == 0) end_dialog = ed_val ? 1 : 0;
            if (xz_json_get_string(doc, 0, "query_message", msg, sizeof(msg)) != 0 || !msg[0]) {
                (void)xz_json_get_string(doc, 0, "message", msg, sizeof(msg));
            }
        }
        free(doc);
    }
    if (!msg[0]) {
        /* Fallback to cleaned raw text if non-JSON */
        size_t o = 0;
        for (const char *p = s; *p && o + 1 < 512; p++) {
            if (*p == '\r' || *p == '\n' || *p == '\t') msg[o++] = ' ';
            else msg[o++] = *p;
        }
        msg[o] = 0;
    } else {
        for (char *p = msg; *p; p++) {
            if (*p == '\r' || *p == '\n' || *p == '\t') *p = ' ';
        }
    }
    free(s);
    printf("%d\t%d\t%s\n", code, end_dialog, msg[0] ? msg : "已执行。");
    return 0;
}

static int cmd_emit_delta(const char *text_path) {
    size_t n = 0;
    char *s = text_path ? read_all_file(text_path, 8192, &n) : read_all_stdin(8192, &n);
    if (!s) return 1;
    while (n && (s[n - 1] == '\n' || s[n - 1] == '\r')) s[--n] = 0;
    if (!n) { free(s); return 1; }
    fputs("{\"delta\":", stdout);
    json_quote_out(s, stdout);
    puts("}");
    free(s);
    return 0;
}

static int cmd_emit_preview(const char *text_path) {
    size_t n = 0;
    char *s = text_path ? read_all_file(text_path, 8192, &n) : read_all_stdin(8192, &n);
    if (!s) return 1;
    while (n && (s[n - 1] == '\n' || s[n - 1] == '\r')) s[--n] = 0;
    if (!n) { free(s); return 1; }
    fputs("{\"message\":", stdout);
    json_quote_out(s, stdout);
    puts("}");
    free(s);
    return 0;
}

static int cmd_quota_summary(void) {
    size_t n = 0;
    char *s = read_all_stdin(131072, &n);
    if (!s) return 1;
    xz_json_doc *doc = calloc(1, sizeof(*doc));
    if (!doc) { free(s); return 1; }
    if (xz_json_parse(doc, s, n) != 0 || doc->token_count < 1 || doc->tokens[0].type != XZ_JSON_OBJECT) {
        free(doc); free(s); return 1;
    }
    int code = -1;
    if (xz_json_get_int(doc, 0, "code", &code) != 0 || code != 0) { free(doc); free(s); return 1; }
    int data = xz_json_object_get(doc, 0, "data");
    if (data < 0 || doc->tokens[data].type != XZ_JSON_OBJECT) { free(doc); free(s); return 1; }
    int limit = 0, used = 0, abnormal = 0, level = 0;
    char level_name[64] = "";
    (void)xz_json_get_int(doc, data, "creditAmount", &limit);
    (void)xz_json_get_int(doc, data, "usedAmount", &used);
    (void)xz_json_get_int(doc, data, "abnormal", &abnormal);
    (void)xz_json_get_int(doc, data, "level", &level);
    (void)xz_json_get_string(doc, data, "levelName", level_name, sizeof(level_name));
    free(doc);
    free(s);

    const char *plan = level_name[0] ? level_name :
                       (level == 5000 ? "入门版" : level == 10000 ? "标准版" :
                        level == 20000 ? "专业版" : level == 30000 ? "旗舰版" : "超级小爱");
    int rem = limit > used ? limit - used : 0;
    if (abnormal == 1) {
        printf("超级小爱账号被标记异常，可能暂时无法对话（套餐：%s，已用 %d / %d 点）。\n", plan, used, limit);
    } else if (limit > 0 && rem == 0) {
        printf("超级小爱登录有效，但点数已用尽（套餐：%s，已用 %d / %d 点）。\n", plan, used, limit);
    } else if (limit > 0) {
        printf("超级小爱登录有效（套餐：%s，已用 %d / %d 点，剩余 %d 点）。\n", plan, used, limit, rem);
    } else {
        printf("超级小爱登录有效（套餐：%s）。\n", plan);
    }
    return 0;
}

int main(int argc, char **argv) {
    if (argc < 2) return 2;
    if (strcmp(argv[1], "--md5-upper") == 0) return cmd_md5_upper();
    if (strcmp(argv[1], "--sha1-b64") == 0) return cmd_sha1_b64();
    if (strcmp(argv[1], "--urlencode") == 0) return cmd_urlencode();
    if (strcmp(argv[1], "--strip-json") == 0) return cmd_strip_json();
    if (strcmp(argv[1], "--raw-int") == 0 && argc == 3) return cmd_raw_int(argv[2]);
    if (strcmp(argv[1], "--first-2fa-option") == 0) return cmd_first_2fa_option();
    if (strcmp(argv[1], "--extract-cookie") == 0 && argc == 3) return cmd_extract_cookie(argv[2]);
    if (strcmp(argv[1], "--extract-location") == 0) return cmd_extract_location();
    if (strcmp(argv[1], "--build-tools-json") == 0) return cmd_build_tools_json();
    if (strcmp(argv[1], "--resolve-mcp-tool") == 0 && argc == 3) return cmd_resolve_mcp_tool(argv[2]);
    if (strcmp(argv[1], "--build-chat") == 0 && argc >= 3) return cmd_build_chat(argc, argv);
    if (strcmp(argv[1], "--stream") == 0 || strcmp(argv[1], "--preview") == 0) {
        const char *ef = NULL, *tout = NULL;
        for (int i = 2; i < argc; i++) {
            if (strcmp(argv[i], "--error-file") == 0 && i + 1 < argc) ef = argv[++i];
            else if (strcmp(argv[i], "--tool-out") == 0 && i + 1 < argc) tout = argv[++i];
        }
        return cmd_sse(strcmp(argv[1], "--preview") == 0, ef, tout);
    }
    if (strcmp(argv[1], "--tool-call-count") == 0 && argc == 3) return cmd_tool_call_count(argv[2]);
    if (strcmp(argv[1], "--tool-call-get") == 0 && argc == 5) return cmd_tool_call_get(argv[2], atoi(argv[3]), argv[4]);
    if (strcmp(argv[1], "--append-tool-turn") == 0 && argc == 5) return cmd_append_tool_turn(argv[2], argv[3], argv[4]);
    if (strcmp(argv[1], "--parse-mcp-reply") == 0) return cmd_parse_mcp_reply();
    if (strcmp(argv[1], "--emit-delta") == 0) return cmd_emit_delta(argc >= 3 ? argv[2] : NULL);
    if (strcmp(argv[1], "--emit-preview") == 0) return cmd_emit_preview(argc >= 3 ? argv[2] : NULL);
    if (strcmp(argv[1], "--quota-summary") == 0) return cmd_quota_summary();
    return 2;
}
