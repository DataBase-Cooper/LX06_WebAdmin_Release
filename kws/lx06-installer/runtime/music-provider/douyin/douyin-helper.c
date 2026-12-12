/*
 * douyin-helper - self-contained C helper for LX06 Douyin music lane:
 *   1. sign [--ua UA] <query>            : a_bogus signer (SM3+RC4+custom base64)
 *   2. urlencode <text>                  : RFC3986 percent-encoder
 *   3. parse-search <mode> <title> <singer> <cache_dir>
 *                                        : parses Douyin search JSON on stdin,
 *                                          emits 7-col TSV candidates & saves stream URLs
 *   4. parse-detail <cache_dir>          : refreshes stream URL from aweme/detail JSON
 */
#define _GNU_SOURCE
#include <ctype.h>
#include <dirent.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../song-language.h"
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

/* ============================== SM3 ============================== */

typedef struct {
    uint32_t reg[8];
    uint8_t chunk[64];
    int chunk_len;
    uint64_t size;
} Sm3;

static uint32_t rotl32(uint32_t x, int n) {
    n &= 31;
    return (uint32_t)((x << n) | (x >> ((32 - n) & 31)));
}

static uint32_t sm3_t(int j) { return j < 16 ? 0x79cc4519u : 0x7a879d8au; }
static uint32_t sm3_ff(int j, uint32_t x, uint32_t y, uint32_t z) {
    return j < 16 ? (x ^ y ^ z) : ((x & y) | (x & z) | (y & z));
}
static uint32_t sm3_gg(int j, uint32_t x, uint32_t y, uint32_t z) {
    return j < 16 ? (x ^ y ^ z) : ((x & y) | (~x & z));
}

static void sm3_reset(Sm3 *s) {
    s->reg[0] = 0x7380166fu; s->reg[1] = 0x4914b2b9u;
    s->reg[2] = 0x172442d7u; s->reg[3] = 0xda8a0600u;
    s->reg[4] = 0xa96f30bcu; s->reg[5] = 0x163138aau;
    s->reg[6] = 0xe38dee4du; s->reg[7] = 0xb0fb0e4eu;
    s->chunk_len = 0;
    s->size = 0;
}

static void sm3_str_bytes(const char *s, int s_len, uint8_t **out, int *out_len) {
    uint8_t *buf = malloc((size_t)(s_len > 0 ? s_len * 2 : 1));
    int n = 0;
    for (int i = 0; i < s_len; i++) {
        unsigned v = (unsigned char)s[i];
        int start = n;
        do {
            buf[n++] = (uint8_t)(v & 0xFF);
            v >>= 8;
        } while (v);
        for (int a = start, b = n - 1; a < b; a++, b--) {
            uint8_t t = buf[a]; buf[a] = buf[b]; buf[b] = t;
        }
    }
    *out = buf;
    *out_len = n;
}

static void sm3_compress(Sm3 *s, const uint8_t *m) {
    uint32_t w[132], r[8];
    for (int i = 0; i < 16; i++) {
        w[i] = ((uint32_t)m[i * 4] << 24) | ((uint32_t)m[i * 4 + 1] << 16) |
               ((uint32_t)m[i * 4 + 2] << 8) | (uint32_t)m[i * 4 + 3];
    }
    for (int j = 16; j < 68; j++) {
        uint32_t x = w[j - 16] ^ w[j - 9] ^ rotl32(w[j - 3], 15);
        x ^= rotl32(x, 15) ^ rotl32(x, 23);
        w[j] = x ^ rotl32(w[j - 13], 7) ^ w[j - 6];
    }
    for (int j = 0; j < 64; j++) w[j + 68] = w[j] ^ w[j + 4];
    memcpy(r, s->reg, sizeof(r));
    for (int j = 0; j < 64; j++) {
        uint32_t ss1 = rotl32(rotl32(r[0], 12) + r[4] + rotl32(sm3_t(j), j), 7);
        uint32_t ss2 = ss1 ^ rotl32(r[0], 12);
        uint32_t tt1 = sm3_ff(j, r[0], r[1], r[2]) + r[3] + ss2 + w[j + 68];
        uint32_t tt2 = sm3_gg(j, r[4], r[5], r[6]) + r[7] + ss1 + w[j];
        r[3] = r[2];
        r[2] = rotl32(r[1], 9);
        r[1] = r[0];
        r[0] = tt1;
        r[7] = r[6];
        r[6] = rotl32(r[5], 19);
        r[5] = r[4];
        r[4] = tt2 ^ rotl32(tt2, 9) ^ rotl32(tt2, 17);
    }
    for (int i = 0; i < 8; i++) s->reg[i] ^= r[i];
}

static void sm3_write(Sm3 *s, const uint8_t *m, int len) {
    s->size += (uint64_t)len;
    int i = 64 - s->chunk_len;
    if (len < i) {
        memcpy(s->chunk + s->chunk_len, m, (size_t)len);
        s->chunk_len += len;
        return;
    }
    memcpy(s->chunk + s->chunk_len, m, (size_t)i);
    s->chunk_len = 64;
    int off = i;
    while (s->chunk_len >= 64) {
        sm3_compress(s, s->chunk);
        if (off < len) {
            int take = len - off;
            if (take > 64) take = 64;
            memcpy(s->chunk, m + off, (size_t)take);
            s->chunk_len = take;
        } else {
            s->chunk_len = 0;
        }
        off += 64;
    }
}

static void sm3_fill(Sm3 *s) {
    uint64_t l = s->size * 8;
    s->chunk[s->chunk_len++] = 0x80;
    int len = s->chunk_len % 64;
    if (64 - len < 8) len -= 64;
    for (; len < 56; len++) s->chunk[len] = 0x00;
    s->chunk_len = len;
    for (int i = 0; i < 4; i++) {
        uint64_t hi = l / 0x100000000ull;
        s->chunk[s->chunk_len++] = (uint8_t)((hi >> ((3 - i) * 8)) & 0xff);
    }
    for (int i = 0; i < 4; i++) {
        s->chunk[s->chunk_len++] = (uint8_t)((l >> ((3 - i) * 8)) & 0xff);
    }
}

static void sm3_sum(Sm3 *s, uint8_t digest[32]) {
    sm3_fill(s);
    for (int i = 0; i < s->chunk_len; i += 64) sm3_compress(s, s->chunk + i);
    for (int i = 0; i < 8; i++) {
        uint32_t h = s->reg[i];
        digest[i * 4 + 3] = (uint8_t)(h & 0xff); h >>= 8;
        digest[i * 4 + 2] = (uint8_t)(h & 0xff); h >>= 8;
        digest[i * 4 + 1] = (uint8_t)(h & 0xff); h >>= 8;
        digest[i * 4] = (uint8_t)(h & 0xff);
    }
    sm3_reset(s);
}

static void sm3_digest_bytes(const char *msg, int msg_len, uint8_t digest[32]) {
    Sm3 s;
    uint8_t *bytes = NULL; int blen = 0;
    sm3_reset(&s);
    sm3_str_bytes(msg, msg_len, &bytes, &blen);
    sm3_write(&s, bytes, blen);
    free(bytes);
    sm3_sum(&s, digest);
}

static void sm3_digest_twice(const char *msg, int msg_len, uint8_t digest[32]) {
    uint8_t first[32];
    Sm3 s;
    uint8_t *bytes = NULL; int blen = 0;
    sm3_reset(&s);
    sm3_str_bytes(msg, msg_len, &bytes, &blen);
    sm3_write(&s, bytes, blen);
    free(bytes);
    sm3_sum(&s, first);
    sm3_reset(&s);
    sm3_write(&s, first, 32);
    sm3_sum(&s, digest);
}

/* =========================== RC4 & Base64 =========================== */

static void dy_rc4(const char *key, int key_len, const char *text, int text_len,
                   char *out, int *out_len) {
    unsigned char S[256], K[256];
    for (int i = 0; i < 256; i++) {
        S[i] = (unsigned char)(255 - i);
        K[i] = (unsigned char)key[i % key_len];
    }
    int j = 0;
    for (int i = 0; i < 256; i++) {
        j = (j * S[i] + j + K[i]) % 256;
        unsigned char t = S[i]; S[i] = S[j]; S[j] = t;
    }
    int ii = 0, k = 0;
    for (int n = 0; n < text_len; n++) {
        ii = (ii + 1) % 256;
        k = (k + S[ii]) % 256;
        unsigned char t = S[ii]; S[ii] = S[k]; S[k] = t;
        unsigned char rnd = S[(S[ii] + S[k]) % 256];
        out[n] = (char)((unsigned char)text[n] ^ rnd);
    }
    out[text_len] = 0;
    *out_len = text_len;
}

static const char *LETTER_S3 = "ckdp1h4ZKsUB80/Mfvw36XIgR25+WQAlEi7NLboqYTOPuzmFjJnryx9HVGDaStCe";
static const char *LETTER_S4 = "Dkdpgh2ZmsQB80/MfvV36XI1R45-WUAlEixNLwoqYTOPuzKFjJnry79HbGcaStCe";

static void dy_base64(const char *ucode, int len, const char *table, char *out, int *out_len) {
    int o = 0;
    for (int i = 0; i < len; ) {
        unsigned c1 = (unsigned char)ucode[i++];
        int has2 = (i < len), has3 = (i + 1 < len);
        unsigned c2 = 0, c3 = 0;
        if (has2) c2 = (unsigned char)ucode[i++];
        if (has3) c3 = (unsigned char)ucode[i++];
        unsigned c = (c1 << 16) | (c2 << 8) | c3;
        out[o++] = table[(c >> 18) & 63u];
        out[o++] = table[(c >> 12) & 63u];
        out[o++] = has2 ? table[(c >> 6) & 63u] : '=';
        out[o++] = has3 ? table[c & 63u] : '=';
    }
    out[o] = 0;
    *out_len = o;
}

static int use_seed = 0, seed_val = 0, rng_init = 0;

static int draw255(void) {
    if (use_seed) {
        int v = seed_val % 256;
        seed_val = (seed_val * 1103515245 + 12345) & 0x7fffffff;
        return v;
    }
    if (!rng_init) {
        srand((unsigned)time(NULL) ^ (unsigned)getpid());
        rng_init = 1;
    }
    return rand() & 255;
}

static void js_random(int in0, int in1, int has_flag, int flag, int out[4]) {
    int r1 = draw255(), r2 = draw255();
    if (has_flag) {
        if (flag == 1) {
            r2 = 0;
        } else if (flag == 2) {
            if (!rng_init) { srand((unsigned)time(NULL) ^ (unsigned)getpid()); rng_init = 1; }
            r1 = (int)(((double)rand() / ((double)RAND_MAX + 1.0)) * 240.0);
            if (r1 > 109) r1 = r1 + (r1 % 2) + 1;
            r2 = 178;
        }
    }
    out[0] = (r1 & 170) | (in0 & 85);
    out[1] = (r1 & 85) | (in0 & 170);
    out[2] = (r2 & 170) | (in1 & 85);
    out[3] = (r2 & 85) | (in1 & 170);
}

