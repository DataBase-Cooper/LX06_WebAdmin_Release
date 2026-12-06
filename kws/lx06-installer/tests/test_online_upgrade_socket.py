"""Production receive/expiry seam on real socketpairs, no webd initialization.

Run on Linux/WSL; TMPDIR must point to Hermes scratch. The C driver includes
webd.c and drives actual conns[] slots. No duplicate HTTP receiver or flash.
"""
import json
import os
from pathlib import Path
import re
import runpy
import shlex
import subprocess
import tempfile
import unittest
import test_online_upgrade_package as fixtures

ROOT = Path(__file__).resolve().parents[1]

def webd_harness_link_args():
    # Both socket harnesses include webd.c and dispatch ordinary HTTP requests.
    # Link its actual route dependencies using the firmware build's source list.
    compiler = runpy.run_path(str(ROOT / 'scripts/parallel_compiler.py'))
    sources = compiler['component_inputs']('webd')['sources']
    omitted = {'hooks/webd/webd.c', 'hooks/webd/webd_standalone.c',
               'hooks/robust/shim225.c', 'hooks/robust/stat225_shim.c'}
    return ['-DLX06_NATIVE_TARGET_SETTINGS=1', '-DLX06_NATIVE_TOKEN_SETTINGS=1',
            '-I' + str(ROOT / 'hooks/webd/native-settings'),
            '-I' + str(ROOT / 'runtime/dialogue-core/bridge'),
            '-I' + str(ROOT / 'runtime/doubao/src'),
            *(str(ROOT / s) for s in sources if s not in omitted),
            '-lssl', '-lcrypto', '-lm']


class SocketUploadTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        source = (ROOT / 'hooks/webd/webd.c').read_text()
        if 'static void conn_receive_ready(' not in source:
            raise AssertionError('production socket receive block has no callable seam')
        cls.work = tempfile.TemporaryDirectory(prefix='lx06-socket-ota-', dir=fixtures.SCRATCH)
        cls.addClassCleanup(cls.work.cleanup)
        cls.base = Path(cls.work.name)
        cls.session = cls.base / 'sessions'
        cls.binary = cls.base / 'socket-test'
        vendor = ROOT / 'hooks/unified/dropbear-2017.75'
        cc = shlex.split(os.environ.get('OTA_TEST_CC', 'gcc'))
        flags = shlex.split(os.environ.get('OTA_TEST_CFLAGS', '-O2'))
        subprocess.run(cc + flags + [
            '-ffunction-sections', '-fdata-sections', '-Wl,--gc-sections',
            '-Wl,--wrap=malloc,--wrap=calloc,--wrap=realloc,--wrap=fopen',
            '-DARGTYPE=4', '-DOTA_VERIFY_LIBRARY',
            '-DSESSFILE="' + str(cls.session) + '"',
            '-DRUNLOGDIR="' + str(cls.base) + '"',
            '-I' + str(vendor), '-I' + str(ROOT / 'hooks/robust'),
            '-I' + str(vendor / 'libtomcrypt/src/headers'),
            str(ROOT / 'tests/ota_socket_harness.c'),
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

    def run_socket(self, mode, package=None, expected=200):
        self.session.write_text('test-session\n')
        runner = shlex.split(os.environ.get('OTA_TEST_RUNNER', ''))
        p = subprocess.run(runner + [str(self.binary), mode, str(package or self.package)],
                           capture_output=True, timeout=90, cwd=self.base)
        self.assertEqual(p.returncode, 0, p.stderr.decode(errors='replace'))
        head, body = p.stdout.split(b'\r\n\r\n', 1)
        self.assertEqual(int(head.split()[1]), expected)
        result = json.loads(body)
        if expected == 200:
            self.assertTrue(result['verified'])
            # 单级契约（webd.c verify-v1 响应）：校验通过即 install_ready，
            # 与 /api/upgrade/install 的 install-v1 请求相互独立。
            self.assertTrue(result['install_ready'])
            self.assertTrue(result['authenticated'])
        metrics = dict((k, int(v)) for k, v in re.findall(
            r'(max_alloc|max_buffer|stream|heap_requested)=(\d+)', p.stderr.decode()))
        self.assertLessEqual(metrics['max_alloc'], 16385)
        self.assertLessEqual(metrics['max_buffer'], 16384)
        self.assertLessEqual(metrics['stream'], 8192)
        return result, metrics

    def test_headers_and_body_share_one_production_read(self):
        self.run_socket('combined')

    def test_idle_expiry_releases_ownership_and_slot(self):
        source = (ROOT / 'hooks/webd/webd.c').read_text()
        self.assertTrue('static void conn_expire_idle(long now)' in source,
                        'production idle sweep has no callable seam')
        self.run_socket('idle')

    def test_header_delimiter_and_fields_split_across_reads(self):
        self.run_socket('split')

    def test_large_header_grows_without_losing_bytes(self):
        self.run_socket('long-header')

    def test_second_upload_409_and_ordinary_fragmented_request_200(self):
        self.run_socket('concurrent')

    def test_disconnect_releases_owner_and_allows_reupload(self):
        self.run_socket('disconnect')

    def test_logout_during_upload_and_between_uploads_then_relogin(self):
        self.run_socket('revoke')

    def test_auth_precedes_ownership_and_large_body_allocation(self):
        self.run_socket('auth')

    def test_40mib_rootfs_has_bounded_application_allocations(self):
        fixture = fixtures.PackageTests(); fixture.setUp()
        try:
            with fixture.rootfs.open('r+b') as f:
                f.truncate(40 * 1024 * 1024)
            result = fixture.build()
            self.assertEqual(result.returncode, 0, result.stderr)
            small, small_metrics = self.run_socket('combined')
            large, large_metrics = self.run_socket('combined', fixture.output)
            self.assertEqual(large['rootfs_size'], 40 * 1024 * 1024)
            for key in ('max_alloc', 'max_buffer', 'stream', 'heap_requested'):
                self.assertEqual(small_metrics[key], large_metrics[key])
            print('socket memory small=' + str(small_metrics) + ' large=' + str(large_metrics))
        finally:
            fixture.doCleanups()


if __name__ == '__main__':
    unittest.main()
