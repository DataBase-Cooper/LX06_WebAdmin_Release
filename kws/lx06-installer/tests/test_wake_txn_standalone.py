#!/usr/bin/env python3
"""Offline synthetic process-crash tests; never points at device/user data."""
import os, pathlib, subprocess, sys, tempfile, unittest

ENGINE = pathlib.Path(__file__).with_name('wake_txn_standalone.py')

def run(root, op, crash=''):
    return subprocess.run([sys.executable, str(ENGINE), op, str(root), crash],
                          text=True, capture_output=True)

class RecoveryTest(unittest.TestCase):
    def fixture(self):
        t = tempfile.TemporaryDirectory(prefix='wake-txn-', dir='/dev/shm')
        self.addCleanup(t.cleanup)
        p = pathlib.Path(t.name)
        (p/'old-model').write_bytes(b'model\x00original')
        (p/'config').write_bytes(b'old config\nunknown=keep\n')
        (p/'unknown').write_bytes(b'never touch\x00')
        return p

    def check(self, p):
        self.assertEqual((p/'unknown').read_bytes(), b'never touch\x00')
        self.assertEqual((p/'old-model' if (p/'old-model').exists() else p/'new-model').read_bytes(), b'model\x00original')
        self.assertIn((p/'config').read_bytes(), (b'old config\nunknown=keep\n', b'new config\nunknown=keep\n'))

    def test_crashes_and_repeated_recovery(self):
        p = self.fixture()
        success = run(p, 'begin')
        self.assertEqual(success.returncode, 0, success.stderr)
        steps = success.stdout.splitlines()
        self.assertGreater(len(steps), 10)
        outcomes = {0: 0, 2: 0}
        for step in steps:
            with self.subTest(step=step):
                p = self.fixture()
                r = run(p, 'begin', step)
                self.assertEqual(r.returncode, 77, (step, r.stdout, r.stderr))
                self.check(p)
                a = run(p, 'recover')
                self.assertIn(a.returncode, (0, 2), (step, a.stderr))
                outcomes[a.returncode] += 1
                self.check(p)
                b = run(p, 'recover')
                self.assertEqual(b.returncode, a.returncode, (step, a.stderr, b.stderr))
                self.check(p)
                if a.returncode == 0:
                    self.assertEqual((p/'new-model').read_bytes(), b'model\x00original')
                    self.assertEqual((p/'config').read_bytes(), b'new config\nunknown=keep\n')
        print('begin crash outcomes: recovered', outcomes[0], 'blocked', outcomes[2])

    def test_journal_creation_interruptions_recover(self):
        for phase in ('move', 'config', 'commit'):
            with self.subTest(phase=phase):
                p = self.fixture()
                self.assertEqual(run(p, 'begin', phase + ':create').returncode, 77)
                result = run(p, 'recover')
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(run(p, 'recover').returncode, 0)
                self.assertEqual((p/'new-model').read_bytes(), b'model\x00original')
                self.assertEqual((p/'config').read_bytes(), b'new config\nunknown=keep\n')
                self.check(p)

    def test_recovery_crashes(self):
        p = self.fixture()
        complete = run(p, 'begin')
        seeds = complete.stdout.splitlines()
        cases = {}
        for seed in seeds:
            p = self.fixture()
            self.assertEqual(run(p, 'begin', seed).returncode, 77)
            trace = run(p, 'recover')
            self.assertIn(trace.returncode, (0, 2), trace.stderr)
            for step in trace.stdout.splitlines():
                cases.setdefault(step, (seed, trace.returncode))
        self.assertGreater(len(cases), 10)
        for step, (seed, expected) in cases.items():
            with self.subTest(step=step, seed=seed):
                p = self.fixture()
                self.assertEqual(run(p, 'begin', seed).returncode, 77)
                r = run(p, 'recover', step)
                self.assertEqual(r.returncode, 77, (step, r.stderr))
                self.check(p)
                a, b = run(p, 'recover'), run(p, 'recover')
                self.assertEqual(a.returncode, expected, a.stderr)
                self.assertEqual(a.returncode, b.returncode, b.stderr)
                self.check(p)
        print('begin checkpoints:', len(seeds), 'distinct recovery checkpoints:', len(cases))

    def test_foreign_torn_journals_are_never_repaired_or_removed(self):
        p = self.fixture()
        self.assertEqual(run(p, 'begin', 'manifest:publish-dirsync').returncode, 77)
        manifest = (p/'.manifest').read_bytes()
        record = p/'.journal-move'
        # Every proper prefix, a same-bytes foreign inode, and non-prefix tears.
        samples = [manifest[:i] for i in range(len(manifest) + 1)]
        samples += [manifest[:len(manifest)//2] + b'X' + manifest[len(manifest)//2+1:], b'\x00' * len(manifest)]
        for i, sample in enumerate(samples):
            with self.subTest(sample=i):
                record.write_bytes(sample)
                before = {x.name: x.read_bytes() for x in p.iterdir()}
                for _ in range(2):
                    result = run(p, 'recover')
                    self.assertEqual(result.returncode, 2, result.stdout)
                    self.assertEqual({x.name: x.read_bytes() for x in p.iterdir()}, before)
        print('foreign journal truncation/torn samples:', len(samples))

    def test_truncated_manifest_refuses_without_changes(self):
        p = self.fixture()
        self.assertEqual(run(p, 'begin', 'manifest:publish-dirsync').returncode, 77)
        path = p/'.manifest'
        manifest = path.read_bytes()
        samples = [manifest[:i] for i in range(len(manifest))]
        samples += [manifest[:len(manifest)//2] + b'X' + manifest[len(manifest)//2+1:], b'\xff' + manifest[1:]]
        for i, sample in enumerate(samples):
            with self.subTest(sample=i):
                path.write_bytes(sample)
                before = {x.name: x.read_bytes() for x in p.iterdir()}
                for _ in range(2):
                    result = run(p, 'recover')
                    self.assertEqual(result.returncode, 2, result.stdout)
                    self.assertEqual({x.name: x.read_bytes() for x in p.iterdir()}, before)
        print('manifest truncation/torn samples:', len(samples))

    def test_committed_mismatch_refuses_without_repair(self):
        p = self.fixture()
        self.assertEqual(run(p, 'begin').returncode, 0)
        os.link(p/'new-model', p/'old-model')
        os.unlink(p/'new-model')
        r = run(p, 'recover')
        self.assertEqual(r.returncode, 2, r.stdout)
        self.assertTrue((p/'old-model').exists())
        self.assertFalse((p/'new-model').exists())
        self.check(p)

    def test_out_of_order_journal_refuses_before_move(self):
        p = self.fixture()
        self.assertEqual(run(p, 'begin', 'move:redirsync').returncode, 77)
        (p/'.journal-config').write_bytes(b'invalid record')
        r = run(p, 'recover')
        self.assertEqual(r.returncode, 2)
        self.assertTrue((p/'old-model').exists())
        self.assertFalse((p/'new-model').exists())
        self.assertEqual((p/'.journal-config').read_bytes(), b'invalid record')

    def test_unknown_collision_preserved(self):
        p = self.fixture()
        (p/'new-model').write_bytes(b'foreign')
        self.assertEqual(run(p, 'begin').returncode, 2)
        self.assertEqual((p/'new-model').read_bytes(), b'foreign')
        self.assertEqual((p/'old-model').read_bytes(), b'model\x00original')
        self.check(p)

if __name__ == '__main__': unittest.main()
