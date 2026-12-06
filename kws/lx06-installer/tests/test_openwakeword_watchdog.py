"""Exercise the production watchdog function with isolated procd inputs."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


WATCHDOG = Path(__file__).resolve().parents[1] / 'hooks/robust/lx06-watchdog.sh'


@unittest.skipUnless(shutil.which('dash'), 'requires a POSIX shell')
class OpenWakeWordWatchdogTests(unittest.TestCase):
    def run_case(self, running='true', memory=25000, enabled=0, busy=1, cloud=False,
                 fresh=False, retry=False):
        with tempfile.TemporaryDirectory() as tmp:
            d = Path(tmp)
            clock = d / 'uptime'
            clock.write_text('100.0 0.0\n')
            if cloud:
                (d / 'cloud').write_text('on\n')
            (d / 'health').write_text('79 110\n' if fresh else '79 99\n')
            script = WATCHDOG.read_text().split('\ncrash_note()', 1)[0]
            script = script.replace('/proc/uptime', str(clock))
            script = script.replace('/data/wakeword/cloud-verify', str(d / 'cloud'))
            detector = d / 'detect'
            detector.write_text(f'#!/bin/sh\n[ "$1" != --available-memory ] || echo {memory}\n'
                                f'[ "$1" = --available-memory ] || exit {enabled}\n')
            detector.chmod(0o755)
            advance_clock = f"printf '189.0 0.0\\n' >'{clock}'" if retry else ':'
            script += f"""
                OWW_STATE='{d}'
                OWW_DETECTOR='{detector}'
                unset LX06_WAKE_CLOUD_VERIFY
                exec 3>&1
                ubus() {{
                    case "$5" in
                        list) echo '{{}}';;
                        *) printf '%s %s\n' "$5" "$6" >&3;;
                    esac
                }}
                jsonfilter() {{ printf '%s\n' '{running}'; }}
                timeout() {{ return {busy}; }}
                logger() {{ :; }}
                watch_openwakeword
                echo after-first
                watch_openwakeword
                echo after-second
                {advance_clock}
                watch_openwakeword
                echo after-third
            """
            return subprocess.check_output(['dash'], input=script, text=True).splitlines()

    def test_frame_progress_and_pause_guards(self):
        expected = ['after-first', 'after-second', 'after-third']
        for guard in ({'fresh': True}, {'busy': 0}, {'running': ''},
                      {'busy': 124}, {'memory': 19000}, {'enabled': 1}):
            with self.subTest(guard=guard):
                self.assertEqual(self.run_case(**guard), expected)

    def test_stalled_service_is_signalled_once_and_throttled(self):
        self.assertEqual(self.run_case(retry=True), [
            'after-first',
            'signal {"name":"lx06wakeword","instance":"local-kws","signal":9}',
            'after-second', 'after-third',
        ])

    def test_registered_but_stopped_instance_is_spawned(self):
        self.assertEqual(self.run_case(running='false'), [
            'after-first', 'state {"name":"lx06wakeword","spawn":true}',
            'after-second', 'after-third',
        ])

    def test_retired_cloud_switch_no_longer_blocks_recovery(self):
        self.assertEqual(self.run_case(cloud=True), self.run_case())


if __name__ == '__main__':
    unittest.main()
