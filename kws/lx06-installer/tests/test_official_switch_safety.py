"""Exercise the production official-switch handler with isolated POSIX files."""
import os
import shlex
from pathlib import Path
import subprocess
import tempfile
import unittest

SOURCE = Path(__file__).resolve().parents[1] / 'hooks/webd/webd.c'


class OfficialSwitchSafety(unittest.TestCase):
    def test_handler(self):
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
#include <dirent.h>
#include <sys/wait.h>
#define WWBASE "data/wakeword"
static int gates, status, fail_write, fail_rename;
static ssize_t checked_write(int fd, const void *p, size_t n) {
  if (fail_write == 2) _exit(77);
  if (fail_write) { errno = EIO; return -1; }
  return write(fd, p, n);
}
static int checked_rename(const char *a, const char *b) {
  if (fail_rename) { errno = EIO; return -1; }
  return rename(a, b);
}
static void ww_kws_gate(int on) { if (on) gates++; }
#define ww_log(...) ((void)0)
static int app_json_str(const char *body, const char *key, char *out, size_t size) {
  (void)key; snprintf(out, size, "%s", body); return 0;
}
static void app_http_error(int fd, int code, const char *msg) {
  (void)fd; (void)msg; status = code;
}
static void send_json(int fd, const char *body) {
  (void)fd; status = strstr(body, "\"ok\":true") ? 200 : -1;
}
#define write checked_write
#define rename checked_rename
'''
        code += function('static int ww_official_read(void)') + '\n'
        code += function('static int ww_official_apply(int on, int persist)') + '\n'
        code += function('static void h_ww_official(int fd, const char *body)') + '\n'
        code = code.replace('/tmp/xiaoai-agent/route.default', 'route.default')
        code += r'''
#undef write
#undef rename
static void require(int condition, const char *msg) {
  if (!condition) { fprintf(stderr, "FAIL: %s\n", msg); exit(1); }
}
static void put(const char *path, const char *text) {
  int fd = open(path, O_WRONLY|O_CREAT|O_TRUNC, 0600);
  require(fd >= 0, "fixture open");
  require(write(fd, text, strlen(text)) == (ssize_t)strlen(text), "fixture write");
  require(close(fd) == 0, "fixture close");
}
static void content(const char *path, const char *expected) {
  char buf[100] = {0}; int fd = open(path, O_RDONLY);
  require(fd >= 0, "read open"); ssize_t n = read(fd, buf, sizeof(buf)-1);
  require(n >= 0 && strcmp(buf, expected) == 0, "file content preserved");
  require(close(fd) == 0, "read close");
}
static int temp_count(void) {
  DIR *d = opendir(WWBASE); struct dirent *e; int n = 0;
  require(d != NULL, "open temp directory");
  while ((e = readdir(d))) if (!strncmp(e->d_name, "official_xiaoai.tmp.", 20)) n++;
  require(closedir(d) == 0, "close temp directory"); return n;
}
int main(void) {
  const char *tmp = WWBASE "/official_xiaoai.tmp";
  const char *sw = WWBASE "/official_xiaoai";
  struct stat st;
  require(ww_official_read() == 1 && ww_official_apply(1, 0) == 0, "startup");
  require(access("data", F_OK) != 0 && gates == 1, "startup does not create DATA");
  require(mkdir("data", 0700) == 0, "mkdir data");
  h_ww_official(0, "0"); require(status == 200 && ww_official_read() == 0 && gates == 2, "normal off");
  h_ww_official(0, "1"); require(status == 200 && ww_official_read() == 1 && gates == 3, "normal on");
  require(lstat(tmp, &st) != 0 && errno == ENOENT, "successful tmp removed");
  put(tmp, "KEEP");
  h_ww_official(0, "0");
  require(status == 200 && gates == 4, "stale regular does not block");
  content(tmp, "KEEP"); content(sw, "0");
  h_ww_official(0, "1"); require(status == 200 && gates == 5, "restore on");
  require(unlink(tmp) == 0, "remove fixture");
  put("victim", "VICTIM"); require(symlink("../../victim", tmp) == 0, "symlink fixture");
  h_ww_official(0, "0");
  require(status == 200 && gates == 6, "stale symlink does not block");
  require(lstat(tmp, &st) == 0 && S_ISLNK(st.st_mode), "symlink preserved");
  content("victim", "VICTIM"); content(sw, "0");
  require(unlink(tmp) == 0, "remove symlink fixture");
  h_ww_official(0, "1"); require(status == 200 && gates == 7, "restore on");
  put(WWBASE "/official_xiaoai.tmp.ABC123", "STALE");
  require(symlink("../../victim", WWBASE "/official_xiaoai.tmp.DEF456") == 0, "nonce symlink fixture");
  require(temp_count() == 2, "stale nonce fixtures");
  fail_write = 1; h_ww_official(0, "0"); fail_write = 0;
  require(status == 500 && gates == 7, "write failure rejected");
  content(sw, "1"); require(temp_count() == 2, "write failure cleanup");
  fail_rename = 1; h_ww_official(0, "0"); fail_rename = 0;
  require(status == 500 && gates == 7, "rename failure rejected");
  content(sw, "1"); require(temp_count() == 2, "rename failure cleanup");
  h_ww_official(0, "0"); require(status == 200 && gates == 8, "recovery"); content(sw, "0");
  require(temp_count() == 2, "stale nonce entries retained");
  content(WWBASE "/official_xiaoai.tmp.ABC123", "STALE");
  require(lstat(WWBASE "/official_xiaoai.tmp.DEF456", &st) == 0 && S_ISLNK(st.st_mode), "nonce symlink retained");
  content("victim", "VICTIM");
  pid_t child = fork(); require(child >= 0, "fork crash fixture");
  if (child == 0) { fail_write = 2; h_ww_official(0, "1"); _exit(78); }
  int ws = 0; require(waitpid(child, &ws, 0) == child && WIFEXITED(ws) && WEXITSTATUS(ws) == 77, "injected crash");
  content(sw, "0"); require(temp_count() == 3, "crash leaves one own temp");
  h_ww_official(0, "1"); require(status == 200 && gates == 9, "recovery after crash");
  content(sw, "1"); require(temp_count() == 3, "crash temp not deleted");
  content(WWBASE "/official_xiaoai.tmp.ABC123", "STALE"); content("victim", "VICTIM");
  require(unlink(sw) == 0 && symlink("../../victim", sw) == 0, "switch symlink fixture");
  h_ww_official(0, "0"); require(status == 200 && gates == 10, "switch symlink replaced");
  require(lstat(sw, &st) == 0 && S_ISREG(st.st_mode), "switch is regular");
  content(sw, "0"); content("victim", "VICTIM");
  return 0;
}
'''
        with tempfile.TemporaryDirectory(dir=os.environ.get('LX06_TEST_SCRATCH')) as td:
            root = Path(td)
            (root / 'harness.c').write_text(code, encoding='utf-8')
            cc = shlex.split(os.environ.get('CC', 'gcc'))
            runner = shlex.split(os.environ.get('LX06_TEST_RUNNER', ''))
            build = subprocess.run(cc + ['-std=c11', '-Wall', '-Wextra', '-Werror', str(root/'harness.c'), '-o', str(root/'harness')], capture_output=True, text=True)
            self.assertEqual(build.returncode, 0, build.stderr)
            run = subprocess.run(runner + [str(root/'harness')], cwd=root, capture_output=True, text=True, timeout=10)
            self.assertEqual(run.returncode, 0, run.stdout + run.stderr)


if __name__ == '__main__':
    unittest.main()
