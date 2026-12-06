"""Verify the native arbitration-winner producer and the Web mailbox consumer."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

PROJECT = Path(__file__).resolve().parents[1]
HOOKS = PROJECT / "hooks"


@unittest.skipUnless(os.name == "posix", "requires a Linux C compiler")
class OfficialBindingRoute(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.dir = tempfile.TemporaryDirectory(prefix="official-bind-route-")
        cls.addClassCleanup(cls.dir.cleanup)
        cls.root = Path(cls.dir.name)
        cls.apps = cls.root / "apps"
        cls.apps.mkdir()
        cls.bind = cls.root / "bind"
        cls.event = cls.root / "signal"
        cls.switch = cls.root / "switch"
        cls.native_wake = cls.root / "native-wake"
        for name in ("before.sh", "after.sh", "x" * 61 + ".sh"):
            (cls.apps / name).write_text("#!/bin/sh\n# LX06-OFFICIALWAKEUP: on\nexit 0\n")
        defs = {
            "LX06_OFFICIAL_BIND_PATH": cls.bind,
            "LX06_OFFICIAL_BIND_EVENT": cls.event,
            "LX06_OFFICIAL_SWITCH_PATH": cls.switch,
            "LX06_OFFICIAL_FILE": cls.switch,
            "LX06_BIND_APPS": cls.apps,
            "APPPERSIST": cls.apps,
            "LX06_NATIVE_EVENT": cls.native_wake,
            "LX06_SESSION_FILE": cls.root / "session.owner",
            "LX06_IDLE_EPOCH_FILE": cls.root / "idle.epoch",
        }
        cls.flags = ["gcc", "-std=gnu11", "-DLX06_SCRIPTS_ALLOWED_EXTERNAL=1",
                     "-I", str(HOOKS / "xiaoai")]
        cls.flags += [f'-D{key}="{path}"' for key, path in defs.items()]
        web = (HOOKS / "webd/webd.c").read_text(encoding="utf-8")
        consumer = web[web.index("static void lx06_bind_poll(void)"):
                       web.index("static void ww_dispatch(")]
        cls.build("consume", r'''
#define _GNU_SOURCE
#include <stdarg.h>
#include <sys/stat.h>
#define LX06_STATBUF struct stat
#define LX06_FSTAT fstat
static int lx06_scripts_allowed(void) { return 1; }
#include "official-bind.h"
static const char *lx06_dispatch_source = "local";
static void ww_log(const char *format, ...) { (void)format; }
static int lx06_stop_official_tts(void) { return 0; }
static int lx06_launch_script(const char *id, const char *phrase, const char *source) {
    puts(id);
    puts(phrase);
    puts(source);
    return 0;
}
static int lx06_listen_spawn(const char *id, const char *source) {
    puts(id);
    puts("listen");
    puts(source);
    return 0;
}
''' + consumer + "\nint main(void) { lx06_bind_poll(); return 0; }\n")
        cls.build("produce", r'''
#define _GNU_SOURCE
#define LX06_NATIVE_BIND_SELFTEST
static int lx06_scripts_allowed(void) { return 1; }
#define syslog ignored_syslog
#include "native-wake-bridge.c"
void ignored_syslog(int priority, const char *format, ...) { (void)priority; (void)format; }
static void candidate(void *context, unsigned event, float angle) {
    (void)context; (void)angle;
    if (event == 1) mdspeech_submission();
}
static int stock(void *context, unsigned event, float angle) {
    (void)context; (void)angle;
    printf("stock %u\n", event);
    return 0;
}
static void packet(unsigned flags,const void *pcm,int size,unsigned offset,void *extra) {
    (void)extra;
    printf("wuw %u %d %u %u\n",flags,size,offset,((const unsigned char *)pcm)[0]);
}
int main(int argc, char **argv) {
    callback = candidate;
    stock_mdspeech_winner = stock;
    upload_wuw = packet;
    unsigned char pcm[320] = {42};
    forward_wake(NULL, 1, 0.0f);
    if (argc == 1) mdspeech_winner(NULL, 1, 0.0f);
    else if (!strcmp(argv[1],"bound-audio")) {
        forward_wuw(1,pcm,sizeof(pcm),10,NULL);
        mdspeech_winner(NULL,1,0.0f);
    } else if (!strcmp(argv[1],"late-audio")) {
        mdspeech_winner(NULL,1,0.0f);
        forward_wuw(1,pcm,sizeof(pcm),10,NULL);
    } else if (!strcmp(argv[1],"unbind-audio")) {
        forward_wuw(1,pcm,sizeof(pcm),10,NULL);
        if (lx06_official_bind_clear_at(LX06_OFFICIAL_BIND_PATH)) return 2;
        mdspeech_winner(NULL,1,0.0f);
    } else if (!strcmp(argv[1],"ordinary-audio")) {
        forward_wuw(1,pcm,sizeof(pcm),10,NULL);
        puts("before winner");
        mdspeech_winner(NULL,1,0.0f);
    }
    printf("stream %d\n", stream_allowed);
    return 0;
}
''')
        finish = web[web.index("static int lx06_finish_previous_binding("):
                     web.index("static void h_ww_official_bind(")]
        cls.build("finish", r'''
#define _GNU_SOURCE
#include <time.h>
#include "session-owner.h"
static int64_t lk_now_ms(void) {
    struct timespec now;
    clock_gettime(CLOCK_MONOTONIC,&now);
    return (int64_t)now.tv_sec*1000+now.tv_nsec/1000000;
}
''' + finish + "\nint main(int n, char **argv) { return n!=2 || lx06_finish_previous_binding(argv[1])!=0; }\n")
        subprocess.run(cls.flags + [str(HOOKS / "xiaoai/session-run.c"), "-o", str(cls.root / "session-run")],
                       check=True, capture_output=True)

    @classmethod
    def build(cls, name, source):
        src = cls.root / f"{name}.c"
        src.write_text(source, encoding="utf-8")
        subprocess.run(cls.flags + [str(src), "-ldl", "-pthread", "-o", str(cls.root / name)],
                       check=True, capture_output=True)

    def setUp(self):
        for path in (self.event, self.event.with_suffix(".tmp"), self.event.with_suffix(".webd"),
                     self.native_wake):
            path.unlink(missing_ok=True)
        self.bind.write_text("before.sh\n")
        self.switch.write_text("1\n")

    def command(self, name, *args):
        return subprocess.check_output([str(self.root / name), *args], timeout=3, text=True).splitlines()

    def test_candidate_without_local_win_has_no_mailbox(self):
        self.assertEqual(self.command("produce", "remote-winner"), ["stream 1"])
        self.assertFalse(self.event.exists())
        self.assertEqual(self.command("consume"), [])

    def test_confirmed_route_keeps_original_id(self):
        self.assertEqual(self.command("produce"), ["stream 0"])
        self.assertEqual(self.event.read_bytes(), b"before.sh\n")
        self.assertEqual(self.command("consume"), ["before.sh", "小爱同学", "official"])
        self.assertFalse(self.event.exists())
        self.assertEqual(self.command("consume"), [])

    def test_rebound_or_disabled_route_drops_captured_wake(self):
        for switch, binding in (("1", "after.sh"), ("0", "before.sh")):
            with self.subTest(switch=switch, binding=binding):
                self.setUp()
                self.assertEqual(self.command("produce"), ["stream 0"])
                self.bind.write_text(binding + "\n")
                self.switch.write_text(switch + "\n")
                self.assertEqual(self.command("consume"), [])
                self.assertFalse(self.event.exists())
                self.assertEqual(self.bind.read_text(), binding + "\n")

    def test_maximum_script_id_round_trips(self):
        name = "x" * 61 + ".sh"
        self.bind.write_text(name + "\n")
        self.assertEqual(self.command("produce"), ["stream 0"])
        self.assertEqual(self.command("consume"), [name, "小爱同学", "official"])

    def test_unsafe_wake_mailbox_does_not_launch_or_block(self):
        unrelated = self.root / "unrelated"
        unrelated.write_text("before.sh\n")
        self.event.symlink_to(unrelated)
        self.assertEqual(self.command("consume"), [])
        self.assertEqual(unrelated.read_text(), "before.sh\n")
        os.mkfifo(self.event)
        self.assertEqual(self.command("consume"), [])
        for contents, mode in ((b"before.sh\n", 0o666), (b"before.sh\x00\n", 0o644),
                               (b"before.sh\n\n", 0o644), (b"before.sh", 0o644)):
            self.event.write_bytes(contents)
            self.event.chmod(mode)
            self.assertEqual(self.command("consume"), [])

    def test_failed_publication_hands_confirmed_wake_back_to_stock(self):
        target = self.root / "blocked-publication"
        target.write_text("unchanged")
        self.event.with_suffix(".tmp").symlink_to(target)
        self.assertEqual(self.command("produce"), ["stock 1", "stream 1"])
        self.assertFalse(self.event.exists())
        self.assertEqual(target.read_text(), "unchanged")
        self.assertEqual(self.native_wake.read_text(), "official 1 1\n")

    def test_rebinding_drains_only_the_former_bound_session(self):
        runner = self.root / "session-run"
        with subprocess.Popen([str(runner), "run", "before.sh", "/bin/sh", "-c",
                               "printf 'ready\\n'; exec sleep 10"],
                              stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True) as session:
            try:
                self.assertEqual(session.stdout.readline(), "ready\n")
                self.assertEqual(self.command("finish", "after.sh"), [])
                self.assertIsNone(session.poll())
                self.assertEqual(self.command("finish", "before.sh"), [])
                session.wait(timeout=3)
                self.assertEqual(subprocess.run([str(runner), "busy"], timeout=3).returncode, 1)
            finally:
                if session.poll() is None:
                    session.terminate()
                    session.wait(timeout=3)

    def test_bound_winner_keeps_early_and_late_keyword_audio_out_of_stock(self):
        for sequence in ("bound-audio", "late-audio"):
            with self.subTest(sequence=sequence):
                self.assertEqual(self.command("produce", sequence), ["stream 0"])
                self.assertEqual(self.event.read_text(), "before.sh\n")
                self.event.unlink()

    def test_unbound_and_fallback_winner_get_real_stock_keyword_audio(self):
        self.assertEqual(self.command("produce", "unbind-audio"),
                         ["wuw 1 320 10 42", "stock 1", "stream 1"])
        self.assertFalse(self.event.exists())
        self.assertEqual(self.command("produce", "ordinary-audio"),
                         ["wuw 1 320 10 42", "before winner", "stock 1", "stream 1"])


if __name__ == "__main__":
    unittest.main()