#define AB_MAX_URI 4096
#define AB_MAX_OUT 4096
static const char *DEFAULT_UA =
    "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
    "(KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36";

static void make_abogus(const char *uri, const char *ua, long long ts_ms, char *out, int *out_len) {
    const char *DY_SALT = "dhzx";
    int aid = 6383, pageId = 7571;
    long long enterPageTs = ts_ms ? ts_ms : (long long)time(NULL) * 1000LL;
    long long ink = enterPageTs - 1;
    char uri_salt[AB_MAX_URI + 8];
    size_t ulen = strlen(uri);
    snprintf(uri_salt, sizeof(uri_salt), "%s%s", uri,
             (ulen >= 4 && strcmp(uri + ulen - 4, DY_SALT) == 0) ? "" : DY_SALT);

    uint8_t urlSm3[32], haltSm3[32], uaeSm3[32];
    sm3_digest_twice(uri_salt, (int)strlen(uri_salt), urlSm3);
    sm3_digest_twice(DY_SALT, 4, haltSm3);

    const char ua_key[3] = { 0x00, 0x01, 0x0e };
    char uaCrypt[512], uaEncode[1024];
    int uaCryptLen = 0, uaEncodeLen = 0;
    dy_rc4(ua_key, 3, ua, (int)strlen(ua), uaCrypt, &uaCryptLen);
    dy_base64(uaCrypt, uaCryptLen, LETTER_S3, uaEncode, &uaEncodeLen);
    sm3_digest_bytes(uaEncode, uaEncodeLen, uaeSm3);

    int U25[5] = {1, 0, 1, 0, 0};
    int R86A[4], R86B[4], U86[8];
    js_random(U25[0], U25[1], 0, 0, R86A);
    js_random(U25[0], U25[1], 1, 2, R86B);
    memcpy(U86, R86A, 4 * sizeof(int));
    memcpy(U86 + 4, R86B, 4 * sizeof(int));

    long long utc = 1721836800000LL, now = enterPageTs;
    int U26 = (int)((double)(now - utc) / 1000.0 / 60.0 / 60.0 / 24.0 / 14.0);
    int U16 = 1, U17 = 14, U24 = 41, U27 = 6, U12 = 3;
    int U28 = (int)((now - enterPageTs + 3) & 255);
    int U29 = (int)(now & 255), U30 = (int)((now >> 8) & 255), U31 = (int)((now >> 16) & 255), U32 = (int)((now >> 24) & 255);
    int U33 = (int)((now / 256 / 256 / 256 / 256) & 255);
    int U34 = (int)((now / 256 / 256 / 256 / 256 / 256) & 255);
    int U35 = (U16 % 256) & 255, U36 = (U16 / 256) & 255;
    int U37[5] = {0, 0, 0, 0, 129};
    int U38 = U37[4] & 255, U39 = (U37[4] >> 8) & 255;
    int U40 = U37[0], U41 = U37[1], U42 = U37[2], U43 = U37[3];
    int U44 = U17 & 255, U45 = (U17 >> 8) & 255, U46 = (U17 >> 16) & 255, U47 = (U17 >> 24) & 255;
    int U48 = urlSm3[9], U49 = urlSm3[18], U51 = urlSm3[3];
    int U52 = haltSm3[10], U53 = haltSm3[19], U55 = haltSm3[4];
    int U56 = uaeSm3[11], U57 = uaeSm3[21], U59 = uaeSm3[5];
    int U60 = (int)(ink & 255), U61 = (int)((ink >> 8) & 255), U62 = (int)((ink >> 16) & 255), U63 = (int)((ink >> 24) & 255);
    int U64 = (int)((ink / 256 / 256 / 256) & 255), U65 = (int)((ink / 256 / 256 / 256 / 256) & 255);
    int U66 = U12;
    int U67 = pageId & 255, U68 = (pageId >> 8) & 255, U69 = (pageId >> 16) & 255, U70 = (pageId >> 24) & 255;
    int U71 = aid & 255, U72 = (aid >> 8) & 255, U73 = (aid >> 16) & 255, U74 = (aid >> 24) & 255;

    const char *U76 = "2048|960|2554|1386|2560|1392|0|0|Win32";
    int U78 = (int)strlen(U76), U79 = U78 & 255, U80 = (U78 >> 8) & 255;
    char U81buf[8];
    snprintf(U81buf, sizeof(U81buf), "%d,", (int)((now + 3) & 255));
    int U83 = (int)strlen(U81buf), U84 = U83 & 255, U85 = (U83 >> 8) & 255;

    int U87 = 0;
    for (int i = 0; i < 8; i++) U87 ^= U86[i];
    U87 ^= U24 ^ U26 ^ U27 ^ U28 ^ U29 ^ U30 ^ U31 ^ U32 ^ U33 ^ U34;
    U87 ^= U35 ^ U36 ^ U38 ^ U39 ^ U40 ^ U41 ^ U42 ^ U43 ^ U44 ^ U45;
    U87 ^= U46 ^ U47 ^ U48 ^ U49 ^ U51 ^ U52 ^ U53 ^ U55 ^ U56 ^ U57;
    U87 ^= U59 ^ U60 ^ U61 ^ U62 ^ U63 ^ U64 ^ U65 ^ U66 ^ U67 ^ U68;
    U87 ^= U69 ^ U70 ^ U71 ^ U72 ^ U73 ^ U74 ^ U79 ^ U80 ^ U84 ^ U85;

    int tlist[51] = {
        U34, U44, U56, U61, U73, U29, U70, U45, U35, U49,
        U38, U66, U51, U68, U28, U48, U64, U47, U30, U71,
        U26, U55, U31, U69, U59, U40, U62, U63, U27, U72,
        U41, U74, U57, U52, U42, U39, U33, U67, U53, U43,
        U65, U46, U36, U24, U60, U32, U79, U80, U84, U85, 0
    };
    int *U88 = malloc((size_t)(51 + U78 + U83 + 1) * sizeof(int));
    int n88 = 0;
    for (int i = 0; i < 51; i++) U88[n88++] = tlist[i];
    for (int i = 0; i < U78; i++) U88[n88++] = (unsigned char)U76[i];
    for (int i = 0; i < U83; i++) U88[n88++] = (unsigned char)U81buf[i];
    U88[n88++] = U87;

    int R89[4];
    js_random(3, 82, 1, 1, R89);
    char U89[4];
    for (int i = 0; i < 4; i++) U89[i] = (char)R89[i];

    int *U90 = malloc((size_t)((n88 / 3) * 4 + 8) * sizeof(int));
    int n90 = 0;
    for (int i = 0; i < n88; i += 3) {
        if (i + 2 < n88) {
            int x = draw255();
            U90[n90++] = (x & 145) | (U88[i] & 110);
            U90[n90++] = (x & 66)  | (U88[i + 1] & 189);
            U90[n90++] = (x & 44)  | (U88[i + 2] & 211);
            U90[n90++] = (U88[i] & 145) | (U88[i + 1] & 66) | (U88[i + 2] & 44);
        } else {
            U90[n90++] = U88[i];
            if (i + 1 < n88) U90[n90++] = U88[i + 1];
        }
    }

    int ncode_len = 8 + n90;
    char *ncode = malloc((size_t)ncode_len + 1);
    for (int i = 0; i < 8; i++) ncode[i] = (char)U86[i];
    for (int i = 0; i < n90; i++) ncode[8 + i] = (char)U90[i];
    ncode[ncode_len] = 0;

    char nkey[1] = { (char)211 };
    char *U91 = malloc((size_t)ncode_len + 1);
    int U91Len = 0;
    dy_rc4(nkey, 1, ncode, ncode_len, U91, &U91Len);

    char *U92 = malloc((size_t)(4 + U91Len + 1));
    memcpy(U92, U89, 4);
    memcpy(U92 + 4, U91, (size_t)U91Len);
    U92[4 + U91Len] = 0;
    dy_base64(U92, 4 + U91Len, LETTER_S4, out, out_len);

    free(U88); free(U90); free(ncode); free(U91); free(U92);
}

/* =========================== URL Encode =========================== */

static int cmd_urlencode(const char *s) {
    static const char hex[] = "0123456789ABCDEF";
    for (const unsigned char *p = (const unsigned char *)s; *p; p++) {
        if ((*p >= 'A' && *p <= 'Z') || (*p >= 'a' && *p <= 'z') ||
            (*p >= '0' && *p <= '9') || *p == '-' || *p == '_' || *p == '.' || *p == '~') {
            putchar(*p);
        } else {
            putchar('%');
            putchar(hex[*p >> 4]);
            putchar(hex[*p & 15]);
        }
    }
    putchar('\n');
    return 0;
}

/* ================= Streaming Recursive-Descent JSON ================= */

typedef struct {
    const char *s;
    size_t n;
    size_t p;
} JScan;

static void j_ws(JScan *j) {
    while (j->p < j->n && (j->s[j->p] == ' ' || j->s[j->p] == '\t' ||
           j->s[j->p] == '\r' || j->s[j->p] == '\n')) j->p++;
}

static int hex_val(char c) {
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    if (c >= 'A' && c <= 'F') return c - 'A' + 10;
    return -1;
}

static void put_utf8(uint32_t cp, char *out, size_t cap, size_t *len) {
    if (cp < 0x80) {
        if (*len + 1 < cap) out[(*len)++] = (char)cp;
    } else if (cp < 0x800) {
        if (*len + 2 < cap) {
            out[(*len)++] = (char)(0xC0 | (cp >> 6));
            out[(*len)++] = (char)(0x80 | (cp & 0x3F));
        }
    } else if (cp < 0x10000) {
        if (*len + 3 < cap) {
            out[(*len)++] = (char)(0xE0 | (cp >> 12));
            out[(*len)++] = (char)(0x80 | ((cp >> 6) & 0x3F));
            out[(*len)++] = (char)(0x80 | (cp & 0x3F));
        }
    } else if (cp < 0x110000) {
        if (*len + 4 < cap) {
            out[(*len)++] = (char)(0xF0 | (cp >> 18));
            out[(*len)++] = (char)(0x80 | ((cp >> 12) & 0x3F));
            out[(*len)++] = (char)(0x80 | ((cp >> 6) & 0x3F));
            out[(*len)++] = (char)(0x80 | (cp & 0x3F));
        }
    }
}

