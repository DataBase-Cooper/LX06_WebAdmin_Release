"""Boot defaults must not create DATA; an explicit Web switch must survive restart."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

SOURCE = Path(__file__).resolve().parents[1] / 'hooks/webd/webd.c'


class WakeDataLayout(unittest.TestCase):
    def test_boot_default_user_persistence_and_write_failure(self):
        source = SOURCE.read_text(encoding='utf-8')
        def function(signature):
            start = source.index(signature)
            return source[start:source.index('\n}', start) + 2]
        code = r'''
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/stat.h>
#include <errno.h>
#define WWBASE "data/wakeword"
static int gates;
static void ww_kws_gate(int on) { if (on) gates++; }
#define ww_log(...) ((void)0)
'''
        code += function('static int ww_official_read(void)') + '\n'
        code += function('static int ww_official_apply(int on, int persist)')
        code = code.replace('/tmp/xiaoai-agent/route.default', 'route.default')
        code += r'''
int main(int argc, char **argv) {
  if (argc > 1) return ww_official_read() == (strcmp(argv[1], "on") == 0 ? 1 : 0) ? 0 : 9;
  if (ww_official_read() != 1 || ww_official_apply(1, 0) != 0) return 1;
  if (access("data", F_OK) == 0 || gates != 1) return 2;
  if (mkdir("data", 0755) || ww_official_apply(0, 1) != 0) return 3;
  if (ww_official_read() != 0 || gates != 2) return 4;
  if (access(WWBASE "/official_xiaoai.tmp", F_OK) == 0) return 5;
  if (system("./harness off") != 0) return 6;
  if (ww_official_apply(1, 1) != 0 || ww_official_read() != 1 || gates != 3) return 10;
  if (system("./harness on") != 0) return 11;
  /* Failure to persist must not report success or change the live gate. */
  if (rename("data", "saved") || close(open("data", O_CREAT|O_WRONLY, 0644))) return 7;
  if (ww_official_apply(1, 1) != -1 || gates != 3) return 8;
  return 0;
}
'''
        with tempfile.TemporaryDirectory(dir=os.environ.get('LX06_TEST_SCRATCH')) as td:
            root = Path(td)
            (root / 'harness.c').write_text(code, encoding='utf-8')
            build = subprocess.run(['gcc', '-std=c11', '-Wall', str(root/'harness.c'), '-o', str(root/'harness')], capture_output=True, text=True)
            self.assertEqual(build.returncode, 0, build.stderr)
            run = subprocess.run([str(root/'harness')], cwd=root, capture_output=True, text=True, timeout=10)
            self.assertEqual(run.returncode, 0, run.stdout + run.stderr)


if __name__ == '__main__':
    unittest.main()
