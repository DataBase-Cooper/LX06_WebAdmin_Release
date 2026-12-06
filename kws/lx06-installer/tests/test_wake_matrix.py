"""T02 real C matrix driver with temporary synthetic fixtures; no acoustics."""
import importlib.util
import json
import math
from pathlib import Path
import struct
import subprocess
import tempfile
import unittest
import wave

ROOT = Path(__file__).resolve().parents[1]
W = ROOT / "hooks/wakeword"
spec = importlib.util.spec_from_file_location("wake_matrix", W / "wake_matrix.py")
matrix = importlib.util.module_from_spec(spec)
spec.loader.exec_module(matrix)


class MatrixTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.work = tempfile.TemporaryDirectory(prefix="lx06-matrix-")
        cls.binary = Path(cls.work.name) / "detector"
        subprocess.run(["gcc", "-O2", "-DWW_MFCC=3", str(W / "wakeword_template.c"),
                        "-o", str(cls.binary), "-lm"], check=True, capture_output=True)

    @classmethod
    def tearDownClass(cls):
        cls.work.cleanup()

    def setUp(self):
        self.folder = tempfile.TemporaryDirectory(prefix="lx06-matrix-input-")
        self.addCleanup(self.folder.cleanup)
        self.path = Path(self.folder.name)
        self.model = self.path / "a.lwt"
        recs = [self.wav(f"train{i}", 400 + i * 20) for i in range(3)]
        subprocess.run([str(self.binary), "train", "alpha", str(self.model), *map(str, recs)],
                       check=True, capture_output=True)
        self.silence = self.wav("silence", 0)
        self.ledger = {"version": 1, "models": [{"label": "alpha", "path": self.model.name,
                       "sha256": matrix.sha(self.model), "threshold": .00001}],
                       "samples": [self.sample(self.silence)]}
        self.manifest = self.path / "samples.json"
        self.save()

    def wav(self, name, freq):
        path = self.path / (name + ".wav")
        frames = [int(8000 * math.sin(2 * math.pi * freq * i / 16000)) for i in range(16000)]
        with wave.open(str(path), "wb") as wav:
            wav.setparams((1, 2, 16000, 0, "NONE", "not compressed"))
            wav.writeframes(struct.pack("<16000h", *frames))
        return path

    def sample(self, path, **values):
        return {"id": path.stem, "label": "alpha", "path": path.name, "sha256": matrix.sha(path),
                "purpose": "diagnostic", "origin": "synthetic", **values}

    def save(self):
        self.manifest.write_text(json.dumps(self.ledger))

    def run_tool(self, *extra):
        return matrix.main(["--manifest", str(self.manifest), "--purpose", "diagnostic",
                            "--evaluator", str(self.binary), "--output", str(self.path / "report"), *extra])

    def fake(self, body):
        path = self.path / "frozen-detector"
        path.write_text('#!/bin/sh\n[ "$1" = detect ] || exit 9\ncase "$*" in *--policy*) exit 8;; esac\ncat >/dev/null\n' + body)
        path.chmod(0o700)
        return path

    def test_real_continuous_four_phases_no_trigger_and_no_acceptance_claim(self):
        self.assertEqual(self.run_tool(), 0)
        summary = json.loads((self.path / "report/summary.json").read_text())
        self.assertEqual(summary["status"], "offline-matrix-complete")
        self.assertEqual(summary["candidate"][0]["no_trigger"], 4)
        self.assertEqual(summary["candidate"][0]["trials"], 4)
        self.assertFalse(summary["acceptance_passed"])
        self.assertIsNone(summary["latency_p95_ms"])
        with self.assertRaises(FileExistsError):
            self.run_tool()

    def test_frozen_old_bytes_rejections_and_every_dispatch_are_counted(self):
        old = self.fake("printf 'WAKE alpha 0.1\\nWAKE alpha 0.2\\nDECISION near_miss -\\n'\n")
        self.run_tool("--baseline", str(old), "--baseline-manifest", str(self.manifest))
        summary = json.loads((self.path / "report/summary.json").read_text())
        self.assertEqual(summary["baseline_sha256"], matrix.sha(old))
        self.assertEqual(summary["baseline"][0]["wake_events"], [8])
        self.assertEqual(summary["baseline"][0]["dispatch_trials"], [4])
        self.assertFalse(summary["recall_not_lower"])
        self.assertEqual(summary["baseline"][0]["rejected"], 0)

    def test_failed_child_cannot_be_reported_as_miss(self):
        old = self.fake("exit 3\n")
        with self.assertRaises(subprocess.CalledProcessError):
            self.run_tool("--baseline", str(old), "--baseline-manifest", str(self.manifest))
        self.assertEqual(json.loads((self.path / "report/summary.json").read_text())["status"], "failed-incomplete")

    def test_rejected_differs_from_no_trigger(self):
        report = self.path / "rejected.jsonl"
        old = self.fake("printf 'DECISION ambiguous -\\n'\n")
        models, samples = matrix.load_ledger(self.manifest, "diagnostic")
        result = matrix.run_matrix(self.binary, models, samples, report, old)
        self.assertEqual((result[0]["rejected"], result[0]["no_dispatch_unclassified"]), (4, 0))

    def test_earlier_cross_dispatch_is_not_hidden_by_last_correct_dispatch(self):
        self.ledger["models"].append({**self.ledger["models"][0], "label": "beta"})
        self.ledger["samples"].append(self.sample(self.wav("beta", 500), label="beta"))
        self.save()
        old = self.fake("printf 'WAKE beta 0.1\\nWAKE alpha 0.1\\n'\n")
        models, samples = matrix.load_ledger(self.manifest, "diagnostic")
        result = matrix.run_matrix(self.binary, models, samples, self.path / "multi.jsonl", old)
        self.assertEqual(result[0]["wake_events"], [4, 4])
        self.assertEqual(result[0]["crosstalk_events"], 4)

    def test_clip_cannot_be_silently_truncated_to_five_seconds(self):
        long = self.path / "long.wav"
        with wave.open(str(long), "wb") as wav:
            wav.setparams((1, 2, 16000, 0, "NONE", "not compressed"))
            wav.writeframes(b"\0\0" * 96000)
        self.ledger["samples"] = [self.sample(long)]
        self.save()
        with self.assertRaisesRegex(ValueError, "<=5s"):
            matrix.load_ledger(self.manifest, "diagnostic")
        result = subprocess.run([str(self.binary), "matrix", "alpha=" + str(self.model), str(long)], capture_output=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(b"exceeds 5s", result.stderr)

    def test_audio_cannot_leak_between_purposes_even_under_a_new_filename(self):
        copied = self.path / "copy.wav"
        copied.write_bytes(self.silence.read_bytes())
        self.ledger["samples"].append(self.sample(copied, purpose="calibration"))
        self.save()
        with self.assertRaisesRegex(ValueError, "different purposes"):
            matrix.load_ledger(self.manifest, "diagnostic")

    def test_acceptance_rejects_synthetic_forensic_small_and_duplicate_sets(self):
        for origin in ("synthetic", "forensic", "human"):
            with self.subTest(origin=origin):
                self.ledger["samples"][0].update(purpose="acceptance", origin=origin)
                self.save()
                with self.assertRaises(ValueError):
                    matrix.load_ledger(self.manifest, "acceptance")
        self.ledger["samples"].append({**self.ledger["samples"][0], "id": "copy"})
        self.save()
        with self.assertRaisesRegex(ValueError, "inflate"):
            matrix.load_ledger(self.manifest, "acceptance")

    def test_declared_human_fixture_quota_boundary_does_not_count_phases(self):
        # Synthetic bytes exercise the ledger's declared provenance/quotas only;
        # this is not evidence that the fixture is a real human acceptance set.
        self.ledger["samples"] = []
        for i in range(30):
            path = self.path / f"quota{i}.wav"
            with wave.open(str(path), "wb") as wav:
                wav.setparams((1, 2, 16000, 0, "NONE", "not compressed"))
                wav.writeframes(struct.pack("<h", i) + b"\0\0" * 7999)
            self.ledger["samples"].append(self.sample(path, purpose="acceptance", origin="human",
                                                       condition="normal" if i < 20 else "far"))
        self.save()
        _, selected = matrix.load_ledger(self.manifest, "acceptance")
        self.assertEqual(len(selected), 30)
        self.ledger["samples"][19]["condition"] = "soft"
        self.save()
        with self.assertRaisesRegex(ValueError, ">=20 normal"):
            matrix.load_ledger(self.manifest, "acceptance")

    def test_hash_mutation_aborts_before_execution(self):
        self.silence.write_bytes(b"changed")
        with self.assertRaisesRegex(ValueError, "changed"):
            self.run_tool()
        self.assertFalse((self.path / "report").exists())

    def test_missing_model_fails_matrix_and_does_not_report_success(self):
        report = self.path / "bad.jsonl"
        result = subprocess.run([str(self.binary), "matrix", "--report-json", str(report),
                                 "alpha=/nonexistent/model:0.2", str(self.silence)], capture_output=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn(b"SUMMARY", result.stdout)

    def test_private_outputs_and_inputs_reject_checkout(self):
        with self.assertRaisesRegex(ValueError, "outside"):
            matrix.private_path(W / "private-report")


if __name__ == "__main__":
    unittest.main()