static int j_read_string(JScan *j, char *out, size_t cap) {
    j_ws(j);
    if (j->p >= j->n || j->s[j->p] != '"') return 0;
    j->p++;
    size_t len = 0;
    while (j->p < j->n) {
        char c = j->s[j->p++];
        if (c == '"') {
            if (out && cap) out[len] = 0;
            return 1;
        }
        if (c == '\\') {
            if (j->p >= j->n) return 0;
            char e = j->s[j->p++];
            if (e == 'u') {
                if (j->p + 4 > j->n) return 0;
                int a = hex_val(j->s[j->p]), b = hex_val(j->s[j->p+1]),
                    d = hex_val(j->s[j->p+2]), f = hex_val(j->s[j->p+3]);
                if (a < 0 || b < 0 || d < 0 || f < 0) return 0;
                uint32_t cp = (uint32_t)((a << 12) | (b << 8) | (d << 4) | f);
                j->p += 4;
                if (cp >= 0xD800 && cp <= 0xDBFF && j->p + 6 <= j->n &&
                    j->s[j->p] == '\\' && j->s[j->p+1] == 'u') {
                    int a2 = hex_val(j->s[j->p+2]), b2 = hex_val(j->s[j->p+3]),
                        d2 = hex_val(j->s[j->p+4]), f2 = hex_val(j->s[j->p+5]);
                    if (a2 >= 0 && b2 >= 0 && d2 >= 0 && f2 >= 0) {
                        uint32_t lo = (uint32_t)((a2 << 12) | (b2 << 8) | (d2 << 4) | f2);
                        if (lo >= 0xDC00 && lo <= 0xDFFF) {
                            cp = 0x10000u + (((cp - 0xD800u) << 10) | (lo - 0xDC00u));
                            j->p += 6;
                        }
                    }
                }
                if (out && cap) put_utf8(cp, out, cap, &len);
            } else {
                char mapped = e;
                if (e == 'n') mapped = ' ';
                else if (e == 'r') mapped = ' ';
                else if (e == 't') mapped = ' ';
                if (out && len + 1 < cap) out[len++] = mapped;
            }
        } else {
            if (out && len + 1 < cap) out[len++] = c;
        }
    }
    return 0;
}

static int j_read_int64(JScan *j, int64_t *val) {
    j_ws(j);
    if (j->p >= j->n) return 0;
    if (j->s[j->p] == '"') {
        char buf[32];
        if (!j_read_string(j, buf, sizeof(buf))) return 0;
        if (!buf[0]) return 0;
        char *end = NULL;
        *val = strtoll(buf, &end, 10);
        return end && *end == 0;
    }
    size_t start = j->p;
    if (j->s[j->p] == '-') j->p++;
    if (j->p >= j->n || !isdigit((unsigned char)j->s[j->p])) return 0;
    while (j->p < j->n && (isdigit((unsigned char)j->s[j->p]) || j->s[j->p] == '.' ||
           j->s[j->p] == 'e' || j->s[j->p] == 'E' || j->s[j->p] == '+' || j->s[j->p] == '-')) j->p++;
    char buf[48];
    size_t len = j->p - start;
    if (len >= sizeof(buf)) len = sizeof(buf) - 1;
    memcpy(buf, j->s + start, len);
    buf[len] = 0;
    *val = (int64_t)strtod(buf, NULL);
    return 1;
}

static int j_skip(JScan *j, int depth) {
    if (depth > 64) return 0;
    j_ws(j);
    if (j->p >= j->n) return 0;
    char c = j->s[j->p];
    if (c == '"') return j_read_string(j, NULL, 0);
    if (c == '{') {
        j->p++;
        j_ws(j);
        if (j->p < j->n && j->s[j->p] == '}') { j->p++; return 1; }
        for (;;) {
            if (!j_read_string(j, NULL, 0)) return 0;
            j_ws(j);
            if (j->p >= j->n || j->s[j->p] != ':') return 0;
            j->p++;
            if (!j_skip(j, depth + 1)) return 0;
            j_ws(j);
            if (j->p >= j->n) return 0;
            if (j->s[j->p] == ',') { j->p++; continue; }
            if (j->s[j->p] == '}') { j->p++; return 1; }
            return 0;
        }
    }
    if (c == '[') {
        j->p++;
        j_ws(j);
        if (j->p < j->n && j->s[j->p] == ']') { j->p++; return 1; }
        for (;;) {
            if (!j_skip(j, depth + 1)) return 0;
            j_ws(j);
            if (j->p >= j->n) return 0;
            if (j->s[j->p] == ',') { j->p++; continue; }
            if (j->s[j->p] == ']') { j->p++; return 1; }
            return 0;
        }
    }
    while (j->p < j->n && j->s[j->p] != ',' && j->s[j->p] != '}' &&
           j->s[j->p] != ']' && !isspace((unsigned char)j->s[j->p])) j->p++;
    return 1;
}

/* ====================== Douyin Search Extraction ====================== */

static int allowed_douyin_url(const char *url) {
    if (!url || strncmp(url, "https://", 8) != 0) return 0;
    const char *host = url + 8;
    const char *slash = strchr(host, '/');
    if (!slash || slash == host) return 0;
    size_t hlen = (size_t)(slash - host);
    if (hlen >= 128) return 0;
    char h[128];
    for (size_t i = 0; i < hlen; i++) {
        char c = host[i];
        if (!isalnum((unsigned char)c) && c != '.' && c != '-') return 0;
        h[i] = (char)tolower((unsigned char)c);
    }
    h[hlen] = 0;
    for (const char *p = url; *p; p++) {
        if ((unsigned char)*p <= 0x20 || (unsigned char)*p >= 0x7f || *p == '"' || *p == '\'' || *p == '\\')
            return 0;
    }
    static const char *const suffixes[] = {
        ".douyinvod.com", ".douyinstatic.com", ".bytecdn.cn",
        ".snssdk.com", ".zjcdn.com", ".bytegecko.com", ".pstatp.com", ".amemv.com"
    };
    for (size_t i = 0; i < sizeof(suffixes) / sizeof(suffixes[0]); i++) {
        size_t sl = strlen(suffixes[i]);
        if (hlen > sl && strcmp(h + hlen - sl, suffixes[i]) == 0) return 1;
    }
    return 0;
}

static int is_digits(const char *s) {
    if (!s || !*s) return 0;
    for (; *s; s++) if (!isdigit((unsigned char)*s)) return 0;
    return 1;
}

typedef struct {
    char aweme_id[40];
    char desc[256];
    char author[96];
    char music_id[40];
    char music_title[160];
    char music_author[96];
    int64_t video_dur_ms;
    int64_t music_dur_ms;
    int64_t aac_bitrate;
    char aac_urls[3][1024];
    int aac_url_count;
    char mp3_url[512];
    int score;
    int unlabelled;
} DyItem;

static void add_cand_url(char urls[3][1024], int *cnt, const char *u) {
    if (!allowed_douyin_url(u) || *cnt >= 3) return;
    for (int i = 0; i < *cnt; i++) {
        if (strcmp(urls[i], u) == 0) return;
    }
    snprintf(urls[*cnt], 1024, "%s", u);
    (*cnt)++;
}

static void clean_field(char *s) {
    for (; *s; s++) {
        if (*s == '\t' || *s == '\r' || *s == '\n') *s = ' ';
    }
}

static void trim_utf8(char *s) {
    size_t n = strlen(s);
    while (n > 0 && (((unsigned char)s[n - 1] & 0xC0) == 0x80)) n--;
    if (n > 0) {
        unsigned char lead = (unsigned char)s[n - 1];
        size_t need = (lead < 0x80) ? 1 : (lead >= 0xF0) ? 4 : (lead >= 0xE0) ? 3 : (lead >= 0xC0) ? 2 : 1;
        size_t have = strlen(s) - (n - 1);
        if (have < need) s[n - 1] = 0;
    }
}

static void pick_url_from_array(JScan *j, char *dst, size_t cap, int prefer_mp3) {
    j_ws(j);
    if (j->p >= j->n || j->s[j->p] != '[') { j_skip(j, 0); return; }
    j->p++;
    j_ws(j);
    if (j->p < j->n && j->s[j->p] == ']') { j->p++; return; }
    for (;;) {
        char u[1024] = "";
        j_ws(j);
        if (j->p < j->n && j->s[j->p] == '"') {
            j_read_string(j, u, sizeof(u));
            if (!dst[0] && allowed_douyin_url(u)) {
                if (!prefer_mp3 || strstr(u, "ies-music") || strstr(u, ".mp3")) {
                    snprintf(dst, cap, "%s", u);
                }
            }
        } else {
            j_skip(j, 1);
        }
        j_ws(j);
        if (j->p >= j->n) return;
        if (j->s[j->p] == ',') { j->p++; continue; }
        if (j->s[j->p] == ']') { j->p++; return; }
        return;
    }
}

static void pick_urls_from_array(JScan *j, char urls[3][1024], int *cnt) {
    j_ws(j);
    if (j->p >= j->n || j->s[j->p] != '[') { j_skip(j, 0); return; }
    j->p++;
    j_ws(j);
    if (j->p < j->n && j->s[j->p] == ']') { j->p++; return; }
    for (;;) {
        char u[1024] = "";
        j_ws(j);
        if (j->p < j->n && j->s[j->p] == '"') {
            j_read_string(j, u, sizeof(u));
            add_cand_url(urls, cnt, u);
        } else {
            j_skip(j, 1);
        }
        j_ws(j);
        if (j->p >= j->n) return;
        if (j->s[j->p] == ',') { j->p++; continue; }
        if (j->s[j->p] == ']') { j->p++; return; }
        return;
    }
}

static void parse_audio_meta(JScan *j, DyItem *it) {
    j_ws(j);
    if (j->p >= j->n || j->s[j->p] != '{') { j_skip(j, 0); return; }
    j->p++;
    j_ws(j);
    if (j->p < j->n && j->s[j->p] == '}') { j->p++; return; }
    char cand_urls[3][1024];
    int cand_cnt = 0;
    int64_t cand_br = 0;
    for (;;) {
        char k[64] = "";
        if (!j_read_string(j, k, sizeof(k))) return;
        j_ws(j); if (j->p >= j->n || j->s[j->p] != ':') return; j->p++;
        if (strcmp(k, "bitrate") == 0) {
            j_read_int64(j, &cand_br);
        } else if (strcmp(k, "url_list") == 0) {
            j_ws(j);
            if (j->p < j->n && j->s[j->p] == '{') {
                j->p++;
                j_ws(j);
                if (j->p < j->n && j->s[j->p] == '}') { j->p++; }
                else {
                    for (;;) {
                        char uk[48] = "";
                        if (!j_read_string(j, uk, sizeof(uk))) return;
                        j_ws(j); if (j->p >= j->n || j->s[j->p] != ':') return; j->p++;
                        if (strcmp(uk, "main_url") == 0 || strcmp(uk, "backup_url") == 0 || strcmp(uk, "fallback_url") == 0) {
                            char u[1024] = "";
                            j_ws(j);
                            if (j->p < j->n && j->s[j->p] == '"') {
                                j_read_string(j, u, sizeof(u));
                                add_cand_url(cand_urls, &cand_cnt, u);
                            } else {
                                j_skip(j, 1);
                            }
                        } else {
                            j_skip(j, 1);
                        }
                        j_ws(j);
                        if (j->p >= j->n) return;
                        if (j->s[j->p] == ',') { j->p++; continue; }
                        if (j->s[j->p] == '}') { j->p++; break; }
                        return;
                    }
                }
            } else if (j->p < j->n && j->s[j->p] == '[') {
                pick_urls_from_array(j, cand_urls, &cand_cnt);
            } else {
                j_skip(j, 1);
            }
        } else {
            j_skip(j, 1);
        }
        j_ws(j);
        if (j->p >= j->n) return;
        if (j->s[j->p] == ',') { j->p++; continue; }
        if (j->s[j->p] == '}') {
            j->p++;
            if (cand_cnt > 0 && (it->aac_url_count == 0 || cand_br > it->aac_bitrate)) {
                it->aac_url_count = cand_cnt;
                for (int u = 0; u < cand_cnt; u++)
                    snprintf(it->aac_urls[u], sizeof(it->aac_urls[u]), "%s", cand_urls[u]);
                it->aac_bitrate = cand_br;
            }
            return;
        }
        return;
    }
}

