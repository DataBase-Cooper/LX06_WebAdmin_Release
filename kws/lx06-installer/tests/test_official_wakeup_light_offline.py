"""Execute the production wakeup.sh in a synthetic chroot, not stock ASR/LED.

Linux root/CAP_SYS_CHROOT required. No device, network, account, or live paths.
These tests characterize delivered events; they do not invent a 闭嘴 event.
"""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import time
import unittest

ROOT = Path(__file__).resolve().parents[1]


@unittest.skipUnless(os.name == 'posix' and os.geteuid() == 0,
                     'requires Linux root and chroot capability')
class OfficialWakeupLight(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(prefix='official-light-', dir=os.environ.get('TMPDIR'))
        self.root = Path(self.tmp.name)
        for directory in ('bin', 'usr/bin', 'tmp', 'dev', 'data/wakeword'):
            (self.root / directory).mkdir(parents=True, exist_ok=True)
        # Synthetic regular file: bounded commands only, never the host /dev.
        (self.root / 'dev/null').touch()
        self.copy_binary('/bin/dash')
        (self.root / 'bin/sh').symlink_to('dash')
        shutil.copyfile(ROOT / 'hooks/xiaoai/wakeup.sh', self.root / 'wakeup.sh')
        (self.root / 'data/wakeword/official_xiaoai').write_text('1\n')
        self.stub('logger', ':')
        self.stub('micocfg_model', 'printf "LX06\\n"')
        self.stub('cat', 'while IFS= read -r line; do printf "%s\\n" "$line"; done < "$1"')
        self.stub('nice', 'shift; exec "$@"')
        self.stub('show_led', 'printf "show %s\\n" "$1" >> /trace; printf "%s\\n" "$LED_PARENT" >> /owners')
        self.stub('shut_led', 'printf "shut %s\\n" "$1" >> /trace; printf "%s\\n" "$LED_PARENT" >> /owners')
        self.stub('wpa_cli', 'printf "wpa_state=COMPLETED\\n"')
        self.stub('grep', 'while IFS= read -r line; do case "$line" in *wpa_state=COMPLETED*) exit 0;; esac; done; exit 1')
        self.stub('ubus', 'printf "ubus %s\\n" "$*" >> /trace')
        self.stub('voip_helper', ':', 'usr/bin')

    def copy_binary(self, binary):
        paths = [binary]
        output = subprocess.check_output(['ldd', binary], text=True)
        for line in output.splitlines():
            for token in line.split():
                if token.startswith('/') and Path(token).is_file():
                    paths.append(token)
        for path in paths:
            dest = self.root / path.lstrip('/')
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(path, dest)
            dest.chmod(0o755)

    def stub(self, name, body, directory='bin'):
        file = self.root / directory / name
        file.write_text('#!/bin/sh\n' + body + '\n')
        file.chmod(0o755)

    def event(self, name, *args):
        subprocess.run(['/usr/sbin/chroot', str(self.root), '/bin/sh', '/wakeup.sh', name, *args],
                       check=True, timeout=5, env={'PATH': '/usr/bin:/bin'})
        # The production ready handler launches a background voip command;
        # assertions below only consume the synchronous show/shut calls.
        trace = self.root / 'trace'
        return [line for line in trace.read_text().splitlines()
                if line.startswith(('show ', 'shut '))] if trace.exists() else []

    def tearDown(self):
        self.tmp.cleanup()

    def test_actual_lx06_event_handlers_show_and_ready_commands(self):
        self.assertEqual(self.event('bf'), ['show 1'])
        self.assertEqual(self.event('think'), ['show 1', 'show 2'])
        self.assertEqual(self.event('speek'), ['show 1', 'show 2', 'show 3'])
        self.assertEqual(self.event('ready'), ['show 1', 'show 2', 'show 3',
                                               'show 11', 'shut 2', 'shut 11'])

    def test_duplicate_ready_repeats_commands_without_session_owner(self):
        self.event('ready', '101')
        self.assertEqual(self.event('ready', '101'),
                         ['show 11', 'shut 2', 'shut 11'] * 2)
        self.assertEqual((self.root / 'owners').read_text().splitlines(),
                         ['wakeup.sh'] * 6)

    def test_late_ready_after_new_speaking_still_issues_cleanup(self):
        # These numbers are LED position arguments, NOT session IDs. The
        # script accepts no identity by which to fence a late event.
        self.event('ready', '101')
        self.event('bf', '202')
        self.event('think', '202')
        self.event('speek', '202')
        rows = self.event('ready', '101')
        self.assertEqual(rows, ['show 11', 'shut 2', 'shut 11',
                                'show 1', 'show 2', 'show 3',
                                'show 11', 'shut 2', 'shut 11'])
        self.assertEqual(set((self.root / 'owners').read_text().splitlines()),
                         {'wakeup.sh'})

    def test_delayed_ready_can_run_after_new_thinking_event(self):
        os.mkfifo(self.root / 'sleep_gate')
        self.stub('sleep', ': > /sleep_waiting; IFS= read -r token < /sleep_gate')
        process = subprocess.Popen(['/usr/sbin/chroot', str(self.root), '/bin/sh',
                                    '/wakeup.sh', 'ready_delay'],
                                   env={'PATH': '/usr/bin:/bin'})
        try:
            deadline = time.monotonic() + 3
            while not (self.root / 'sleep_waiting').exists():
                self.assertLess(time.monotonic(), deadline)
                self.assertIsNone(process.poll())
                time.sleep(.01)
            self.assertEqual(self.event('think'), ['show 2'])
            with (self.root / 'sleep_gate').open('w') as gate:
                gate.write('release\n')
            self.assertEqual(process.wait(timeout=3), 0)
            self.assertEqual(self.event('continous_md_end'),
                             ['show 2', 'show 11', 'shut 2', 'shut 11'])
        finally:
            if process.poll() is None:
                process.kill()
                process.wait(timeout=3)

    def test_end_event_variants_and_reordered_ready(self):
        self.event('speek')
        self.assertEqual(self.event('continous_md_end'), ['show 3'])
        self.assertEqual(self.event('stop'), ['show 3', 'shut 9'])
        self.assertEqual(self.event('bf_end'), ['show 3', 'shut 9', 'shut 1', 'show 11'])
        self.assertEqual(self.event('ready'), ['show 3', 'shut 9', 'shut 1', 'show 11',
                                              'show 11', 'shut 2', 'shut 11'])
        self.assertEqual(self.event('bf_end')[-2:], ['shut 1', 'show 11'])

    def test_ready_is_not_gated_and_shut_up_is_not_a_shell_event(self):
        (self.root / 'data/wakeword/official_xiaoai').write_text('0\n')
        self.assertEqual(self.event('bf'), [])
        self.assertEqual(self.event('ready'), ['show 11', 'shut 2', 'shut 11'])
        self.assertEqual(self.event('闭嘴'), ['show 11', 'shut 2', 'shut 11'])


if __name__ == '__main__':
    unittest.main()
