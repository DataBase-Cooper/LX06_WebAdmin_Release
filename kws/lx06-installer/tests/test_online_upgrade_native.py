"""Native verifier uses exactly the host package adversarial corpus (Linux/WSL)."""
import os
from pathlib import Path
import shlex
import subprocess
import tempfile
import unittest
from test_online_upgrade_package import PackageTests, SCRATCH

ROOT = Path(__file__).resolve().parents[1]


class NativePackageTests(PackageTests):
    @classmethod
    def setUpClass(cls):
        source = ROOT / 'hooks/upgrade/ota-verify.c'
        if not source.exists():
            raise AssertionError('native package verifier is not implemented')
        cls.work = tempfile.TemporaryDirectory(prefix='lx06-native-ota-', dir=SCRATCH)
        cls.addClassCleanup(cls.work.cleanup)
        cls.binary = Path(cls.work.name) / 'ota-verify'
        cc = shlex.split(os.environ.get('OTA_TEST_CC', 'gcc'))
        vendor = ROOT / 'hooks/unified/dropbear-2017.75'
        flags = shlex.split(os.environ.get('OTA_TEST_CFLAGS', '-O2 -Wall -Wextra -Werror'))
        subprocess.run(cc + flags + ['-DARGTYPE=4', '-I' + str(vendor),
            '-I' + str(vendor / 'libtomcrypt/src/headers'), str(source),
            str(vendor / 'libtomcrypt/src/hashes/sha2/sha256.c'), '-o', str(cls.binary)], check=True)

    def cli(self, *args):
        if args[0] != 'verify':
            return super().cli(*args)
        runner = shlex.split(os.environ.get('OTA_TEST_RUNNER', ''))
        return subprocess.run(runner + [str(self.binary), *map(str, args)],
                              capture_output=True, text=True, timeout=30)

    def test_pipe_verification(self):
        self.assert_ok(self.build())
        runner = shlex.split(os.environ.get('OTA_TEST_RUNNER', ''))
        result = subprocess.run(runner + [str(self.binary), 'verify', '-'],
            input=self.output.read_bytes(), capture_output=True, timeout=30)
        self.assertEqual(result.returncode, 0, result.stderr)
        result = subprocess.run(runner + [str(self.binary), 'verify', '-'],
            input=self.output.read_bytes()[:-1], capture_output=True, timeout=30)
        self.assertNotEqual(result.returncode, 0)


# Do not run the imported base test class a second time.
del PackageTests
if __name__ == '__main__':
    unittest.main()
