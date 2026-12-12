#ifndef LX06_APP_LOG_NAME_H
#define LX06_APP_LOG_NAME_H

#include <stddef.h>
#include <string.h>

#define LX06_LOG_NAME_MAX 48
#define LX06_LOG_NAME_CHARS 16
#define LX06_LOG_NAME_HEADER 8192

static int app_log_name_valid(const unsigned char *s, size_t len) {
  if (!len || len > LX06_LOG_NAME_MAX) return 0;
  size_t i = 0;
  unsigned chars = 0;
  while (i < len) {
    unsigned char c = s[i];
    if (c < 0x20 || c == 0x7f || c == '[' || c == ']' ||
        c == '"' || c == '\\' || c == '<' || c == '>')
      return 0;
    size_t step = 1;
    if (c < 0x80) step = 1;
    else if ((c & 0xe0) == 0xc0 && c >= 0xc2) step = 2;
    else if ((c & 0xf0) == 0xe0) step = 3;
    else if ((c & 0xf8) == 0xf0 && c <= 0xf4) step = 4;
    else return 0;
    if (i + step > len) return 0;
    for (size_t k = 1; k < step; k++) {
      if ((s[i + k] & 0xc0) != 0x80) return 0;
    }
    i += step;
    if (++chars > LX06_LOG_NAME_CHARS) return 0;
  }
  return chars > 0;
}

/* Read an optional custom display name for Web88 log tracking from the bounded
 * script header: `# LX06-LOG-NAME: <display name>`. */
static void app_log_name(const unsigned char *header, size_t size,
                         char out[LX06_LOG_NAME_MAX + 1]) {
  static const char marker[] = "# LX06-LOG-NAME:";
  const size_t prefix = sizeof(marker) - 1;
  out[0] = 0;
  if (!header || !size) return;
  if (size > LX06_LOG_NAME_HEADER) size = LX06_LOG_NAME_HEADER;
  for (size_t start = 0; start < size && header[start];) {
    size_t end = start;
    while (end < size && header[end] && header[end] != '\n') end++;
    if ((end < size || size < LX06_LOG_NAME_HEADER) && end - start >= prefix &&
        !memcmp(header + start, marker, prefix)) {
      size_t first = start + prefix, last = end;
      while (first < last && (header[first] == ' ' || header[first] == '\t')) first++;
      while (last > first && (header[last - 1] == ' ' || header[last - 1] == '\t' ||
                              header[last - 1] == '\r')) last--;
      if (app_log_name_valid(header + first, last - first)) {
        memcpy(out, header + first, last - first);
        out[last - first] = 0;
      }
      return;
    }
    if (end == size || !header[end]) break;
    start = end + 1;
  }
}

#endif
