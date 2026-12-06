"""Local loopback TCP acceptance of production listen/accept/select scheduling.

Never starts webd_main. Only maintenance/audio *boundaries* are synthetic;
this is not device LAN, maintenance-side-effect or acoustic acceptance.
Run under Linux/WSL with TMPDIR explicitly set to Hermes scratch.
"""
import json
import os
from pathlib import Path
import re
import shlex
import subprocess
import tempfile
import unittest
import test_online_upgrade_package as fixtures
from test_online_upgrade_socket import webd_harness_link_args

ROOT = Path(__file__).resolve().parents[1]


class TCPUploadTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.source = Path(os.environ.get('OTA_TCP_SOURCE', ROOT / 'hooks/webd/webd.c'))
        source = cls.source.read_text()
        if 'static void webd_loop_step(' not in source or 'static int webd_listen(' not in source:
            raise AssertionError('production listen/select loop has no callable isolated boundary')
        main = source.split('int webd_main(void) {', 1)[1]
        if 'webd_loop_step(lfd, &callbacks);' not in main or 'webd_listen(&sa)' not in main:
            raise AssertionError('webd_main must use the tested production boundaries')
        if '-DNDEBUG' in os.environ.get('OTA_TEST_CFLAGS', ''):
            raise AssertionError('harness assertions must not be disabled')
        scratch = fixtures.SCRATCH.resolve()
        if 'hermes/cache/scratch' not in scratch.as_posix():
            raise AssertionError('TMPDIR must explicitly resolve to Hermes scratch')
        cls.work = tempfile.TemporaryDirectory(prefix='lx06-tcp-ota-', dir=scratch)
        cls.addClassCleanup(cls.work.cleanup)
        cls.base = Path(cls.work.name)
        cls.session = cls.base / 'sessions'
        cls.binary = cls.base / 'tcp-test'
        vendor = ROOT / 'hooks/unified/dropbear-2017.75'
        cc = shlex.split(os.environ.get('OTA_TEST_CC', 'gcc'))
        flags = shlex.split(os.environ.get('OTA_TEST_CFLAGS', '-O2'))
        subprocess.run(cc + flags + [
            '-ffunction-sections', '-fdata-sections', '-Wl,--gc-sections',
            '-Wl,--wrap=fopen,--wrap=fopen64,--wrap=open,--wrap=open64',
            '-Wl,--wrap=select,--wrap=__select64,--wrap=read,--wrap=bind,--wrap=connect',
            '-DARGTYPE=4', '-DOTA_VERIFY_LIBRARY',
            '-DOTA_TCP_SOURCE="' + str(cls.source) + '"',
            '-DSESSFILE="' + str(cls.session) + '"',
            '-DRUNLOGDIR="' + str(cls.base) + '"',
            '-I' + str(ROOT / 'hooks/webd'), '-I' + str(vendor),
            '-I' + str(ROOT / 'hooks/robust'),
            '-I' + str(vendor / 'libtomcrypt/src/headers'),
            str(ROOT / 'tests/ota_tcp_loop_harness.c'),
            *webd_harness_link_args(),
            '-o', str(cls.binary)], check=True)
        fixture = fixtures.PackageTests(); fixture.setUp()
        try:
            result = fixture.build()
            if result.returncode:
                raise AssertionError(result.stderr)
            cls.package = cls.base / 'synthetic.lx06ota'
            cls.package.write_bytes(fixture.output.read_bytes())
        finally:
            fixture.doCleanups()

    def run_tcp(self, mode, package=None, timeout=15):
        self.session.write_text('test-session\n')
        runner = shlex.split(os.environ.get('OTA_TEST_RUNNER', ''))
        try:
            p = subprocess.run(runner + [str(self.binary), mode, str(package or self.package)],
                               capture_output=True, timeout=timeout, cwd=self.base)
        except subprocess.TimeoutExpired as exc:
            self.fail('production loop blocked: ' + (exc.stderr or b'').decode(errors='replace'))
        self.assertEqual(p.returncode, 0, p.stderr.decode(errors='replace'))
        head, body = p.stdout.split(b'\r\n\r\n', 1)
        self.assertEqual(int(head.split()[1]), 200)
        result = json.loads(body)
        self.assertTrue(result['verified'])
        # 单级契约（webd.c verify-v1 响应）：校验通过即 install_ready，
        # 安装由 /api/upgrade/install 另行发起。
        self.assertTrue(result['install_ready'])
        self.assertTrue(result['authenticated'])
        metrics = dict((k, int(v)) for k, v in re.findall(r'(\w+)=(\d+)', p.stderr.decode()))
        self.assertGreater(metrics['audio'], 0)
        self.assertGreater(metrics['watchdog'], 0)
        self.assertEqual(metrics['watchdog'], metrics['sweep'])
        print(mode, metrics, flush=True)
        return metrics

    def test_headers_body_same_read(self):
        self.run_tcp('combined')

    def test_every_header_byte_and_fragmented_body(self):
        self.run_tcp('split')

    def test_concurrent_upload_409_ordinary_request_200(self):
        self.run_tcp('concurrent')

    def test_tcp_reset_releases_owner_then_reupload(self):
        self.assertEqual(self.run_tcp('reset')['reset_reads'], 1)

    def test_real_60_second_idle_expiry_then_reupload(self):
        self.assertGreaterEqual(self.run_tcp('idle', timeout=80)['idle_ms'], 60000)

    def test_continuously_ready_upload_does_not_starve_callbacks(self):
        m = self.run_tcp('fairness')
        self.assertGreaterEqual(m['busy_ms'], 5000)
        self.assertLess(m['audio_gap_ms'], 500)
        self.assertGreaterEqual(m['reap'], 2)

    def test_real_eintr_never_reads_stale_ready_set(self):
        self.run_tcp('eintr', timeout=3)

    def test_real_ebadf_never_reads_stale_ready_set(self):
        self.run_tcp('select-error', timeout=3)


if __name__ == '__main__':
    unittest.main()