static void parse_bit_rate_audio(JScan *j, DyItem *it) {
    j_ws(j);
    if (j->p >= j->n || j->s[j->p] != '[') { j_skip(j, 0); return; }
    j->p++;
    j_ws(j);
    if (j->p < j->n && j->s[j->p] == ']') { j->p++; return; }
    for (;;) {
        j_ws(j);
        if (j->p < j->n && j->s[j->p] == '{') {
            j->p++;
            j_ws(j);
            if (j->p < j->n && j->s[j->p] == '}') { j->p++; }
            else {
                for (;;) {
                    char k[64] = "";
                    if (!j_read_string(j, k, sizeof(k))) return;
                    j_ws(j); if (j->p >= j->n || j->s[j->p] != ':') return; j->p++;
                    if (strcmp(k, "audio_meta") == 0) parse_audio_meta(j, it);
                    else j_skip(j, 1);
                    j_ws(j);
                    if (j->p >= j->n) return;
                    if (j->s[j->p] == ',') { j->p++; continue; }
                    if (j->s[j->p] == '}') { j->p++; break; }
                    return;
                }
            }
        } else {
            j_skip(j, 1);
        }
        j_ws(j);
        if (j->p >= j->n) return;
        if (j->s[j->p] == ',') { j->p++; continue; }
        if (j->s[j->p] == ']') { j->p++; return; }
        return;
    }
}

static void parse_video_obj(JScan *j, DyItem *it) {
    j_ws(j);
    if (j->p >= j->n || j->s[j->p] != '{') { j_skip(j, 0); return; }
    j->p++;
    j_ws(j);
    if (j->p < j->n && j->s[j->p] == '}') { j->p++; return; }
    for (;;) {
        char k[64] = "";
        if (!j_read_string(j, k, sizeof(k))) return;
        j_ws(j); if (j->p >= j->n || j->s[j->p] != ':') return; j->p++;
        if (strcmp(k, "duration") == 0) {
            j_read_int64(j, &it->video_dur_ms);
        } else if (strcmp(k, "bit_rate_audio") == 0) {
            parse_bit_rate_audio(j, it);
        } else {
            j_skip(j, 1);
        }
        j_ws(j);
        if (j->p >= j->n) return;
        if (j->s[j->p] == ',') { j->p++; continue; }
        if (j->s[j->p] == '}') { j->p++; return; }
        return;
    }
}

static void parse_music_obj(JScan *j, DyItem *it) {
    j_ws(j);
    if (j->p >= j->n || j->s[j->p] != '{') { j_skip(j, 0); return; }
    j->p++;
    j_ws(j);
    if (j->p < j->n && j->s[j->p] == '}') { j->p++; return; }
    for (;;) {
        char k[64] = "";
        if (!j_read_string(j, k, sizeof(k))) return;
        j_ws(j); if (j->p >= j->n || j->s[j->p] != ':') return; j->p++;
        if (strcmp(k, "id_str") == 0) {
            j_read_string(j, it->music_id, sizeof(it->music_id));
        } else if (strcmp(k, "id") == 0 && !it->music_id[0]) {
            int64_t mid = 0;
            if (j_read_int64(j, &mid) && mid > 0) snprintf(it->music_id, sizeof(it->music_id), "%lld", (long long)mid);
        } else if (strcmp(k, "title") == 0) {
            j_read_string(j, it->music_title, sizeof(it->music_title));
        } else if (strcmp(k, "author") == 0) {
            j_read_string(j, it->music_author, sizeof(it->music_author));
        } else if (strcmp(k, "duration") == 0) {
            int64_t sec = 0;
            if (j_read_int64(j, &sec) && sec > 0) it->music_dur_ms = (sec < 10000 ? sec * 1000 : sec);
        } else if (strcmp(k, "play_url") == 0) {
            j_ws(j);
            if (j->p < j->n && j->s[j->p] == '{') {
                j->p++;
                j_ws(j);
                if (j->p < j->n && j->s[j->p] == '}') { j->p++; }
                else {
                    for (;;) {
                        char pk[48] = "";
                        if (!j_read_string(j, pk, sizeof(pk))) return;
                        j_ws(j); if (j->p >= j->n || j->s[j->p] != ':') return; j->p++;
                        if (strcmp(pk, "url_list") == 0) pick_url_from_array(j, it->mp3_url, sizeof(it->mp3_url), 1);
                        else if (strcmp(pk, "uri") == 0 && !it->mp3_url[0]) {
                            char u[512] = "";
                            j_ws(j);
                            if (j->p < j->n && j->s[j->p] == '"') {
                                j_read_string(j, u, sizeof(u));
                                if (allowed_douyin_url(u) && (strstr(u, "ies-music") || strstr(u, ".mp3")))
                                    snprintf(it->mp3_url, sizeof(it->mp3_url), "%s", u);
                            } else j_skip(j, 1);
                        } else j_skip(j, 1);
                        j_ws(j);
                        if (j->p >= j->n) return;
                        if (j->s[j->p] == ',') { j->p++; continue; }
                        if (j->s[j->p] == '}') { j->p++; break; }
                        return;
                    }
                }
            } else j_skip(j, 1);
        } else {
            j_skip(j, 1);
        }
        j_ws(j);
        if (j->p >= j->n) return;
        if (j->s[j->p] == ',') { j->p++; continue; }
        if (j->s[j->p] == '}') { j->p++; return; }
        return;
    }
}

static void parse_author_obj(JScan *j, DyItem *it) {
    j_ws(j);
    if (j->p >= j->n || j->s[j->p] != '{') { j_skip(j, 0); return; }
    j->p++;
    j_ws(j);
    if (j->p < j->n && j->s[j->p] == '}') { j->p++; return; }
    for (;;) {
        char k[64] = "";
        if (!j_read_string(j, k, sizeof(k))) return;
        j_ws(j); if (j->p >= j->n || j->s[j->p] != ':') return; j->p++;
        if (strcmp(k, "nickname") == 0) j_read_string(j, it->author, sizeof(it->author));
        else j_skip(j, 1);
        j_ws(j);
        if (j->p >= j->n) return;
        if (j->s[j->p] == ',') { j->p++; continue; }
        if (j->s[j->p] == '}') { j->p++; return; }
        return;
    }
}

static void parse_aweme_obj(JScan *j, DyItem *it) {
    memset(it, 0, sizeof(*it));
    j_ws(j);
    if (j->p >= j->n || j->s[j->p] != '{') { j_skip(j, 0); return; }
    j->p++;
    j_ws(j);
    if (j->p < j->n && j->s[j->p] == '}') { j->p++; return; }
    for (;;) {
        char k[64] = "";
        if (!j_read_string(j, k, sizeof(k))) return;
        j_ws(j); if (j->p >= j->n || j->s[j->p] != ':') return; j->p++;
        if (strcmp(k, "aweme_id") == 0) {
            j_ws(j);
            if (j->p < j->n && j->s[j->p] == '"') j_read_string(j, it->aweme_id, sizeof(it->aweme_id));
            else { int64_t v = 0; if (j_read_int64(j, &v) && v > 0) snprintf(it->aweme_id, sizeof(it->aweme_id), "%lld", (long long)v); }
        }
        else if (strcmp(k, "desc") == 0) j_read_string(j, it->desc, sizeof(it->desc));
        else if (strcmp(k, "author") == 0) parse_author_obj(j, it);
        else if (strcmp(k, "music") == 0) parse_music_obj(j, it);
        else if (strcmp(k, "video") == 0) parse_video_obj(j, it);
        else j_skip(j, 1);
        j_ws(j);
        if (j->p >= j->n) return;
        if (j->s[j->p] == ',') { j->p++; continue; }
        if (j->s[j->p] == '}') { j->p++; return; }
        return;
    }
}

static int ci_contains(const char *hay, const char *needle) {
    if (!hay || !needle || !*needle) return 0;
    size_t nlen = strlen(needle);
    for (const char *p = hay; *p; p++) {
        size_t i = 0;
        while (i < nlen && p[i] && tolower((unsigned char)p[i]) == tolower((unsigned char)needle[i])) i++;
        if (i == nlen) return 1;
    }
    return 0;
}

static void write_cache_urls(const char *dir, const char *prefix, const char *id,
                             char urls[3][1024], int url_count) {
    if (!dir || !*dir || !is_digits(id) || url_count <= 0) return;
    char path[320];
    snprintf(path, sizeof(path), "%s/%s%s", dir, prefix, id);
    int fd = open(path, O_WRONLY | O_CREAT | O_TRUNC | O_NOFOLLOW, 0600);
    if (fd < 0) return;
    for (int i = 0; i < url_count && i < 3; i++) {
        if (!allowed_douyin_url(urls[i])) continue;
        size_t len = strlen(urls[i]);
        ssize_t w1 = write(fd, urls[i], len);
        ssize_t w2 = write(fd, "\n", 1);
        (void)w1; (void)w2;
    }
    close(fd);
}

static char *read_stdin_bounded(size_t max_bytes, size_t *out_len) {
    size_t cap = 65536, len = 0;
    char *buf = malloc(cap + 1);
    if (!buf) return NULL;
    for (;;) {
        if (len + 16384 > cap) {
            if (cap >= max_bytes) break;
            cap *= 2;
            if (cap > max_bytes) cap = max_bytes;
            char *nb = realloc(buf, cap + 1);
            if (!nb) { free(buf); return NULL; }
            buf = nb;
        }
        size_t want = cap - len;
        size_t n = fread(buf + len, 1, want, stdin);
        len += n;
        if (n < want) break;
    }
    buf[len] = 0;
    *out_len = len;
    return buf;
}

static int cmp_items(const void *a, const void *b) {
    const DyItem *ia = (const DyItem *)a;
    const DyItem *ib = (const DyItem *)b;
    return ib->score - ia->score;
}

static int ci_contains_word(const char *hay, const char *word) {
    if (!hay || !word || !*word) return 0;
    size_t wlen = strlen(word);
    for (const char *p = hay; *p; p++) {
        size_t i = 0;
        while (i < wlen && p[i] && tolower((unsigned char)p[i]) == tolower((unsigned char)word[i])) i++;
        if (i == wlen) {
            int left_ok = (p == hay) || !isalpha((unsigned char)p[-1]);
            int right_ok = !isalpha((unsigned char)p[wlen]);
            if (left_ok && right_ok) return 1;
        }
    }
    return 0;
}

