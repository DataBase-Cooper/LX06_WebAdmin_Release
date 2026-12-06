"""Exercise the real wake-state reader and authenticated response offline."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time
import unittest

ROOT = Path(__file__).resolve().parents[1]


@unittest.skipUnless(os.name == "posix", "uses the production POSIX wake-state lock")
class ResultRetentionTest(unittest.TestCase):
    def test_complete_long_states_and_training_liveness(self):
        import fcntl

        source = (ROOT / "hooks/webd/webd.c").read_text(encoding="utf-8")

        def section(first, last):
            start = source.index(first)
            return source[start:source.index(last, start)]

        json_fields = section("static int app_json_hex(", "static void app_http_error(")
        escape = section("static size_t json_escape(", "/* --- 路由处理 --- */")
        state_io = section("static int ww_state_format(", "/* 配置变更后重启监听守护")
        endpoint = section("static int ww_recording_active(void) {", "/* GET /api/wakeword/rec?")
        endpoint = endpoint.replace("/tmp/lx06-ww-mutate.lock", "mutate.lock").replace("/tmp/ww-record-lock", "record-lock")
        code = r"""
#define _GNU_SOURCE
#include <ctype.h>
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/file.h>
#include <time.h>
#include <unistd.h>
#define LX06_STATBUF struct stat
#define LX06_STAT stat
#define LX06_FSTAT fstat
#define WWSTATE "state.json"
#define WW_STATE_CAP 768
static int ww_name_ok(const char *word){return !strcmp(word,"小智小智");}
static void send_json(int fd,const char *json){(void)fd;puts(json);}
""" + json_fields + escape + state_io + endpoint + r"""
int main(int argc,char **argv){
    if(argc == 2)ww_state_write("error","小智小智",0,argv[1]);
    h_ww_state(1);
    return 0;
}
"""
        with tempfile.TemporaryDirectory() as wd:
            root = Path(wd)
            c = root / "harness.c"
            exe = root / "harness"
            c.write_text(code, encoding="utf-8")
            subprocess.run(["gcc", "-Wall", "-Werror", str(c), "-o", str(exe)], check=True)

            def response(*args):
                p = subprocess.run([str(exe), *args], cwd=root, check=True, capture_output=True)
                return json.loads(p.stdout)

            state = root / "state.json"
            self.assertEqual(response()["status"], "idle")
            detail = "录音已保存，第3条与其他录音差异过大。" * 8
            payload = {"status": "done", "word": "小智小智", "test": 0, "detail": detail}
            encoded = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode()
            self.assertGreater(len(encoded), 300)
            self.assertLess(len(encoded), 768)
            state.write_bytes(encoded)
            old = time.time() - 300
            os.utime(state, (old, old))
            self.assertEqual(response(), payload)

            payload["status"] = "training"
            state.write_text(json.dumps(payload, ensure_ascii=False), encoding="utf-8")
            os.utime(state, (old, old))
            with (root / "mutate.lock").open("wb") as lock:
                fcntl.flock(lock, fcntl.LOCK_EX)
                self.assertEqual(response(), payload)
            error = response()
            self.assertEqual((error["status"], error["word"]), ("error", "小智小智"))

            valid = json.dumps(payload, ensure_ascii=False).encode()
            for broken in (valid[:-1], valid + b"\0", valid + b" " * 768):
                state.write_bytes(broken)
                self.assertEqual(response()["status"], "error")
            message = '请重录 "第3条" \n 原来路径 \\'
            self.assertEqual(response(message)["detail"], message)


if __name__ == "__main__":
    unittest.main()
