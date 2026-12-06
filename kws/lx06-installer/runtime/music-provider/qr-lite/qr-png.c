/* SPDX-License-Identifier: MIT */
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "vendor/qrcodegen.h"

static const char alphabet[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
static uint8_t group[3];
static unsigned count;

static void emit_group(void) {
    unsigned a = group[0], b = count > 1 ? group[1] : 0, c = count > 2 ? group[2] : 0;
    putchar(alphabet[a >> 2]);
    putchar(alphabet[((a & 3) << 4) | (b >> 4)]);
    putchar(count > 1 ? alphabet[((b & 15) << 2) | (c >> 6)] : '=');
    putchar(count > 2 ? alphabet[c & 63] : '=');
    count = 0;
}

static void bytes(const void *data, unsigned len) {
    const uint8_t *p = data;
    while (len--) {
        group[count++] = *p++;
        if (count == 3) emit_group();
    }
}

static void number(uint8_t *p, uint32_t x) {
    for (int i = 3; i >= 0; --i) { p[i] = x & 255; x >>= 8; }
}

static void chunk(const char *type, const uint8_t *data, unsigned n) {
    uint8_t field[4];
    uint32_t crc = 0xffffffffu;
    number(field, n);
    bytes(field, 4);
    bytes(type, 4);
    if (n) bytes(data, n);
    for (unsigned j = 0; j < n + 4; ++j) {
        crc ^= j < 4 ? (uint8_t)type[j] : data[j - 4];
        for (int i = 0; i < 8; ++i) crc = (crc >> 1) ^ (0xedb88320u & -(crc & 1u));
    }
    number(field, ~crc);
    bytes(field, 4);
}

int main(void) {
    char input[513];
    uint8_t work[qrcodegen_BUFFER_LEN_FOR_VERSION(14)], qr[sizeof(work)];
    if (!fgets(input, sizeof(input), stdin)) return 1;
    size_t len = strcspn(input, "\r\n");
    if (input[len] != '\n' || !len || len > 512) return 1;
    input[len] = 0;
    if (!qrcodegen_encodeText(input, work, qr, qrcodegen_Ecc_MEDIUM, 1, 14,
                             qrcodegen_Mask_AUTO, false)) return 1;
    unsigned size = qrcodegen_getSize(qr), pixels = size + 8, stride = (pixels + 7) / 8 + 1;
    uint8_t ihdr[13] = {0};
    number(ihdr, pixels);
    number(ihdr + 4, pixels);
    ihdr[8] = 1;
    uint8_t z[1024];
    unsigned n = stride * pixels;
    if (n + 11 > sizeof(z)) return 1;
    z[0] = 0x78; z[1] = 1; z[2] = 1;
    z[3] = n & 255; z[4] = n >> 8; z[5] = ~z[3]; z[6] = ~z[4];
    memset(z + 7, 255, n);
    for (unsigned y = 0; y < pixels; ++y) z[7 + y * stride] = 0;
    for (unsigned y = 0; y < size; ++y)
        for (unsigned x = 0; x < size; ++x)
            if (qrcodegen_getModule(qr, x, y))
                z[8 + (y + 4) * stride + (x + 4) / 8] &= ~(128u >> ((x + 4) & 7));
    uint32_t a = 1, b = 0;
    for (unsigned i = 7; i < 7 + n; ++i) { a = (a + z[i]) % 65521; b = (b + a) % 65521; }
    number(z + 7 + n, (b << 16) | a);
    bytes("\x89PNG\r\n\x1a\n", 8);
    chunk("IHDR", ihdr, sizeof(ihdr));
    chunk("IDAT", z, n + 11);
    chunk("IEND", NULL, 0);
    if (count) emit_group();
    putchar('\n');
    return fflush(stdout) == EOF;
}
