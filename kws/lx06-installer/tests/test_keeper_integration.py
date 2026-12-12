"""LX06 本地入口回归；不联网、不运行刷机脚本、不接触设备。

Windows 调用：wsl.exe -d Debian -- env LX06_TEST_SCRATCH=<scratch的WSL路径>
  python3 -m unittest discover -s tests -p test_keeper_integration.py -v
测试数据/可执行文件全部留在显式 scratch 下，并由 TemporaryDirectory 回收。
"""
import importlib.util
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import time
import unittest

ROOT = Path(__file__).resolve().parents[1]
SCRATCH = Path(os.environ.get("LX06_TEST_SCRATCH", tempfile.gettempdir()))


def source(rel):
    return (ROOT / rel).read_text(encoding="utf-8")


def function(text, name):
    """按相邻顶层函数取段，避免把其他函数的合法 system() 算到执行入口。"""
    import re
    match = re.search(r"^static [^\n]+\b" + name + r"\([^\n]*\)\s*\{", text, re.M)
    if not match:
        raise AssertionError("missing function: " + name)
    end = text.find("\n}", match.end())
    if end < 0:
        raise AssertionError("unterminated function: " + name)
    return text[match.start():end + 2]


class EntryContracts(unittest.TestCase):
    def test_web_execution_is_not_a_root_shell(self):
        text = source("hooks/webd/webd.c")
        run = function(text, "run_app_profile")
        self.assertIn("LK_START", run)
        self.assertIn("lk_call", run)
        self.assertNotIn("sh -c", run)
        self.assertNotIn("execl", run)
        self.assertIn("lk_split_args", run)
        for name in ("deploy_rollback", "h_apps_uninstall"):
            code = function(text, name)
            self.assertNotIn("system(", code)
            self.assertNotIn("execl(", code)
            self.assertNotIn("timeout_dash_t_probe", code)
        self.assertIn("app_declared_uninstall(script)", function(text, "h_apps_uninstall"))
        self.assertNotIn("robust_watchdog(", text)
        self.assertNotIn("kill((pid_t)(-pid)", function(text, "kill_app"))

    def test_keeper_is_not_a_system_rebooter(self):
        code = source("hooks/robust/health-keeper.sh")
        self.assertNotIn("reboot -f", code)
        self.assertIn("exec /usr/bin/lx06-keeper daemon", code)
        init = source("hooks/robust/lx06-keeper.init")
        self.assertIn("/usr/bin/lx06-keeper", init)
        self.assertNotIn("robust-sysctl", init)
        self.assertNotIn("pstore-dump", init)
        self.assertNotIn("reboot", init)

    def test_launch_is_root_setup_only(self):
        launch = source("hooks/init-launch.sh")
        self.assertNotIn("ssh-watch.sh", launch)
        self.assertNotIn("ramfs，", launch)
        self.assertNotIn("sh /data/init.sh </dev/null", launch)
        self.assertIn("--auto", launch)
        self.assertIn("exec /bin/sh /data/init.sh", launch)
        entry = source("hooks/init.sh")
        self.assertIn("exec /usr/bin/lx06-keeper start startup.sh --auto --timeout 0", entry)
        self.assertLess(entry.index("exec /usr/bin/lx06-keeper"), entry.index("user_startup()"))
        user = source("hooks/robust/lx06-user.init")
        self.assertIn("START=60", user)
        self.assertIn("init-launch.sh", user)
        self.assertNotIn("respawn", user)

    def test_no_firmware_build_is_required_by_local_tests(self):
        self.assertIn("keeper_client.h", source("scripts/build_unified.sh"))
        build = source("scripts/build_ssh_base.sh")
        for marker in ("S55lx06-keeper", "S60lx06-user", "S70lx06-watchdog", "lx06-watchdog.sh", "patch_user_boot.py"):
            self.assertIn(marker, build)
        self.assertNotIn('"    ( sh /usr/lib/lx06/init-launch.sh', build)