static int dy_any_ci(const char *hay, const char *const *kws) {
    if (!hay || !*hay) return 0;
    for (int i = 0; kws[i]; i++) if (ci_contains(hay, kws[i])) return 1;
    return 0;
}

static int dy_wants_live(const char *req_title, const char *req_singer) {
    static const char *const live_req[] = {
        "现场", "現場", "演唱会", "演唱會", "巡演", "音乐节", "音樂節",
        "音乐会", "音樂會", "不插电", "不插電", "concert", "unplugged", "livehouse", NULL
    };
    if (req_title && strcmp(req_title, "-") != 0 &&
        (dy_any_ci(req_title, live_req) || ci_contains_word(req_title, "live"))) return 1;
    if (req_singer && strcmp(req_singer, "-") != 0 &&
        (dy_any_ci(req_singer, live_req) || ci_contains_word(req_singer, "live"))) return 1;
    return 0;
}

static int dy_is_live_or_stage(const char *hay) {
    static const char *const live_kw[] = {
        "现场", "現場", "演唱会", "演唱會", "巡演", "巡回", "巡迴",
        "音乐会", "音樂會", "音乐节", "音樂節", "concert",
        "直拍", "饭拍", "飯拍", "舞台", "舞臺",
        "清唱", "大合唱", "万人合唱", "全场合唱", "全场大合唱",
        "不插电", "不插電", "unplugged", "acoustic",
        "路演", "街头", "街頭", "livehouse", "live house",
        "晚会", "晚會", "跨年", "春晚", "音乐现场", "音樂現場",
        "我是歌手", "天赐的声音", "声生不息", "好声音", "综艺", NULL
    };
    return dy_any_ci(hay, live_kw) || ci_contains_word(hay, "live");
}

static int dy_is_amateur_or_distorted(const char *hay, int allow_dj) {
    static const char *const bad_kw[] = {
        "弹唱", "彈唱", "伴奏", "教学", "教程", "ktv版", "消音",
        "降调", "升调", "变速", "加速版", "减速版", "慢放", "nightcore", "slowed",
        "3d环绕", "8d环绕", "环绕音", "低音炮", "重低音",
        "吉他版", "唢呐版", "二胡版", "口琴版",
        "指弹", "尤克里里", "改编", "改編", "魔改",
        "ai翻唱", "ai演唱", "ai版", "ai合成", NULL
    };
    if (dy_any_ci(hay, bad_kw)) return 1;
    if (!allow_dj && (ci_contains(hay, "dj版") || ci_contains(hay, "舞曲版") || ci_contains(hay, "remix")))
        return 1;
    return 0;
}

static int dy_is_cover_tag(const char *hay) {
    return ci_contains(hay, "翻唱") || ci_contains_word(hay, "cover");
}

static int dy_category_match(const char *cat, const DyItem *it) {
    if (!cat || !*cat || strcmp(cat, "-") == 0) return 1;
    char combined[640];
    snprintf(combined, sizeof(combined), "%s %s %s %s", it->desc, it->music_title, it->music_author, it->author);
    static const char *const noise[] = {
        "盘点", "天花板", "哪一首", "哪首", "几首歌", "五首歌", "十首歌",
        "前十", "回顾",
        "推荐一部", "解说", "教程", "教学", "分解动作", "慢动作", "简单的版本", "简单版本",
        "教大家", "跟跳", "伴奏", "乐评", "科普", "bgm", NULL
    };
    if (dy_any_ci(combined, noise)) return 0;
    if (strstr(cat, "儿歌") || strstr(cat, "儿童") || strstr(cat, "童谣")) {
        static const char *const bad[] = {
            "鬼畜", "恶搞", "恐怖", "鬼故事", "吐槽", "dj", "蹦迪", "伤感", "失恋",
            "分手", "酒吧", "夜店", "暗黑", "黑化", "诡异", "沙雕", "魔性", "循环",
            "冥诞", "白活", "不吱声", "阴间", "整活", "计算器", "唢呐", "健身舞", "广场舞",
            "睡前故事", "儿童故事", "讲故事", "的故事", "绘本", "童话故事", "故事机", NULL
        };
        if (dy_any_ci(combined, bad)) return 0;
        static const char *const kw[] = {
            "儿歌", "兒歌", "儿童", "兒童", "宝宝", "寶寶", "童谣", "童謠", "亲子", "早教",
            "摇篮曲", "胎教", "幼儿", "贝瓦", "宝宝巴士", "小星星", "两只老虎", "数鸭子",
            "拔萝卜", "小兔子乖乖", "虫儿飞", "找朋友", "粉刷匠", "葫芦娃", "黑猫警长",
            "小红帽", "卖报歌", "小燕子", "小毛驴", "蓝精灵", "大头儿子", "蜗牛与黄鹂鸟",
            "听我说谢谢你", "挖呀挖", "花园种花", "采蘑菇", "捉泥鳅", "上学歌", "健康歌",
            "字母歌", "泥娃娃", "娃哈哈", "小跳蛙", "勇气大爆发", "小白兔", NULL
        };
        return dy_any_ci(combined, kw);
    }
    if (strstr(cat, "轻音乐") || strstr(cat, "纯音乐") || strstr(cat, "助眠")) {
        static const char *const kw[] = {
            "轻音乐", "纯音乐", "钢琴", "古筝", "小提琴", "大提琴", "笛子", "二胡",
            "助眠", "睡眠", "睡前", "催眠", "冥想", "放松", "班得瑞", "久石让", "宫崎骏", "理查德", "神秘园", NULL
        };
        return dy_any_ci(combined, kw);
    }
    if (strstr(cat, "粤语")) {
        static const char *const kw[] = {
            "粤语", "粵語", "广东歌", "港乐", "香港", "beyond", "陈奕迅", "张学友", "刘德华",
            "谭咏麟", "王菲", "容祖儿", "陈慧娴", "李克勤", "杨千嬅", "林子祥", "张国荣", "梅艳芳", "陈百强", NULL
        };
        return dy_any_ci(combined, kw);
    }
    if (strstr(cat, "影视")) {
        static const char *const kw[] = {
            "影视", "电影", "电视剧", "主题曲", "插曲", "片尾曲", "片头曲", "原声", "ost", "动漫", "国漫", NULL
        };
        return dy_any_ci(combined, kw);
    }
    if (strstr(cat, "经典老歌")) {
        static const char *const kw[] = {
            "经典", "老歌", "怀旧", "金曲", "80后", "90后", "港台", "回忆", "年代", NULL
        };
        return dy_any_ci(combined, kw);
    }
    if (strstr(cat, "摇滚")) {
        static const char *const kw[] = {
            "摇滚", "rock", "乐队", "beyond", "窦唯", "崔健", "黑豹", "唐朝", "许巍", "汪峰",
            "朴树", "痛仰", "万能青年旅店", "新裤子", "伍佰", "信乐团", "逃跑计划", "五月天", "回春丹", "草东", "朋克", NULL
        };
        return dy_any_ci(combined, kw);
    }
    if (strstr(cat, "民谣")) {
        static const char *const kw[] = {
            "民谣", "校园民谣", "吉他", "赵雷", "陈粒", "房东的猫", "宋冬野", "马頔", "老狼", "朴树", "毛不易", "花粥", "鹿先森", NULL
        };
        return dy_any_ci(combined, kw);
    }
    if (strstr(cat, "古风")) {
        static const char *const kw[] = {
            "古风", "国风", "中国风", "戏腔", "古装", "仙侠", "河图", "银临", "双笙", "等什么君", "李玉刚", "许嵩", "红昭愿", "赤伶", "探窗", NULL
        };
        return dy_any_ci(combined, kw);
    }
    if (strstr(cat, "英文")) {
        static const char *const kw[] = {
            "英文", "英语", "欧美", "外文", "english", "taylor", "adele", "justin", "ed sheeran",
            "bruno mars", "coldplay", "alan walker", "westlife", "linkin park", "michael jackson", NULL
        };
        return dy_any_ci(combined, kw);
    }
    if (strstr(cat, "说唱")) {
        static const char *const kw[] = {
            "说唱", "嘻哈", "饶舌", "rap", "hiphop", "gai", "热狗", "顽童", "法老", "艾热", "马思唯", "宝石", "王以太", NULL
        };
        return dy_any_ci(combined, kw);
    }
    if (strstr(cat, "DJ") || strstr(cat, "舞曲")) {
        static const char *const kw[] = {
            "嗨歌", "高燃", "热血", "劲爆", "dj", "电音", "舞曲", "蹦迪", "车载", "动感", "edm", NULL
        };
        return dy_any_ci(combined, kw);
    }
    if (strstr(cat, "爵士")) {
        static const char *const kw[] = {
            "爵士", "jazz", "蓝调", "布鲁斯", "blues", "咖啡厅", "r&b", "bossa", "萨克斯", NULL
        };
        return dy_any_ci(combined, kw);
    }
    if (strstr(cat, "伤感")) {
        static const char *const kw[] = { "伤感", "情歌", "抒情", "苦情", "失恋", "催泪", "深情", NULL };
        return dy_any_ci(combined, kw);
    }
    if (strstr(cat, "治愈")) {
        static const char *const kw[] = { "治愈", "励志", "阳光", "正能量", "温暖", "青春", "梦想", "奔跑", NULL };
        return dy_any_ci(combined, kw);
    }
    if (strstr(cat, "广场舞")) {
        static const char *const kw[] = { "广场舞", "草原", "凤凰传奇", "玖月奇迹", "乌兰图雅", "降央卓玛", "刀郎", "云朵", NULL };
        return dy_any_ci(combined, kw);
    }
    if (strstr(cat, "红歌")) {
        static const char *const kw[] = { "红歌", "民歌", "爱国", "军歌", "红色", "歌唱祖国", "我和我的祖国", "映山红", "茉莉花", "好日子", NULL };
        return dy_any_ci(combined, kw);
    }
    if (strstr(cat, "车载") || strstr(cat, "开车")) {
        static const char *const kw[] = { "车载", "开车", "自驾", "兜风", "公路", "劲爆", "动感", "dj", "嗨歌", "流行", "金曲", "完整版", NULL };
        return dy_any_ci(combined, kw) && !ci_contains(combined, "儿歌");
    }
    if (strstr(cat, "运动") || strstr(cat, "健身") || strstr(cat, "跑步")) {
        static const char *const kw[] = { "运动", "健身", "跑步", "燃脂", "高燃", "热血", "劲爆", "战歌", "电音", "摇滚", "动感", "踩点", NULL };
        return dy_any_ci(combined, kw);
    }
    if (strstr(cat, "欢快") || strstr(cat, "轻松") || strstr(cat, "甜歌")) {
        static const char *const kw[] = { "欢快", "开心", "快乐", "轻松", "甜歌", "甜蜜", "浪漫", "告白", "恋爱", "夏日", "治愈", "温暖", "轻快", "下午茶", "学习", "专注", NULL };
        return dy_any_ci(combined, kw) && !ci_contains(combined, "儿歌");
    }
    if (strstr(cat, "日韩") || strstr(cat, "日文") || strstr(cat, "韩文")) {
        static const char *const kw[] = { "日文", "日语", "日本", "动漫", "二次元", "acg", "韩文", "韩语", "韩国", "kpop", "jpop", "米津玄师", "yoasobi", "blackpink", "bts", "iu", NULL };
        return dy_any_ci(combined, kw);
    }
    if (strstr(cat, "闽南") || strstr(cat, "台语")) {
        static const char *const kw[] = { "闽南语", "闽南歌", "台语", "爱拼才会赢", "浪子回头", "世界第一等", "欢喜就好", "茄子蛋", "伍佰", "叶启田", "江蕙", "陈雷", NULL };
        return dy_any_ci(combined, kw);
    }
    if (strstr(cat, "戏曲") || strstr(cat, "京剧") || strstr(cat, "黄梅戏")) {
        static const char *const kw[] = { "戏曲", "京剧", "黄梅戏", "越剧", "豫剧", "评剧", "秦腔", "昆曲", "花鼓戏", "粤剧", "选段", "唱段", NULL };
        return dy_any_ci(combined, kw);
    }
    /* pop / 流行歌曲 / 热门歌曲 */
    return !ci_contains(combined, "儿歌") && !ci_contains(combined, "儿童");
}

