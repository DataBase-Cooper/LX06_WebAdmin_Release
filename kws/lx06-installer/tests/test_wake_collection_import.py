"""T02 private web88 TAR -> the existing real C-matrix ledger contract."""
import hashlib
import io
import json
from pathlib import Path
import struct
import sys
import tarfile
import tempfile
import unittest
import wave

W = Path(__file__).resolve().parents[1] / 'hooks/wakeword'
sys.path.insert(0, str(W))
from wake_collection_import import import_collection
from wake_matrix import load_ledger


class Import(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(prefix='lane-a-import-')
        self.root = Path(self.tmp.name)
        self.models = self.root / 'models.json'
        rows = []
        for label in ('测试测试', '唤醒唤醒'):
            path = self.root / (label + '.lwt')
            path.write_bytes(label.encode())
            rows.append(dict(label=label, path=path.name,
                             sha256=hashlib.sha256(path.read_bytes()).hexdigest(), threshold=.2))
        self.models.write_text(json.dumps(dict(version=1, models=rows)))

    def tearDown(self):
        self.tmp.cleanup()

    def members(self, count=1, purpose='acceptance'):
        result = []
        for label_index, label in enumerate(('测试测试', '唤醒唤醒')):
            for i in range(count):
                # Same local slot ID in two words must become distinct ledger IDs.
                slot = f's-{i:06d}'
                buf = io.BytesIO()
                with wave.open(buf, 'wb') as wav:
                    wav.setparams((1, 2, 16000, 8000, 'NONE', 'not compressed'))
                    wav.writeframes(struct.pack('<h', label_index * 1000 + i) * 8000)
                audio = buf.getvalue()
                path = f'{label}/{slot}/audio.wav'
                meta = dict(id=slot, label=label, path=path, origin='human', purpose=purpose,
                            condition='normal' if i < 20 else 'far', sha256=hashlib.sha256(audio).hexdigest())
                result += [(f'{label}/{slot}/sample.json', json.dumps(meta).encode()), (path, audio)]
        return result

    def archive(self, members):
        path = self.root / 'export.tar'
        with tarfile.open(path, 'w') as tar:
            for name, data in members:
                info = tarfile.TarInfo(name)
                if data is None:
                    info.type = tarfile.SYMTYPE
                    info.linkname = '/etc/passwd'
                    tar.addfile(info)
                else:
                    info.size = len(data)
                    tar.addfile(info, io.BytesIO(data))
        return path

    def test_thirty_per_word_consumed_by_existing_matrix_and_no_model_changes(self):
        archive = self.archive(self.members(count=30))
        before = {p: p.read_bytes() for p in self.root.iterdir()}
        ledger = import_collection(self.models, [archive], 'acceptance', self.root / 'joined')
        models, samples = load_ledger(ledger, 'acceptance')
        self.assertEqual(len(samples), 60)
        self.assertEqual(len({s['id'] for s in samples}), 60)
        self.assertEqual([m['threshold'] for m in models], [.2, .2])
        doc = json.loads(ledger.read_text())
        self.assertFalse(doc['acceptance_passed'])
        self.assertEqual(doc['device_status'], 'pending device')
        for path, data in before.items():
            self.assertEqual(path.read_bytes(), data)
        self.assertEqual(ledger.stat().st_mode & 0o777, 0o600)
        self.assertFalse((ledger.parent / 'INCOMPLETE').exists())
        with self.assertRaises(FileExistsError):
            import_collection(self.models, [archive], 'acceptance', ledger.parent)

    def test_partial_collection_does_not_bypass_acceptance_gate(self):
        ledger = import_collection(self.models, [self.archive(self.members())], 'acceptance', self.root / 'partial')
        with self.assertRaisesRegex(ValueError, '>=30'):
            load_ledger(ledger, 'acceptance')

    def test_explicit_diagnostic_stays_diagnostic(self):
        ledger = import_collection(self.models, [self.archive(self.members(purpose='diagnostic'))], 'diagnostic', self.root / 'diagnostic')
        _, samples = load_ledger(ledger, 'diagnostic')
        self.assertEqual({s['purpose'] for s in samples}, {'diagnostic'})
        with self.assertRaises(ValueError):
            load_ledger(ledger, 'acceptance')

    def test_rejects_archive_substitution_links_paths_and_duplicate_members(self):
        original = self.members()
        changed = list(original)
        changed[1] = (changed[1][0], changed[1][1] + b'changed')
        wrong = list(original)
        meta = json.loads(wrong[0][1]); meta['purpose'] = 'calibration'
        wrong[0] = (wrong[0][0], json.dumps(meta).encode())
        cases = [changed, wrong, original[:-1], original + [original[0]],
                 [('../outside', b'x')], [('测试测试/s-000000/audio.wav', None)],
                 [('测试测试/s-000000/audio.wav', b'x' * 180001)]]
        for i, members in enumerate(cases):
            with self.subTest(i=i):
                output = self.root / f'bad-{i}'
                with self.assertRaises((ValueError, tarfile.TarError)):
                    import_collection(self.models, [self.archive(members)], 'acceptance', output)
                self.assertFalse((output / 'ledger.json').exists())
                self.assertTrue((output / 'INCOMPLETE').is_file())
        self.assertFalse((self.root / 'outside').exists())

    def test_same_audio_cannot_inflate_counts(self):
        members = self.members()
        meta = json.loads(members[2][1]); meta['sha256'] = json.loads(members[0][1])['sha256']
        members[2] = (members[2][0], json.dumps(meta).encode())
        members[3] = (members[3][0], members[1][1])
        with self.assertRaisesRegex(ValueError, 'duplicate audio'):
            import_collection(self.models, [self.archive(members)], 'acceptance', self.root / 'duplicate')

    def test_checkout_output_and_bad_threshold_rejected_before_creation(self):
        with self.assertRaisesRegex(ValueError, 'outside the checkout'):
            import_collection(self.models, [self.archive(self.members())], 'acceptance', W / 'private-test-forbidden')
        doc = json.loads(self.models.read_text()); doc['models'][0]['threshold'] = True
        self.models.write_text(json.dumps(doc))
        with self.assertRaisesRegex(ValueError, 'threshold'):
            import_collection(self.models, [], 'acceptance', self.root / 'bad-threshold')
        self.assertFalse((self.root / 'bad-threshold').exists())

    def test_known_training_inventory_cannot_be_hidden_by_import(self):
        members = self.members()
        training = self.root / 'train.wav'; training.write_bytes(members[1][1])
        meta = json.loads(members[0][1]); meta.update(id='training-1', purpose='train', path=training.name)
        doc = json.loads(self.models.read_text()); doc['samples'] = [meta]
        self.models.write_text(json.dumps(doc))
        with self.assertRaisesRegex(ValueError, 'duplicate audio'):
            import_collection(self.models, [self.archive(members)], 'acceptance', self.root / 'overlap')
        self.assertFalse((self.root / 'overlap/ledger.json').exists())
        # Fresh diagnostic bytes keep the original training sample reference.
        members = self.members(purpose='diagnostic'); members[1] = (members[1][0], members[1][1][:-2] + b'\x01\x01')
        meta = json.loads(members[0][1]); meta['sha256'] = hashlib.sha256(members[1][1]).hexdigest()
        members[0] = (members[0][0], json.dumps(meta).encode())
        ledger = import_collection(self.models, [self.archive(members)], 'diagnostic', self.root / 'joined-diagnostic')
        _, selected = load_ledger(ledger, 'diagnostic')
        self.assertEqual(len(selected), 2)
        self.assertEqual(json.loads(ledger.read_text())['samples'][0]['purpose'], 'train')