class ArgumentParsing(unittest.TestCase):
    def test_arguments_are_literal_and_bounded(self):
        SCRATCH.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory(prefix="lx06-args-", dir=SCRATCH) as tmp:
            p = Path(tmp)
            c = p / "args.c"
            c.write_text(r'''
#define _GNU_SOURCE
#include <stdio.h>
#include "keeper_args.h"
int main(int argc, char **argv) {
    struct lk_request q = {0};
    q.argc = 2;
    if (argc != 2 || lk_split_args(argv[1], &q) != 0) return 2;
    for (unsigned i=2; i<q.argc; ++i) printf("[%s]\n", q.argv[i]);
    return 0;
}
''', encoding="utf-8")
            binary = p / "args"
            subprocess.run(["gcc", "-std=c99", "-Wall", "-Wextra", "-Werror", "-I", str(ROOT / "hooks/robust"), str(c), "-o", str(binary)], check=True, capture_output=True)
            out = subprocess.run([str(binary), 'one "two words" \'\' ; $(touch marker)'], capture_output=True, text=True, timeout=3)
            self.assertEqual(out.returncode, 0, out.stderr)
            self.assertEqual(out.stdout, "[one]\n[two words]\n[]\n[;]\n[$(touch]\n[marker)]\n")
            self.assertFalse((p / "marker").exists())
            for invalid in ('"unterminated', 'trailing\\', 'x' * 512, ' '.join(['x'] * 15)):
                bad = subprocess.run([str(binary), invalid], capture_output=True, timeout=3)
                self.assertEqual(bad.returncode, 2)


