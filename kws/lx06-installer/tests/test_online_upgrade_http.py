"""Real webd receiver, isolated files and stdin/stdout transport; never a device."""
import json
import hashlib
import os
from pathlib import Path
import shlex
import subprocess
import tempfile
import unittest
import test_online_upgrade_package as fixtures
from test_online_upgrade_package import SCRATCH
ROOT = Path(__file__).resolve().parents[1]

class HttpUploadTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        src = (ROOT/'hooks/webd/webd.c').read_text()
        if 'ota_http_begin' not in src:
            raise AssertionError('streaming HTTP upload not implemented')
        cls.work = tempfile.TemporaryDirectory(prefix='lx06-http-ota-', dir=SCRATCH)
        cls.addClassCleanup(cls.work.cleanup)
        cls.base = Path(cls.work.name)
        cls.session = cls.base/'sessions'
        cls.session.write_text('test-session\n')
        cls.meminfo = cls.base/'meminfo'
        cls.binary = cls.base/'http'
        vendor = ROOT/'hooks/unified/dropbear-2017.75'
        cc = shlex.split(os.environ.get('OTA_TEST_CC', 'gcc'))
        flags = shlex.split(os.environ.get('OTA_TEST_CFLAGS', '-O2'))
        subprocess.run(cc+flags+['-ffunction-sections','-fdata-sections','-Wl,--gc-sections',
            '-Wl,--wrap=execl,--wrap=execv,--wrap=fopen,--wrap=fopen64',
            '-Wl,--wrap=system,--wrap=sync,--wrap=sleep',
            '-DARGTYPE=4','-DOTA_VERIFY_LIBRARY', '-DSESSFILE="'+str(cls.session)+'"',
            '-DOTA_MEMINFO_PATH="'+str(cls.meminfo)+'"', '-DRUNLOGDIR="'+str(cls.base)+'"',
            '-DOTA_LOCK_FILE="'+str(cls.base/'lock')+'"',
            '-DOTA_STATUS_FILE="'+str(cls.base/'status')+'"',
            '-I'+str(vendor), '-I'+str(ROOT/'hooks/robust'),
            '-I'+str(vendor/'libtomcrypt/src/headers'), str(ROOT/'tests/ota_http_harness.c'),
            str(ROOT/'hooks/upgrade/ota-verify.c'),
            str(vendor/'libtomcrypt/src/hashes/sha2/sha256.c'), '-o',str(cls.binary)],check=True)
        fixture = fixtures.PackageTests(); fixture.setUp()
        try:
            result = fixture.build()
            if result.returncode: raise AssertionError(result.stderr)
            cls.package = fixture.output.read_bytes()
        finally: fixture.doCleanups()

    def request(self, payload=None, cookie='test-session', origin='http://speaker',
                custom='verify-v1', length=None, mode=None, install=False,
                available_kb=131072):
        self.session.write_text('test-session\n')
        self.meminfo.write_text(f'MemAvailable: {available_kb} kB\n')
        data = self.package if payload is None else payload
        endpoint = 'install' if install else 'verify'
        hdr = (f'POST /api/upgrade/{endpoint} HTTP/1.1\r\nHost: speaker\r\n'
               f'Cookie: webd={cookie}\r\nOrigin: {origin}\r\n'
               f'X-LX06-Upgrade: {custom}\r\nContent-Type: application/octet-stream\r\n'
               f'Content-Length: {len(data) if length is None else length}\r\n\r\n').encode()
        runner=shlex.split(os.environ.get('OTA_TEST_RUNNER',''))
        env=os.environ.copy()
        if mode: env["OTA_TEST_"+mode]="1"
        p=subprocess.run(runner+[str(self.binary)],input=hdr+data,capture_output=True,timeout=90,env=env)
        self.assertEqual(p.returncode,0,p.stderr.decode())
        if not p.stdout: return None,None
        head,body=p.stdout.split(b'\r\n\r\n',1)
        return int(head.split()[1]),json.loads(body)

    def test_vendor_slot_reader_accepts_values_and_rejects_failed_reads(self):
        runner = shlex.split(os.environ.get('OTA_TEST_RUNNER', ''))
        for fixture in ('board', 'slot', 'diagnostic', 'nul', 'failed'):
            with self.subTest(fixture=fixture):
                env = {**os.environ, 'OTA_TEST_FW_ENV': fixture}
                result = subprocess.run(runner + [str(self.binary)], capture_output=True,
                                        timeout=10, env=env)
                self.assertEqual(result.returncode, 0, result.stderr.decode(errors='replace'))

    def test_upload_is_verified_without_flash_authorization(self):
        code,body=self.request()
        self.assertEqual(code,200)
        self.assertTrue(body['verified'])
        # 单级契约（webd.c verify-v1 响应）：校验通过即可安装；install 由
        # /api/upgrade/install（install-v1）另行发起，verify 本身不授权刷写。
        self.assertTrue(body['install_ready'])
        self.assertTrue(body['authenticated'])

    def test_install_preparation_reports_memory_rejection_before_second_upload(self):
        code, body = self.request(custom='verify-v2', available_kb=8000)
        self.assertEqual((code, body.get('error')), (503, 'insufficient_memory'))
        self.assertEqual((body['mem_available_kb'], body['mem_required_kb']), (8000, 10304))
        self.assertNotIn('receipt', body)
        # 128 MiB speakers with 12 MiB free should pass streaming verify-v2 (only 64 KiB buffered)
        code, body = self.request(custom='verify-v2', available_kb=12000)
        self.assertEqual(code, 200)
        self.assertTrue(body['verified'])
        self.assertIn('receipt', body)
        code, body = self.request(custom='verify-v1', available_kb=8000)
        self.assertEqual(code, 200)
        self.assertTrue(body['verified'])

    def test_unauthenticated_and_cross_origin_uploads_rejected(self):
        self.assertEqual(self.request(cookie='wrong')[0],401)
        self.assertEqual(self.request(origin='http://evil')[0],403)
        self.assertEqual(self.request(custom='')[0],403)

    def test_concurrent_cancelled_and_revoked_sessions(self):
        self.assertEqual(self.request(mode="CONFLICT")[0],200)
        self.assertEqual(self.request(mode="CANCEL")[0],200)
        self.assertEqual(self.request(mode="REVOKE")[0],401)

    def test_large_rootfs_uses_the_same_bounded_receiver(self):
        fixture = fixtures.PackageTests(); fixture.setUp()
        try:
            with fixture.rootfs.open('r+b') as f:
                f.truncate(40 * 1024 * 1024)
            result = fixture.build()
            self.assertEqual(result.returncode, 0, result.stderr)
            code, body = self.request(fixture.output.read_bytes())
            self.assertEqual(code, 200)
            self.assertEqual(body['rootfs_size'], 40 * 1024 * 1024)
        finally:
            fixture.doCleanups()

    def test_corrupt_short_and_oversized_uploads_rejected(self):
        bad=bytearray(self.package); bad[-1]^=1
        code, body = self.request(bytes(bad))
        self.assertEqual((code, body.get('error')), (422, 'package_integrity_failed'))
        self.assertEqual(self.request(self.package[:-1])[0],422)
        self.assertEqual(self.request(length=99999999)[0],413)
        self.assertEqual(self.request(length=99999999, custom='install-v1', install=True)[0], 413)
        self.assertNotEqual(self.request(self.package[:-1],length=len(self.package))[0],200)

    def test_install_requires_physical_memory_for_entire_staging(self):
        full_package_bytes = 47644672
        available_kb = (full_package_bytes + 1023) // 1024 + 16384 - 1
        code, body = self.request(b'', length=full_package_bytes, available_kb=available_kb,
                                  custom='install-v1', install=True)
        self.assertEqual(code, 503)
        self.assertEqual(body['error'], 'insufficient_memory')
        self.assertEqual(self.request(available_kb=8192)[0], 200)

    def test_install_cancels_staging_if_memory_drops_during_upload(self):
        code, body = self.request(available_kb=16384, mode='MEMORY_DROP')
        self.assertEqual(code, 503)
        self.assertEqual(body['error'], 'insufficient_memory')

    def stream_install(self, package, mode):
        for name in ('boot1.bin', 'system1.bin', 'committed', 'commit-try', 'rebooted', 'status', 'status.reject'):
            (self.base/name).unlink(missing_ok=True)
        self.session.write_text('test-session\nother-session\n')
        self.meminfo.write_text('MemAvailable: 30436 kB\n')
        runner = shlex.split(os.environ.get('OTA_TEST_RUNNER', ''))
        env = {**os.environ, 'OTA_TEST_STREAM': mode, 'OTA_TEST_PACKAGE': str(package)}
        result = subprocess.run(runner + [str(self.binary)], env=env, capture_output=True, timeout=90)
        self.assertEqual(result.returncode, 0, result.stderr.decode(errors='replace'))
        self.assertEqual(result.stdout.decode().strip(), mode)

    def test_stream_install_full_size_inside_speaker_memory_budget(self):
        fixture = fixtures.PackageTests()
        fixture.setUp()
        try:
            with fixture.kernel.open('r+b') as f:
                f.truncate(6 * 1024 * 1024)
            with fixture.rootfs.open('r+b') as f:
                f.truncate(47644672 - 4096 - 6 * 1024 * 1024)
            result = fixture.build()
            self.assertEqual(result.returncode, 0, result.stderr)
            for mode in ('slot-root-too-small', 'slot-boot-geometry', 'slot-shrinks', 'slot-boot-unequal', 'success'):
                with self.subTest(mode=mode):
                    self.stream_install(fixture.output, mode)
            for name, expected in (('boot1.bin', fixture.kernel), ('system1.bin', fixture.rootfs)):
                with (self.base/name).open('rb') as written, expected.open('rb') as source:
                    self.assertEqual(hashlib.file_digest(written, 'sha256').digest(),
                                     hashlib.file_digest(source, 'sha256').digest())
        finally:
            fixture.doCleanups()

    def test_stream_install_faults_cannot_commit(self):
        package = self.base/'small.lx06ota'
        package.write_bytes(self.package)
        for mode in ('preflight-memory', 'graceful-reject-no-rst', 'tamper', 'cancel', 'revoke', 'readback',
                     'slot-before', 'slot-after', 'wrong-session', 'expired', 'boot-id'):
            with self.subTest(mode=mode):
                self.stream_install(package, mode)

    def test_stream_install_resilience_and_bad_block_accounting(self):
        package = self.base/'small.lx06ota'
        package.write_bytes(self.package)
        for mode in ('post-upload-halfclose', 'commit-silent-fail-retry', 'commit-readback-retry'):
            with self.subTest(mode=mode):
                self.stream_install(package, mode)
        # 39.85 MiB rootfs fits raw 40 MiB mtd5, but exceeds 39.75 MiB usable after 2 NAND bad blocks
        fixture = fixtures.PackageTests(); fixture.setUp()
        try:
            with fixture.rootfs.open('r+b') as f:
                f.truncate(40 * 1024 * 1024 - 128 * 1024)
            result = fixture.build()
            self.assertEqual(result.returncode, 0, result.stderr)
            self.stream_install(fixture.output, 'bad-blocks-reject')
        finally:
            fixture.doCleanups()

    def test_public_version_reports_mounted_slot_and_current_boot_without_fw_env(self):
        runner = shlex.split(os.environ.get('OTA_TEST_RUNNER', ''))
        for fixture, slot, boot_id in (('boot0', 'boot0', '11111111-1111-1111-1111-111111111111'),
                                       ('boot1', 'boot1', '11111111-1111-1111-1111-111111111111'),
                                       ('invalid', 'boot0', '')):
            with self.subTest(fixture=fixture):
                env = {**os.environ, 'OTA_TEST_BOOT_STATUS': fixture}
                result = subprocess.run(runner + [str(self.binary)], capture_output=True, env=env, timeout=10)
                self.assertEqual(result.returncode, 0, result.stderr.decode(errors='replace'))
                head, body = result.stdout.split(b'\r\n\r\n', 1)
                self.assertIn(b'Cache-Control: no-store', head)
                self.assertEqual(json.loads(body)['running_slot'], slot)
                self.assertEqual(json.loads(body)['boot_id'], boot_id)

if __name__=='__main__': unittest.main()
