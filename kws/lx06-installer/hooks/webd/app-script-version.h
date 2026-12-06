#ifndef LX06_APP_SCRIPT_VERSION_H
#define LX06_APP_SCRIPT_VERSION_H

#include <stddef.h>
#include <string.h>

#define LX06_SCRIPT_VERSION_MAX 20
#define LX06_SCRIPT_VERSION_HEADER 8192

static int app_script_version_valid(const unsigned char *version, size_t len) {
  if (len < 13 || len > LX06_SCRIPT_VERSION_MAX || version[0] != 'V' ||
      (memcmp(version + 9, "-rc", 3) && memcmp(version + 9, "-sh", 3)) ||
      version[12] < '1' || version[12] > '9')
    return 0;
  for (size_t i = 1; i < 9; i++)
    if (version[i] < '0' || version[i] > '9') return 0;
  for (size_t i = 12; i < len; i++)
    if (version[i] < '0' || version[i] > '9') return 0;
  unsigned year = 0;
  for (size_t i = 1; i <= 4; i++) year = 10 * year + (version[i] - '0');
  unsigned month = 10 * (version[5] - '0') + (version[6] - '0');
  unsigned day = 10 * (version[7] - '0') + (version[8] - '0');
  static const unsigned month_days[] = {31,28,31,30,31,30,31,31,30,31,30,31};
  if (!year || !month || month > 12 || !day) return 0;
  unsigned leap = month == 2 && year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);
  return day <= month_days[month - 1] + leap;
}

/* Read one declaration from the same bounded header used for script flags. */
static void app_script_version(const unsigned char *header, size_t size,
                               char out[LX06_SCRIPT_VERSION_MAX + 1]) {
  static const char marker[] = "# LX06-SCRIPT-VERSION:";
  const size_t prefix = sizeof(marker) - 1;
  const unsigned char *found = NULL;
  size_t found_len = 0;
  out[0] = 0;
  if (size > LX06_SCRIPT_VERSION_HEADER) size = LX06_SCRIPT_VERSION_HEADER;
  for (size_t start = 0; start < size && header[start];) {
    size_t end = start;
    while (end < size && header[end] && header[end] != '\n') end++;
    if ((end < size || size < LX06_SCRIPT_VERSION_HEADER) && end - start >= prefix &&
        !memcmp(header + start, marker, prefix)) {
      size_t first = start + prefix, last = end;
      while (first < last && (header[first] == ' ' || header[first] == '\t')) first++;
      while (last > first && (header[last - 1] == ' ' || header[last - 1] == '\t' ||
                              header[last - 1] == '\r')) last--;
      if (found || !app_script_version_valid(header + first, last - first)) return;
      found = header + first;
      found_len = last - first;
    }
    if (end == size || !header[end]) break;
    start = end + 1;
  }
  if (found) {
    memcpy(out, found, found_len);
    out[found_len] = 0;
  }
}
#endif
