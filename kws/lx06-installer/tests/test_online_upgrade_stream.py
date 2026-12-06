"""The same hostile package corpus, fed to the real library in tiny chunks."""
import os
from pathlib import Path
import shlex
import subprocess
import tempfile
import unittest
from test_online_upgrade_package import PackageTests, SCRATCH
ROOT = Path(__file__).resolve().parents[1]

class StreamPackageTests(PackageTests):
    @classmethod
    def setUpClass(cls):
        if not (ROOT/'hooks/upgrade/ota-stream.h').exists():
            raise AssertionError('incremental verification API not implemented')
        cls.work = tempfile.TemporaryDirectory(prefix='lx06-stream-ota-', dir=SCRATCH)
        cls.addClassCleanup(cls.work.cleanup)
        cls.binary = Path(cls.work.name)/'stream'
        vendor = ROOT/'hooks/unified/dropbear-2017.75'
        cc = shlex.split(os.environ.get('OTA_TEST_CC', 'gcc'))
        flags = shlex.split(os.environ.get('OTA_TEST_CFLAGS', '-O2 -Wall -Wextra -Werror'))
        subprocess.run(cc + flags + ['-DARGTYPE=4', '-DOTA_VERIFY_LIBRARY', '-I'+str(vendor),
            '-I'+str(vendor/'libtomcrypt/src/headers'), str(ROOT/'hooks/upgrade/ota-verify.c'),
            str(ROOT/'tests/ota_stream_harness.c'),
            str(vendor/'libtomcrypt/src/hashes/sha2/sha256.c'), '-o', str(cls.binary)], check=True)

    def stream(self, path, chunk=31):
        runner = shlex.split(os.environ.get('OTA_TEST_RUNNER', ''))
        return subprocess.run(runner+[str(self.binary),str(chunk),str(path)], capture_output=True, text=True, timeout=30)

    def cli(self, *args):
        if args[0] == 'verify':
            return self.stream(args[1])
        return super().cli(*args)

    def test_arbitrary_chunk_boundaries(self):
        self.assert_ok(self.build())
        for chunk in (1,7,95,96,4095,4096,16384,65536):
            with self.subTest(chunk=chunk):
                self.assert_ok(self.stream(self.output,chunk))

    def test_library_has_bounded_state(self):
        # Measured by the production API, not a copy of its layout.
        # Large-body socket tests additionally check the HTTP receiver bound.
        self.assert_ok(self.build())
        self.assert_ok(self.stream(self.output,1))

    @unittest.skip('Filesystem paths are the CLI adapter responsibility; streaming accepts bytes')
    def test_reject_symlinks(self):
        pass

del PackageTests
if __name__ == '__main__': unittest.main()