static int dy_story_safe(const char *hay) {
    static const char *const bad[] = {
        "恐怖", "鬼故事", "灵异", "惊悚", "悬疑", "血腥", "凶杀", "鬼畜", "恶搞", "吐槽",
        "沙雕", "冥诞", "阴间", "暗黑", "黑化", "诡异", "1小时", "一小时", "2小时", "两小时",
        "合集", "合辑", "100个", "50个", "30个", "20个", "全集", "连播", "串烧", "dj", "蹦迪",
        "伴奏", "王者荣耀", "和平精英", "我的世界", "蛋仔", "带货", "开箱", "测评", "失恋", "分手", NULL
    };
    return !dy_any_ci(hay, bad);
}

static int dy_story_cat_match(const char *cat, const DyItem *it) {
    char combined[640];
    snprintf(combined, sizeof(combined), "%s %s %s %s", it->desc, it->music_title, it->music_author, it->author);
    if (!dy_story_safe(combined)) return 0;
    if (!cat || !*cat || strcmp(cat, "-") == 0 || strstr(cat, "儿童故事")) {
        static const char *const gen[] = {
            "故事", "童话", "绘本", "寓言", "成语", "睡前", "儿童", "宝宝", "凯叔", "米小圈", "贝瓦", "宝宝巴士", NULL
        };
        return dy_any_ci(combined, gen);
    }
    if (strstr(cat, "成语")) { static const char *const kw[] = {"成语", "典故", "故事", NULL}; return dy_any_ci(combined, kw); }
    if (strstr(cat, "寓言")) { static const char *const kw[] = {"寓言", "伊索", "哲理", "故事", NULL}; return dy_any_ci(combined, kw); }
    if (strstr(cat, "童话")) { static const char *const kw[] = {"童话", "安徒生", "格林", "公主", "王子", "故事", NULL}; return dy_any_ci(combined, kw); }
    if (strstr(cat, "睡前")) { static const char *const kw[] = {"睡前", "晚安", "哄睡", "故事", "绘本", "童话", NULL}; return dy_any_ci(combined, kw); }
    if (strstr(cat, "神话")) { static const char *const kw[] = {"神话", "盘古", "女娲", "哪吒", "后羿", "嫦娥", "精卫", "夸父", "故事", NULL}; return dy_any_ci(combined, kw); }
    if (strstr(cat, "西游")) { static const char *const kw[] = {"西游", "悟空", "美猴王", "八戒", "唐僧", "白骨精", "大闹天宫", NULL}; return dy_any_ci(combined, kw); }
    if (strstr(cat, "三国")) { static const char *const kw[] = {"三国", "诸葛亮", "刘备", "关羽", "张飞", "曹操", "赤壁", "草船借箭", "空城计", NULL}; return dy_any_ci(combined, kw); }
    if (strstr(cat, "历史")) { static const char *const kw[] = {"历史", "古代", "名人", "五千年", "朝代", "皇帝", "将军", "故事", NULL}; return dy_any_ci(combined, kw); }
    if (strstr(cat, "科普")) { static const char *const kw[] = {"科普", "为什么", "科学", "百科", "宇宙", "太空", "地球", "自然", "海洋", NULL}; return dy_any_ci(combined, kw); }
    if (strstr(cat, "恐龙")) { static const char *const kw[] = {"恐龙", "霸王龙", "三角龙", "翼龙", "剑龙", "侏罗纪", NULL}; return dy_any_ci(combined, kw); }
    if (strstr(cat, "动物")) { static const char *const kw[] = {"动物", "小猪", "小兔", "小熊", "小猴", "小猫", "小狗", "狮子", "老虎", "森林", "狐狸", "故事", NULL}; return dy_any_ci(combined, kw); }
    if (strstr(cat, "绘本")) { static const char *const kw[] = {"绘本", "图画书", "故事", "早教", "启蒙", "宝宝", NULL}; return dy_any_ci(combined, kw); }
    if (strstr(cat, "习惯")) { static const char *const kw[] = {"习惯", "情商", "礼貌", "安全", "刷牙", "洗手", "勇敢", "分享", "故事", NULL}; return dy_any_ci(combined, kw); }
    if (strstr(cat, "民间")) { static const char *const kw[] = {"民间", "传统", "年兽", "十二生肖", "节日", "端午", "中秋", "春节", "故事", NULL}; return dy_any_ci(combined, kw); }
    if (strstr(cat, "探险") || strstr(cat, "冒险") || strstr(cat, "侦探")) { static const char *const kw[] = {"探险", "冒险", "侦探", "奇幻", "魔法", "破案", "寻宝", "故事", NULL}; return dy_any_ci(combined, kw); }
    if (strstr(cat, "诗词") || strstr(cat, "国学")) { static const char *const kw[] = {"古诗", "唐诗", "诗词", "国学", "三字经", "弟子规", "论语", "李白", "故事", NULL}; return dy_any_ci(combined, kw); }
    if (strstr(cat, "名著")) { static const char *const kw[] = {"名著", "水浒", "红楼梦", "一千零一夜", "木偶奇遇记", "绿野仙踪", "小王子", "故事", NULL}; return dy_any_ci(combined, kw); }
    return ci_contains(combined, "故事");
}

static void clean_desc_title(const char *desc, char *out, size_t cap) {
    /* Prefer song name inside 《...》 or «...» if present */
    static const char *const pairs[][2] = { {"《", "》"}, {"«", "»"}, {"「", "」"} };
    for (int i = 0; i < 3; i++) {
        const char *open = strstr(desc, pairs[i][0]);
        if (open) {
            const char *start = open + strlen(pairs[i][0]);
            const char *close = strstr(start, pairs[i][1]);
            if (close && close > start && (size_t)(close - start) < cap) {
                memcpy(out, start, (size_t)(close - start));
                out[close - start] = 0;
                return;
            }
        }
    }
    size_t len = 0;
    const char *p = desc;
    while (*p && len + 1 < cap) {
        if (*p == '#' || *p == '@') {
            while (*p && *p != ' ' && *p != '\t') p++;
            while (*p == ' ' || *p == '\t') p++;
            continue;
        }
        out[len++] = *p++;
    }
    while (len && (out[len - 1] == ' ' || out[len - 1] == '\t')) len--;
    out[len] = 0;
}

static void strip_title_mentions(char *s) {
    /* Strip @mentions and outer «...» / 《...》 from final Douyin titles */
    char tmp[160];
    size_t len = 0;
    const char *p = s;
    while (*p && len + 1 < sizeof(tmp)) {
        if (*p == '@' || *p == '#') {
            while (*p && *p != ' ' && *p != '\t') p++;
            while (*p == ' ' || *p == '\t') p++;
            continue;
        }
        if ((unsigned char)p[0] == 0xC2 && ((unsigned char)p[1] == 0xAB || (unsigned char)p[1] == 0xBB)) {
            p += 2;
            continue;
        }
        tmp[len++] = *p++;
    }
    while (len && (tmp[len - 1] == ' ' || tmp[len - 1] == '\t')) len--;
    tmp[len] = 0;
    char *q = tmp;
    while (*q == ' ' || *q == '\t') q++;
    if (*q) snprintf(s, 160, "%s", q);
}