class BootPatching(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        path = ROOT / "scripts/patch_user_boot.py"
        spec = importlib.util.spec_from_file_location("patch_user_boot", path)
        cls.mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(cls.mod)

    def test_old_root_user_launches_are_disabled_idempotently(self):
        boot = "boot() {\n    /data/init.sh </dev/null >/dev/null 2>&1 &\n    ( sh /usr/lib/lx06/init-launch.sh >/dev/null 2>&1 & )\n}\n"
        patched = self.mod.disable_user_launches(boot)
        self.assertNotIn("/data/init.sh </dev/null", patched)
        self.assertEqual(self.mod.disable_user_launches(patched), patched)
        self.assertIn(": #", patched)

    def test_rc_local_compound_entry_is_neutralised(self):
        rc = '# comment line\n\n[ -f "/data/init.sh" ] && sh /data/init.sh >/dev/null 2>&1 &\n\nexit 0\n'
        patched = self.mod.disable_user_launches(rc)
        self.assertNotIn("sh /data/init.sh", patched)
        self.assertIn(": # User code runs only through S60 lx06-user + keeper.", patched)
        self.assertIn("exit 0\n", patched)
        self.assertEqual(self.mod.disable_user_launches(patched), patched)

    def test_unrecognised_root_launch_fails_closed(self):
        for text in (
            "if true; then sh /data/init.sh & fi\n",
            'if true; then sh "/data/init.sh" & fi\n',
            "if true; then '/data/init.sh' & fi\n",
            'USER_STARTUP="/data/init.sh"\nsh "$USER_STARTUP" &\n',
        ):
            with self.subTest(text=text), self.assertRaises(ValueError):
                self.mod.disable_user_launches(text)

    def test_non_launch_references_and_vendor_services_survive(self):
        text = "cp /lx06-init.sh /data/init.sh\nsh /usr/lib/lx06/ssh.sh\n# /data/init.sh is a template\nexit 0\n"
        self.assertEqual(self.mod.disable_user_launches(text), text)


class LaunchSafety(unittest.TestCase):
    def test_symlink_is_rejected_before_template_copy(self):
        SCRATCH.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory(prefix="lx06-seed-", dir=SCRATCH) as tmp:
            p = Path(tmp)
            data = p / "data"
            data.mkdir()
            outside = p / "must-not-be-created"
            (data / "init.sh").symlink_to(outside)
            template = p / "template.sh"
            template.write_text("#!/bin/sh\nexit 0\n")
            text = source("hooks/init-launch.sh").replace("/data", str(data))
            text = text.replace("/lx06-init.sh", str(template))
            result = subprocess.run(["dash", "-c", text], capture_output=True, text=True, timeout=3)
            self.assertNotEqual(result.returncode, 0)
            self.assertFalse(outside.exists(), "root seeding followed an untrusted symlink")

    def test_directory_target_is_rejected_and_not_followed(self):
        SCRATCH.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory(prefix="lx06-seedd-", dir=SCRATCH) as tmp:
            p = Path(tmp)
            data = p / "data"
            data.mkdir()
            outside = p / "must-not-be-overwritten"
            outside.write_text("sentinel")
            target_dir = data / "init.sh"
            target_dir.mkdir()
            (target_dir / "link").symlink_to(outside)
            template = p / "template.sh"
            template.write_text("#!/bin/sh\nexit 0\n")
            text = source("hooks/init-launch.sh").replace("/data", str(data))
            text = text.replace("/lx06-init.sh", str(template))
            result = subprocess.run(["dash", "-c", text], capture_output=True, text=True, timeout=3)
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(outside.read_text(), "sentinel", "root seeding followed a directory target")


class StartupLock(unittest.TestCase):
    def test_entire_init_d_loop_runs_once_under_parallel_entry(self):
        SCRATCH.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory(prefix="lx06-boot-", dir=SCRATCH) as tmp:
            p = Path(tmp)
            bindir, tasks = p / "bin", p / "init.d"
            bindir.mkdir()
            tasks.mkdir()
            (bindir / "id").write_text("#!/bin/sh\nprintf '61000\\n'\n")
            (bindir / "id").chmod(0o755)
            output = p / "executions"
            (tasks / "finite.sh").write_text("#!/bin/sh\nprintf 'ran\\n' >> '" + str(output) + "'\n")
            text = source("hooks/init.sh").replace("/data/init.d", str(tasks)).replace("/tmp/lx06-user-startup.once", str(p / "once")).replace("sleep 1", ":")
            script = p / "init.sh"
            script.write_text(text)
            env = dict(os.environ, PATH=str(bindir) + ":" + os.environ["PATH"])
            children = [subprocess.Popen(["dash", str(script)], env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) for _ in range(8)]
            try:
                for proc in children:
                    self.assertEqual(proc.wait(timeout=5), 0)
                deadline = time.monotonic() + 3
                while not output.exists() and time.monotonic() < deadline:
                    time.sleep(0.02)
                time.sleep(0.15)
                self.assertEqual(output.read_text().splitlines(), ["ran"])
            finally:
                for proc in children:
                    if proc.poll() is None:
                        proc.kill()
                        proc.wait()

    def test_all_changed_shell_sources_parse(self):
        for rel in ("hooks/init.sh", "hooks/init-launch.sh", "hooks/robust/health-keeper.sh", "hooks/robust/lx06-keeper.init", "hooks/robust/lx06-user.init", "hooks/robust/lx06-watchdog.sh", "hooks/robust/lx06-watchdog.init", "scripts/build_keeper.sh", "scripts/build_ssh_base.sh", "scripts/build_unified.sh"):
            shell = "bash" if rel.startswith("scripts/") else "dash"
            with self.subTest(file=rel):
                result = subprocess.run([shell, "-n", str(ROOT / rel)], capture_output=True, text=True, timeout=5)
                self.assertEqual(result.returncode, 0, result.stderr)


class AutostartGate(unittest.TestCase):
    def _run(self, tmp, flag_value):
        tmp = Path(tmp)
        data = tmp / "data"
        (data / "lx06").mkdir(parents=True)
        marker = tmp / "init-called"
        (data / "init.sh").write_text("#!/bin/sh\ntouch '" + str(marker) + "'\nexit 0\n")
        if flag_value is not None:
            (data / "lx06" / "autostart").write_text(flag_value)
        # Exercise the real gate, with every device path confined to this
        # fixture. An existing mico directory also bounds the background job.
        mico = tmp / "mico"
        mico.mkdir()
        text = source("hooks/init-launch.sh")
        text = text.replace("/tmp/mico_aivs_lab", str(mico))
        text = text.replace("/dev/snd", str(tmp / "sound-absent"))
        text = text.replace("/lx06-init.sh", str(tmp / "template-absent"))
        text = text.replace("/data", str(data))
        result = subprocess.run(["dash", "-c", text], capture_output=True, text=True, timeout=3)
        return result, marker

    def test_gate_follows_switch(self):
        for value, expect_call in ((None, True), ("on\n", True), ("on", True), ("off\n", False), ("garbage\n", False), ("", False)):
            with self.subTest(flag=value):
                SCRATCH.mkdir(parents=True, exist_ok=True)
                with tempfile.TemporaryDirectory(prefix="lx06-gate-", dir=SCRATCH) as tmp:
                    result, marker = self._run(tmp, value)
                    self.assertEqual(result.returncode, 0, result.stderr)
                    self.assertEqual(marker.exists(), expect_call)


class Watchdog(unittest.TestCase):
    def _fixture(self, p):
        binp = p / "bin"
        binp.mkdir()
        data = p / "data"
        (data / "lx06").mkdir(parents=True)
        ctl = p / "probe-ctl"
        ctl.write_text("fail")
        probe = ("#!/bin/sh\n"
                 "[ -f '" + str(ctl) + "' ] && [ \"$(cat '" + str(ctl) + "')\" = fail ] && exit 1\n"
                 "exit 0\n")
        (binp / "curl").write_text(probe)
        (binp / "nc").write_text(probe)
        (binp / "timeout").write_text("#!/bin/sh\nshift 2\nexec \"$@\"\n")
        (binp / "lx06-keeper").write_text("#!/bin/sh\n[ \"$1:$2\" = log:crash ] || exit 2\ncat >/dev/null\n")
        rebootlog = p / "reboot.log"
        (binp / "reboot").write_text(
            "#!/bin/sh\necho \"reboot $* [$(cat '" + str(data / "lx06" / "autostart") + "' 2>/dev/null)]\" >> '" + str(rebootlog) + "'\n")
        for f in binp.iterdir():
            f.chmod(0o755)
        text = source("hooks/robust/lx06-watchdog.sh")
        text = text.replace("/data/lx06", str(data / "lx06"))
        text = text.replace("/usr/bin/lx06-keeper", str(binp / "lx06-keeper"))
        text = text.replace('sleep "$STEP"', "sleep 0.05")
        script = p / "watchdog.sh"
        script.write_text(text)
        return script, ctl, rebootlog

    def _env(self, script):
        return dict(os.environ, PATH=str(script.parent / "bin") + ":" + os.environ["PATH"])

    def test_dead_probes_reboot_with_switch_off_persisted(self):
        SCRATCH.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory(prefix="lx06-wdt-", dir=SCRATCH) as tmp:
            p = Path(tmp)
            script, ctl, rebootlog = self._fixture(p)
            proc = subprocess.Popen(["dash", str(script)], env=self._env(script), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            try:
                deadline = time.monotonic() + 15
                while not rebootlog.exists() and time.monotonic() < deadline:
                    time.sleep(0.05)
                self.assertTrue(rebootlog.exists(), "watchdog did not reboot within 15s of dead probes")
                line = rebootlog.read_text().splitlines()[0]
                self.assertTrue(line.startswith("reboot -f [off]"), line)
                self.assertEqual((p / "data" / "lx06" / "autostart").read_text(), "off\n")
            finally:
                proc.kill()
                proc.wait()

    def test_recovering_probes_do_not_reboot(self):
        SCRATCH.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory(prefix="lx06-wdtr-", dir=SCRATCH) as tmp:
            p = Path(tmp)
            script, ctl, rebootlog = self._fixture(p)
            proc = subprocess.Popen(["dash", str(script)], env=self._env(script), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            try:
                time.sleep(0.4)
                self.assertFalse(rebootlog.exists(), "rebooted before recovery (only ~8 bad ticks)")
                ctl.write_text("ok")
                time.sleep(0.8)
                self.assertFalse(rebootlog.exists(), "rebooted after probes recovered")
            finally:
                proc.kill()
                proc.wait()

    def test_watchdog_contract(self):
        code = source("hooks/robust/lx06-watchdog.sh")
        self.assertIn("reboot -f", code)
        self.assertIn("timeout -t 3 nc", code)
        i_flag = code.find(".autostart.tmp")
        i_reboot = code.rfind("reboot -f")
        self.assertTrue(0 < i_flag < i_reboot, "switch must be persisted before reboot")
        init = source("hooks/robust/lx06-watchdog.init")
        self.assertIn("START=70", init)
        self.assertIn("lx06-watchdog.sh", init)
        self.assertIn("respawn", init)


if __name__ == "__main__":
    unittest.main()
