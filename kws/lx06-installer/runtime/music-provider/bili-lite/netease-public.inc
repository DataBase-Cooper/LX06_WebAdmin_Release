/* Match the public CBR stream to the duration returned by its catalogue. */
static int netease_full_mp3(const char *duration) {
    if (!*duration || strspn(duration, "0123456789") != strlen(duration) ||
        strlen(duration) > 6) return 0;
    unsigned long millis = strtoul(duration, NULL, 10);
    if (millis < 15000 || millis > 900000) return 0;
    char bytes[8193];
    size_t length = fread(bytes, 1, sizeof(bytes) - 1, stdin);
    if (length == sizeof(bytes) - 1) return 0;
    bytes[length] = 0;
    char *separator = strstr(bytes, "\r\n\r\n");
    if (!separator) return 0;
    unsigned char *body = (unsigned char *)separator + 4;
    size_t available = length - (size_t)(body - (unsigned char *)bytes);
    *separator = 0;
    unsigned start = 0, end = 0, total = 0, status = 0;
    if (sscanf(bytes, "HTTP/%*s %u", &status) != 1 || status != 206 ||
        available != 2048) return 0;
    int is_mp3 = 0, have_range = 0;
    char *save = NULL;
    for (char *line = strtok_r(bytes, "\r\n", &save); line;
         line = strtok_r(NULL, "\r\n", &save)) {
        if (!strncasecmp(line, "Content-Type:", 13)) {
            const char *type = line + 13 + strspn(line + 13, " \t");
            is_mp3 = !strcasecmp(type, "audio/mpeg");
        } else if (!strncasecmp(line, "Content-Range:", 14)) {
            char extra;
            have_range = sscanf(line + 14, " bytes %u-%u/%u %c", &start, &end, &total, &extra) == 3;
        }
    }
    if (!is_mp3 || !have_range || start != 0 || end != 2047 || total < 2048) return 0;
    unsigned long expected = millis * 16;  /* 128 kbps MPEG-1 Layer III. */
    unsigned long error = total > expected ? total - expected : expected - total;
    if (error > 32000) return 0;

    size_t offset = 0;
    if (!memcmp(body, "ID3", 3)) {
        offset = 10;
        if ((body[6] | body[7] | body[8] | body[9]) & 0x80) return 0;
        offset += ((size_t)body[6] << 21) | ((size_t)body[7] << 14) |
                  ((size_t)body[8] << 7) | body[9];
    }
    static const unsigned rates[] = {44100, 48000, 32000};
    for (int frame = 0; frame < 3; ++frame) {
        if (offset > available - 42) return 0;
        const unsigned char *p = body + offset;
        unsigned index = (p[2] >> 2) & 3;
        if (p[0] != 0xff || (p[1] & 0xfe) != 0xfa ||
            (p[2] >> 4) != 9 || index >= sizeof(rates)/sizeof(*rates)) return 0;
        unsigned side = (p[3] >> 6) == 3 ? 17 : 32;
        unsigned crc = p[1] & 1 ? 0 : 2;
        if (!memcmp(p + 4 + crc + side, "Xing", 4) ||
            !memcmp(p + 36, "VBRI", 4)) return 0;
        offset += 144 * 128000 / rates[index] + ((p[2] >> 1) & 1);
    }
    return 1;
}