static int emit_search_items(const DyItem *items, int count, const char *mode,
                             const char *req_title, const char *req_singer, const char *cache_dir) {
    int is_cat = (strcmp(mode, "category") == 0);
    int is_artist = (strcmp(mode, "artist") == 0);
    const char *display_title = req_title;
    char base_title[256];
    const char *const *language = NULL;
    if (!strcmp(mode, "song") || !strcmp(mode, "search"))
        language = song_language_request(req_title, base_title, sizeof(base_title));
    if (language) req_title = base_title;
    int is_story = (strcmp(mode, "story") == 0);
    int is_story_cat = (strcmp(mode, "story-cat") == 0);
    int is_children = is_cat && req_title && (strstr(req_title, "儿歌") || strstr(req_title, "儿童") || strstr(req_title, "童谣"));
    int64_t min_dur = (is_children || is_story || is_story_cat) ? 45000 : 90000;
    int64_t max_dur = (is_story || is_story_cat) ? 1500000 : (is_cat ? 1800000 : 900000);

    static const char *const hard_noise[] = {
        "盘点", "天花板", "哪一首", "哪首", "几首歌", "五首歌", "十首歌",
        "前十", "回顾",
        "推荐一部", "解说", "分解动作", "慢动作", "简单的版本", "简单版本", "教大家", "跟跳",
        "乐评", "科普", NULL
    };
    static const char *const mix_noise[] = {
        "100首", "50首", "30首", "20首", "10首", "联唱", "连唱", "串烧", "合集", "合辑",
        "专场", "歌单", "连播", "1小时", "一小时", "30分钟", NULL
    };

    int want_live = (!is_story && !is_story_cat) ? dy_wants_live(req_title, req_singer) : 0;
    int want_cover = (!is_story && !is_story_cat && req_title && strcmp(req_title, "-") != 0) &&
                     (ci_contains(req_title, "翻唱") || ci_contains(req_title, "弹唱") ||
                      ci_contains(req_title, "伴奏") || ci_contains(req_title, "教学") ||
                      ci_contains_word(req_title, "cover"));
    int is_opera = is_cat && req_title &&
                   (strstr(req_title, "戏曲") || strstr(req_title, "京剧") || strstr(req_title, "黄梅戏"));
    int is_dj = req_title &&
                (ci_contains(req_title, "dj") || strstr(req_title, "舞曲") ||
                 strstr(req_title, "嗨歌") || strstr(req_title, "电音") || strstr(req_title, "蹦迪"));

    int kept = 0;
    DyItem out[64];
    for (int i = 0; i < count; i++) {
        const DyItem *it = &items[i];
        int has_aac = it->aac_url_count > 0 && allowed_douyin_url(it->aac_urls[0]) && is_digits(it->aweme_id);
        /* Some first-page song hits carry a full soundtrack in music.play_url
         * but no separate DASH audio. Never promote a short clip or a track
         * of unrelated duration. Keep story/category and artist feeds unchanged. */
        if (!has_aac && (strcmp(mode, "song") || !req_title || !*req_title ||
            !strcmp(req_title,"-") || !is_digits(it->aweme_id) ||
            !allowed_douyin_url(it->mp3_url) || !strstr(it->mp3_url,".mp3") ||
            it->music_dur_ms < 90000 || it->video_dur_ms < 90000 ||
            llabs(it->music_dur_ms-it->video_dur_ms)>3000)) continue;

        int64_t dur = it->video_dur_ms > 0 ? it->video_dur_ms : it->music_dur_ms;
        if (dur < min_dur || dur > max_dur) continue;

        if (is_cat && !dy_category_match(req_title, it)) continue;

        char combined[640];
        snprintf(combined, sizeof(combined), "%s %s %s %s", it->desc, it->music_title, it->music_author, it->author);
        if (is_story_cat && !dy_story_cat_match(req_title, it)) continue;
        if (is_story && !dy_story_safe(combined)) continue;
        int is_cover_tagged = (!is_story && !is_story_cat) ? dy_is_cover_tag(combined) : 0;
        if (!is_story && !is_story_cat) {
            if (!want_live && dy_is_live_or_stage(combined)) continue;
            if (!want_cover && !is_children && !is_opera && dy_is_amateur_or_distorted(combined, is_dj)) continue;
            /* Hard-reject covers unless user explicitly asked for that singer and author/music_author matches */
            int has_req_singer = (req_singer && *req_singer && strcmp(req_singer, "-") != 0 &&
                                  (ci_contains(it->music_author, req_singer) ||
                                   ci_contains(it->author, req_singer)));
            if (!want_cover && !is_children && !is_opera && is_cover_tagged && !has_req_singer) continue;
            if (dy_any_ci(combined, hard_noise)) continue;
            if (!is_cat && dy_any_ci(combined, mix_noise) && (!req_title || !ci_contains(req_title, "串烧"))) continue;
        }
        if (is_artist && (dy_any_ci(combined, hard_noise) || dy_any_ci(combined, mix_noise))) continue;

        int sc = 100 - i + 40;
        if (is_story || is_story_cat) {
            if (dur >= 90000 && dur <= 900000) sc += 20;
            if (ci_contains(combined, "儿童故事") || ci_contains(combined, "睡前故事") ||
                ci_contains(combined, "绘本") || ci_contains(combined, "完整版") ||
                ci_contains(combined, "凯叔") || ci_contains(combined, "宝宝巴士") || ci_contains(combined, "贝瓦")) sc += 25;
        } else if (dur >= (is_children ? 60000 : 150000) && dur <= 390000) sc += 20;

        int title_hit = 0, singer_hit = 0;
        int want_singer = (!is_cat && !is_story && !is_story_cat && req_singer && *req_singer && strcmp(req_singer, "-") != 0);
        if (!is_cat && !is_story_cat && req_title && *req_title && strcmp(req_title, "-") != 0) {
            if (ci_contains(it->desc, req_title) || ci_contains(it->music_title, req_title)) {
                title_hit = 1;
                sc += 50;
            }
        } else {
            title_hit = 1;
        }
        if (want_singer) {
            if (ci_contains(it->desc, req_singer) || ci_contains(it->music_author, req_singer) ||
                ci_contains(it->author, req_singer)) {
                singer_hit = 1;
                sc += 45;
            } else if (strcmp(mode, "song") == 0) {
                sc -= 40;
            }
        }
        if (!has_aac && (!title_hit || (want_singer && !singer_hit))) continue;
        int unlabelled = 0;
        if (language) {
            if (!title_hit || (want_singer && !singer_hit)) continue;
            if (song_language_in(language, it->music_title) || song_language_in(language, it->desc)) {
                sc += 1024;
            } else {
                if (!want_singer || !song_can_use_unlabelled(language, it->music_title, it->desc)) continue;
                unlabelled = 1;
            }
        }
        if ((strcmp(mode, "song") == 0 || is_story) && !title_hit) continue;
        if (is_artist && want_singer && !singer_hit) continue;
        if (!is_story && !is_story_cat) {
            int generic_orig = (it->music_title[0] && strstr(it->music_title, "创作的原声") != NULL);
            if (ci_contains(it->desc, "录音室") || ci_contains(it->desc, "官方mv") ||
                ci_contains(it->desc, "官方版") || ci_contains(it->desc, "官方音源") ||
                ci_contains(it->desc, "原版") || ci_contains(it->desc, "原唱") ||
                ci_contains(it->desc, "原声") || ci_contains(it->desc, "无损") ||
                ci_contains(it->desc, "flac") || ci_contains(it->desc, "cd版") ||
                ci_contains(it->desc, "高音质") || ci_contains(it->desc, "音源") ||
                ci_contains(it->music_title, "原版")) sc += 25;
            else if (ci_contains(it->desc, "完整版") || ci_contains(it->desc, "官方")) sc += 15;
            /* Prefer official Douyin music metadata over random uploader's "创作的原声" */
            if (it->music_title[0] && !generic_orig &&
                (!want_singer || ci_contains(it->music_author, req_singer))) {
                sc += 20;
            } else if (generic_orig && (!want_singer || !ci_contains(it->author, req_singer))) {
                sc -= 25;
            }
            if (it->aac_bitrate >= 120000) sc += 10;
            if (is_cover_tagged && !want_cover) sc -= 45;
            if (ci_contains(it->desc, "dj") && (!req_title || !ci_contains(req_title, "dj"))) sc -= 35;
            if (is_cat && (dur > 480000 || dy_any_ci(combined, mix_noise))) sc -= 90;
        }
        out[kept] = *it;
        out[kept].score = sc;
        out[kept].unlabelled = unlabelled;
        kept++;
    }

    if (kept > 1) qsort(out, (size_t)kept, sizeof(DyItem), cmp_items);
    if (is_cat && kept > 0) {
        int clean_n = 0;
        for (int i = 0; i < kept; i++) {
            int64_t d = out[i].video_dur_ms > 0 ? out[i].video_dur_ms : out[i].music_dur_ms;
            char cb[512];
            snprintf(cb, sizeof(cb), "%s %s", out[i].desc, out[i].music_title);
            if (d <= 480000 && !dy_any_ci(cb, mix_noise)) clean_n++;
        }
        if (clean_n >= 3) {
            int w = 0;
            for (int i = 0; i < kept; i++) {
                int64_t d = out[i].video_dur_ms > 0 ? out[i].video_dur_ms : out[i].music_dur_ms;
                char cb[512];
                snprintf(cb, sizeof(cb), "%s %s", out[i].desc, out[i].music_title);
                if (d <= 480000 && !dy_any_ci(cb, mix_noise)) out[w++] = out[i];
            }
            kept = w;
        }
    }
    int limit = kept > 10 ? 10 : kept;
    int printed = 0;
    for (int i = 0; i < limit; i++) {
        DyItem *it = &out[i];
        int use_aac = it->aac_url_count > 0 && allowed_douyin_url(it->aac_urls[0]) && is_digits(it->aweme_id);
        int64_t dur = it->video_dur_ms > 0 ? it->video_dur_ms : it->music_dur_ms;

        char title[160], singer[96], cleaned[120];
        int generic_orig = (it->music_title[0] && strstr(it->music_title, "创作的原声") != NULL);
        if (is_story || is_story_cat) {
            clean_desc_title(it->desc, cleaned, sizeof(cleaned));
            if (cleaned[0]) snprintf(title, sizeof(title), "%.80s", cleaned);
            else if (it->music_title[0] && !generic_orig) snprintf(title, sizeof(title), "%s", it->music_title);
            else snprintf(title, sizeof(title), "%s", (req_title && *req_title && strcmp(req_title, "-") != 0) ? req_title : "儿童故事");
        } else if (is_cat || is_artist) {
            if (it->music_title[0] && !generic_orig)
                snprintf(title, sizeof(title), "%s", it->music_title);
            else {
                clean_desc_title(it->desc, cleaned, sizeof(cleaned));
                snprintf(title, sizeof(title), "%.80s", cleaned[0] ? cleaned : (req_title && *req_title && strcmp(req_title, "-") != 0 ? req_title : "音乐"));
            }
        } else if (req_title && *req_title && strcmp(req_title, "-") != 0 &&
            (strcmp(mode, "song") == 0 || !it->music_title[0] || generic_orig))
            snprintf(title, sizeof(title), "%s", it->unlabelled ? req_title : display_title);
        else if (it->music_title[0])
            snprintf(title, sizeof(title), "%s", it->music_title);
        else {
            clean_desc_title(it->desc, cleaned, sizeof(cleaned));
            snprintf(title, sizeof(title), "%.80s", cleaned[0] ? cleaned : it->desc);
        }

        if (!is_cat && req_singer && *req_singer && strcmp(req_singer, "-") != 0 &&
            (strcmp(mode, "song") == 0 || is_artist))
            snprintf(singer, sizeof(singer), "%s", req_singer);
        else if (it->music_author[0])
            snprintf(singer, sizeof(singer), "%s", it->music_author);
        else if (it->author[0])
            snprintf(singer, sizeof(singer), "%s", it->author);
        else
            snprintf(singer, sizeof(singer), "-");

        strip_title_mentions(title);
        trim_utf8(title);
        trim_utf8(singer);
        clean_field(title);
        clean_field(singer);

        /* The existing Douyin cache key identifies the video, not the codec.
         * The player detects the actual format from the stream header. */
        if (!use_aac && it->mp3_url[0]) {
            strcpy(it->aac_urls[0], it->mp3_url);
            it->aac_url_count = 1;
            dur = it->music_dur_ms;
            use_aac = 1;
        }
        if (use_aac) {
            write_cache_urls(cache_dir, "dy-aac-", it->aweme_id, it->aac_urls, it->aac_url_count);
            printf("douyin-aac:%s\t%lld\t抖音\t%s\t%s\tfull\t%s\n",
                   it->aweme_id, (long long)dur, title, singer,
                   is_digits(it->music_id) ? it->music_id : "0");
            printed++;
        }
    }
    return printed;
}

