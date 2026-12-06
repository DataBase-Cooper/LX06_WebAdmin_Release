"""Exercise the Web wake history and diagnostics against isolated log files."""
from datetime import datetime, timedelta, timezone
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]


@unittest.skipUnless(os.name == "posix", "uses the production POSIX log reader")
class WakeHistoryTest(unittest.TestCase):
    def test_rotation_order_and_filtering(self):
        source = (ROOT / "hooks/webd/webd.c").read_text(encoding="utf-8")

        def section(first, last):
            start = source.index(first)
            return source[start:source.index(last, start)]

        name = section("static int ww_cjk3(", "/* Existing 2–6 character names")
        escape = section("static size_t json_escape(", "/* --- 路由处理 --- */")
        history = section("/* Wake history reads", "/* Retain terminal diagnostics")
        history = history.replace("/var/log/messages", "messages")
        code = r"""
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <math.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>
#define LX06_STATBUF struct stat
#define LX06_FSTAT fstat
#define WWLOGF "wake.log"
static void send_json(int fd,const char *body) { (void)fd; puts(body); }
""" + name + escape + history + "int main(int argc, char **argv) { (void)argv; if (argc == 1) h_ww_history(1); else ww_send_wake_log(1, 1); return 0; }\n"
        with tempfile.TemporaryDirectory(prefix="wake-history-") as wd:
            tmp = Path(wd)
            c, exe = tmp / "history.c", tmp / "history"
            c.write_text(code, encoding="utf-8")
            subprocess.run(["gcc", "-Wall", "-Wextra", "-Werror", str(c), "-o", str(exe)], check=True)
            now = datetime.now(timezone.utc).replace(microsecond=0)

            def get(*args):
                env = {**os.environ, "TZ": "UTC", "LC_ALL": "C"}
                response = subprocess.check_output([str(exe), *args], cwd=tmp, env=env)
                self.assertNotIn(b"private-script.sh", response)
                return json.loads(response)["events"]

            def iso(seconds):
                return (now + timedelta(seconds=seconds)).strftime("%Y-%m-%d %H:%M:%S")

            def native(seconds, message):
                date = (now + timedelta(seconds=seconds)).strftime("%b %e %H:%M:%S")
                return f"{date} lx06 mipns-xiaomi[123]: {message}\n"

            self.assertEqual(get(), [])
            (tmp / "messages.1").write_text(
                native(-12, "lx06-native: official event=1 angle=0.0") +
                native(-7, "lx06-native: local event=1 angle=0.0"), encoding="utf-8")
            (tmp / "messages").write_text(
                native(-5, "lx06-native: official event=1 唤醒词：小爱同学") +
                native(-3, "lx06-native: official event=10 angle=0.0") +
                native(-2, "other: lx06-native: official event=1 angle=0.0"), encoding="utf-8")
            (tmp / "wake.log.1").write_text(
                f"{iso(-8)} TRIGGER label=小智小智 action=RUN link=private-script.sh pid=21\n" +
                f"{iso(-4)} TRIGGER-SUPPRESS-SESSION label=贾维斯\n", encoding="utf-8")
            (tmp / "wake.log").write_text(
                f"{iso(-6)} TRIGGER label=豆包豆包 action=RESIDENT link=private-script.sh\n" +
                f"{iso(-4)} TRIGGER label=贾维斯 action=RUN-FAIL link=private-script.sh\n" +
                f"{iso(-3)} TRIGGER label=贾维斯 action=OFFICIAL-NATIVE\n" +
                f"{iso(-2)} TRIGGER label=bad action=RUN link=private-script.sh\n" +
                f"{iso(-1)} TRIGGER label=豆包豆包 action=RUN", encoding="utf-8")
            events = get()
            self.assertEqual([(e["word"], e["source"]) for e in events],
                             [("小爱同学", "official"), ("豆包豆包", "local"),
                              ("小智小智", "local"), ("小爱同学", "official")])
            self.assertEqual([e["time"] for e in events], [iso(i) for i in (-5,-6,-8,-12)])
            self.assertTrue(all(set(e) == {"time", "word", "source"} for e in events))
            (tmp / "wake.log").write_text(
                f"{iso(-3)} wake label=小智小智 score=0.210000\n" +
                f"{iso(-3)} TRIGGER-SUPPRESS-UNFENCED label=小智小智\n" +
                f"{iso(-3)} CLOUD-OK label=小智小智\n" +
                f"{iso(-2)} wake label=大头大头 score=0.211000\n" +
                f"{iso(-1)} TRIGGER-QUEUED label=豆包豆包 action=RUN link=private-script.sh\n",
                encoding="utf-8")
            latest = get("diagnostics")[:3]
            self.assertEqual([(e["word"], e["outcome"], e["reason"], e["cloud_confirmed"]) for e in latest],
                             [("豆包豆包", "queued", "", False), ("大头大头", "detected", "", False),
                              ("小智小智", "blocked", "capture", True)])
            with (tmp / "wake.log").open("a", encoding="utf-8") as log:
                log.write("DIAGNOSTICS-CLEARED\n")
            self.assertEqual(get("diagnostics"), [])
            self.assertTrue(get(), "clearing diagnostics must preserve the operational log")
            with (tmp / "wake.log").open("a", encoding="utf-8") as log:
                log.write(f"{iso(-1)} wake label=小智小智 score=0.210000\n")
            self.assertEqual([entry["word"] for entry in get("diagnostics")], ["小智小智"])
            repeated = "".join(f"{iso(-50+i)} TRIGGER label=小智小智 action=RUN link=run.sh\n"
                               for i in range(24))
            (tmp / "wake.log").write_text(repeated, encoding="utf-8")
            self.assertEqual(len(get()), 20)


if __name__ == "__main__":
    unittest.main()
