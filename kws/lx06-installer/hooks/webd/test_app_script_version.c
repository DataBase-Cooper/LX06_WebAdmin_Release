#include "app-script-version.h"
#include <assert.h>
#include <stdio.h>

static void check(const char *header, const char *expected) {
  char value[LX06_SCRIPT_VERSION_MAX + 1];
  app_script_version((const unsigned char *)header, strlen(header), value);
  assert(strcmp(value, expected) == 0);
}

int main(int argc, char **argv) {
  check("#!/bin/sh\n# LX06-SCRIPT-VERSION: V20261202-sh66\ntrue\n", "V20261202-sh66");
  check("# LX06-SCRIPT-VERSION:\tV20280229-sh67  \r\n", "V20280229-sh67");
  check("# LX06-SCRIPT-VERSION: V20261202-sh66", "V20261202-sh66");
  check("#!/bin/sh\n# ordinary script\n", "");
  check("# LX06-SCRIPT-VERSION: V20270229-sh67\n", "");
  check("# LX06-SCRIPT-VERSION: V20261202-sh066\n", "");
  check("# LX06-SCRIPT-VERSION: V20261202-sh66\"\n", "");
  check("# LX06-SCRIPT-VERSION: V20261202-sh66\n# LX06-SCRIPT-VERSION: V20261203-sh67\n", "");
  unsigned char header[LX06_SCRIPT_VERSION_HEADER];
  memset(header, 'x', sizeof(header));
  static const char declaration[] = "# LX06-SCRIPT-VERSION: V20261202-sh66";
  size_t at = sizeof(header) - sizeof(declaration);
  header[at] = '\n';
  memcpy(header + at + 1, declaration, sizeof(declaration) - 1);
  char value[LX06_SCRIPT_VERSION_MAX + 1];
  app_script_version(header, sizeof(header), value);
  assert(value[0] == 0);
  if (argc > 1) {
    for (int i = 2; i < argc; i++) {
      FILE *file = fopen(argv[i], "rb");
      assert(file);
      size_t size = fread(header, 1, sizeof(header), file);
      fclose(file);
      app_script_version(header, size, value);
      assert(strcmp(value, argv[1]) == 0);
    }
  }
  return 0;
}