static int cmd_parse_search(const char *mode, const char *req_title, const char *req_singer, const char *cache_dir) {
    size_t len = 0;
    char *buf = read_stdin_bounded(2 * 1024 * 1024, &len);
    if (!buf || !len) { free(buf); return 1; }

    JScan j = { buf, len, 0 };
    int64_t status_code = -1;
    DyItem items[64];
    int count = 0;

    j_ws(&j);
    if (j.p < j.n && j.s[j.p] == '{') {
        j.p++;
        j_ws(&j);
        while (j.p < j.n && j.s[j.p] != '}') {
            char k[64] = "";
            if (!j_read_string(&j, k, sizeof(k))) break;
            j_ws(&j); if (j.p >= j.n || j.s[j.p] != ':') break; j.p++;
            if (strcmp(k, "status_code") == 0) {
                j_read_int64(&j, &status_code);
            } else if (strcmp(k, "data") == 0 || strcmp(k, "aweme_list") == 0) {
                j_ws(&j);
                if (j.p < j.n && j.s[j.p] == '[') {
                    j.p++;
                    j_ws(&j);
                    while (j.p < j.n && j.s[j.p] != ']') {
                        j_ws(&j);
                        if (j.p >= j.n || j.s[j.p] == ']') break;
                        if (j.s[j.p] == '{' && count < 64) {
                            if (strcmp(k, "aweme_list") == 0) {
                                parse_aweme_obj(&j, &items[count]);
                                if (items[count].aweme_id[0]) count++;
                            } else {
                                /* data[] wrapper: may have aweme_info sub-object */
                                j.p++;
                                j_ws(&j);
                                int found = 0;
                                while (j.p < j.n && j.s[j.p] != '}') {
                                    char dk[64] = "";
                                    if (!j_read_string(&j, dk, sizeof(dk))) break;
                                    j_ws(&j); if (j.p >= j.n || j.s[j.p] != ':') break; j.p++;
                                    if (strcmp(dk, "aweme_info") == 0 && !found && count < 64) {
                                        parse_aweme_obj(&j, &items[count]);
                                        if (items[count].aweme_id[0]) { count++; found = 1; }
                                    } else {
                                        j_skip(&j, 1);
                                    }
                                    j_ws(&j);
                                    if (j.p < j.n && j.s[j.p] == ',') { j.p++; continue; }
                                    break;
                                }
                                if (j.p < j.n && j.s[j.p] == '}') j.p++;
                            }
                        } else {
                            j_skip(&j, 1);
                        }
                        j_ws(&j);
                        if (j.p < j.n && j.s[j.p] == ',') { j.p++; continue; }
                        break;
                    }
                    if (j.p < j.n && j.s[j.p] == ']') j.p++;
                } else {
                    j_skip(&j, 1);
                }
            } else {
                j_skip(&j, 1);
            }
            j_ws(&j);
            if (j.p < j.n && j.s[j.p] == ',') { j.p++; continue; }
            break;
        }
    }

    if (status_code == 2483) {
        fprintf(stderr, "AUTH_EXPIRED\n");
        free(buf);
        return 12;
    }
    if (status_code != 0) {
        free(buf);
        return 1;
    }
    if (count == 0 && (strstr(buf, "\"verify_check\"") != NULL || strstr(buf, "verify_check") != NULL)) {
        fprintf(stderr, "VERIFY_CHECK\n");
        free(buf);
        return 13;
    }

    int printed = emit_search_items(items, count, mode, req_title, req_singer, cache_dir);
    /* 1-HTTP pure-pipe multi-variant in-memory re-parse (0 temp files, 0 RLIMIT_FSIZE risk!):
     * DOUYIN_ALT_TITLES carries newline-separated "mode|title|singer" or plain "title" specs. */
    if (printed == 0 && count > 0) {
        const char *alts = getenv("DOUYIN_ALT_TITLES");
        if (alts && *alts) {
            const char *p = alts;
            while (*p && printed == 0) {
                const char *nl = strchr(p, '\n');
                size_t slen = nl ? (size_t)(nl - p) : strlen(p);
                while (slen > 0 && (p[slen - 1] == '\r' || p[slen - 1] == '\n')) slen--;
                if (slen > 0 && slen < 384) {
                    char line[384];
                    memcpy(line, p, slen);
                    line[slen] = 0;
                    const char *alt_m = mode;
                    const char *alt_t = line;
                    const char *alt_s = req_singer;
                    char *bar1 = strchr(line, '|');
                    char *bar2 = bar1 ? strchr(bar1 + 1, '|') : NULL;
                    if (bar1 && bar2) {
                        *bar1 = 0;
                        *bar2 = 0;
                        if (line[0]) alt_m = line;
                        alt_t = bar1 + 1;
                        alt_s = bar2[1] ? (bar2 + 1) : "-";
                    }
                    if (alt_t[0] && !(strcmp(alt_m, mode) == 0 &&
                                      strcmp(alt_t, req_title ? req_title : "") == 0 &&
                                      strcmp(alt_s ? alt_s : "-", (req_singer && *req_singer) ? req_singer : "-") == 0)) {
                        printed = emit_search_items(items, count, alt_m, alt_t, alt_s, cache_dir);
                    }
                }
                if (!nl) break;
                p = nl + 1;
            }
        }
    }
    free(buf);
    return printed > 0 ? 0 : 1;
}

static int cmd_parse_detail(const char *cache_dir) {
    size_t len = 0;
    char *buf = read_stdin_bounded(1024 * 1024, &len);
    if (!buf || !len) { free(buf); return 1; }
    JScan j = { buf, len, 0 };
    DyItem it;
    memset(&it, 0, sizeof(it));
    j_ws(&j);
    if (j.p < j.n && j.s[j.p] == '{') {
        j.p++;
        j_ws(&j);
        while (j.p < j.n && j.s[j.p] != '}') {
            char k[64] = "";
            if (!j_read_string(&j, k, sizeof(k))) break;
            j_ws(&j); if (j.p >= j.n || j.s[j.p] != ':') break; j.p++;
            if (strcmp(k, "aweme_detail") == 0) parse_aweme_obj(&j, &it);
            else j_skip(&j, 1);
            j_ws(&j);
            if (j.p < j.n && j.s[j.p] == ',') { j.p++; continue; }
            break;
        }
    }
    free(buf);
    if (it.aac_url_count > 0 && allowed_douyin_url(it.aac_urls[0])) {
        if (is_digits(it.aweme_id)) write_cache_urls(cache_dir, "dy-aac-", it.aweme_id, it.aac_urls, it.aac_url_count);
        for (int i = 0; i < it.aac_url_count; i++) {
            if (allowed_douyin_url(it.aac_urls[i])) printf("%s\n", it.aac_urls[i]);
        }
        return 0;
    }
    return 1;
}

static int douyin_url_not_expired(const char *url) {
    if (!allowed_douyin_url(url)) return 0;
    /* Douyin VOD URLs embed hex expiry timestamp: https://<host>/<32hex>/<8hex>/... */
    const char *p = strstr(url, "://");
    if (!p) return 1;
    p = strchr(p + 3, '/');
    if (!p) return 1;
    p = strchr(p + 1, '/');
    if (!p) return 1;
    p++;
    int hex_len = 0;
    uint64_t exp = 0;
    while (p[hex_len] && p[hex_len] != '/' && hex_len < 10) {
        int hv = hex_val(p[hex_len]);
        if (hv < 0) { hex_len = -1; break; }
        exp = (exp << 4) | (uint64_t)hv;
        hex_len++;
    }
    if (hex_len == 8 && exp > 1700000000ULL && exp < 4000000000ULL) {
        time_t now = time(NULL);
        if (now > 1700000000 && (uint64_t)now + 120ULL >= exp) return 0;
    }
    return 1;
}

static int cmd_url_fresh(const char *path, long max_age_sec) {
    struct stat st;
    if (lstat(path, &st) != 0 || !S_ISREG(st.st_mode) || st.st_size <= 0) return 1;
    time_t now = time(NULL);
    if (max_age_sec > 0 && now > st.st_mtime && (long)(now - st.st_mtime) > max_age_sec) return 1;
    FILE *f = fopen(path, "r");
    if (!f) return 1;
    char line[1200];
    int printed = 0;
    while (fgets(line, sizeof(line), f)) {
        size_t n = strlen(line);
        while (n > 0 && (line[n - 1] == '\n' || line[n - 1] == '\r')) line[--n] = 0;
        if (douyin_url_not_expired(line)) {
            puts(line);
            printed++;
        }
    }
    fclose(f);
    return printed > 0 ? 0 : 1;
}

static int cmd_prune_cache(const char *dir, long max_age_sec) {
    DIR *d = opendir(dir);
    if (!d) return 0;
    time_t now = time(NULL);
    struct dirent *de;
    while ((de = readdir(d)) != NULL) {
        if (strncmp(de->d_name, "dy-aac-", 7) != 0) continue;
        char path[384];
        snprintf(path, sizeof(path), "%s/%s", dir, de->d_name);
        struct stat st;
        if (lstat(path, &st) == 0 && S_ISREG(st.st_mode)) {
            if (now > st.st_mtime && (long)(now - st.st_mtime) > max_age_sec) unlink(path);
        }
    }
    closedir(d);
    return 0;
}

static int cmd_check_mp3(const char *path) {
    unsigned char h[4] = {0};
    int fd = open(path, O_RDONLY | O_NOFOLLOW);
    if (fd < 0) return 1;
    ssize_t n = read(fd, h, sizeof(h));
    close(fd);
    if (n < 3) return 1;
    if (h[0] == 'I' && h[1] == 'D' && h[2] == '3') return 0;
    if (h[0] == 0xff && (h[1] & 0xe0) == 0xe0) return 0;
    return 1;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: %s sign|urlencode|parse-search|parse-detail|check-mp3 ...\n", argv[0]);
        return 2;
    }
    if (strcmp(argv[1], "check-mp3") == 0) {
        if (argc < 3) return 2;
        return cmd_check_mp3(argv[2]);
    }
    if (strcmp(argv[1], "sign") == 0) {
        const char *uri = NULL, *ua = DEFAULT_UA;
        long long ts = 0;
        for (int i = 2; i < argc; i++) {
            if (strcmp(argv[i], "--seed") == 0 && i + 1 < argc) { use_seed = 1; seed_val = atoi(argv[++i]); }
            else if (strcmp(argv[i], "--ts") == 0 && i + 1 < argc) ts = atoll(argv[++i]);
            else if (strcmp(argv[i], "--ua") == 0 && i + 1 < argc) ua = argv[++i];
            else uri = argv[i];
        }
        if (!uri) return 2;
        char out[AB_MAX_OUT];
        int out_len = 0;
        make_abogus(uri, ua, ts, out, &out_len);
        fwrite(out, 1, (size_t)out_len, stdout);
        fputc('\n', stdout);
        return 0;
    }
    if (strcmp(argv[1], "urlencode") == 0) {
        if (argc < 3) return 2;
        return cmd_urlencode(argv[2]);
    }
    if (strcmp(argv[1], "parse-search") == 0) {
        if (argc < 6) return 2;
        return cmd_parse_search(argv[2], argv[3], argv[4], argv[5]);
    }
    if (strcmp(argv[1], "parse-detail") == 0) {
        return cmd_parse_detail(argc >= 3 ? argv[2] : "");
    }
    if (strcmp(argv[1], "url-fresh") == 0) {
        if (argc < 3) return 2;
        long max_age = argc >= 4 ? atol(argv[3]) : 43200;
        return cmd_url_fresh(argv[2], max_age);
    }
    if (strcmp(argv[1], "prune-cache") == 0) {
        if (argc < 3) return 2;
        long max_age = argc >= 4 ? atol(argv[3]) : 7200;
        return cmd_prune_cache(argv[2], max_age);
    }
    return 2;
}
