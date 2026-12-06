"""Exercise ownership continuity around real MFCC scoring with held-out modulated audio."""
import math
import os
from pathlib import Path
import struct
import subprocess
import tempfile
import unittest
import wave


SOURCE = Path(__file__).resolve().parents[1] / 'hooks/wakeword'
RATE = 16000
SAMPLES = 320
BYTES = 2 * SAMPLES
SOURCE_ID = b'A' * 16
IDLE = b'I' * 16
NEW_IDLE = b'J' * 16
FIRST = 48000
LABEL = '甲甲甲甲'


def waveform(pitch):
    values = []
    for sample in range(RATE):
        t = 2 * math.pi * sample / RATE
        envelope = .12 + .88 * math.sin(2 * t) ** 2
        phase = pitch * t + 34 * t * t / (2 * math.pi)
        values.append(round(envelope * (6000 * math.sin(phase) + 2600 * math.sin(phase * 2))))
    return struct.pack(f'<{RATE}h', *values)


def frame(pcm, position, source=SOURCE_ID, idle=IDLE, magic=b'KWE2', available=None):
    if available is None:
        available = 1000 + position // (RATE // 1000)
    return struct.pack('<4s16s16sQQ', magic, source, idle, position, available) + pcm


class WakeEpochStream(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        work = tempfile.TemporaryDirectory(prefix='lx06-wake-epoch-')
        cls.addClassCleanup(work.cleanup)
        root = Path(work.name)
        cls.detector = [str(root / 'wakeword_template')]
        cls.environment = dict(os.environ, LX06_WAKE_CLOUD_VERIFY='off', LX06_WAKE_FORENSICS='0')
        subprocess.run(['gcc', '-O3', '-ffast-math', '-DWW_MFCC=3', SOURCE/'wakeword_template.c',
                        '-lm', '-o', *cls.detector], check=True, capture_output=True)
        calibrator = root/'calibrate'
        subprocess.run(['gcc', '-O3', '-ffast-math', SOURCE/'wakeword_calibrate.c',
                        '-lm', '-o', calibrator], check=True, capture_output=True)
        recordings = []
        for sample in range(3):
            path = root/f'train-{sample}.wav'
            with wave.open(str(path), 'wb') as output:
                output.setparams((1, 2, RATE, 0, 'NONE', ''))
                output.writeframes(waveform(440 + sample * .5))
            recordings.append(path)
        model = root/'fixture.lwt'
        subprocess.run([*cls.detector, 'train', LABEL, model, *recordings],
                       env=cls.environment, check=True, capture_output=True)
        calibrated = subprocess.run([calibrator, model, *recordings], env=cls.environment,
                                    check=True, capture_output=True, text=True)
        gate = calibrated.stdout.split()[1]
        cls.model = f'{LABEL}={model}:{gate}'
        # This waveform is not in the three training examples.
        raw = waveform(440.125) * 2 + bytes(5 * RATE)
        cls.pcm = [raw[i:i + BYTES] for i in range(0, len(raw), BYTES)]
        if os.environ.get('LX06_WAKE_EPOCH_ARM'):
            cls.detector = ['qemu-arm', os.environ['LX06_WAKE_EPOCH_ARM']]

    def detect(self, mode, stream):
        result = subprocess.run([*self.detector, mode, self.model], input=b''.join(stream),
                                capture_output=True, env=self.environment, timeout=15)
        hits = [row.split() for row in result.stdout.decode().splitlines()
                if row.startswith(('WAKE ', 'WAKE_EPOCH '))]
        return result, hits

    def frames(self, idle=IDLE):
        return [frame(pcm, FIRST + index * SAMPLES, idle=idle)
                for index, pcm in enumerate(self.pcm)]

    def test_capture_uses_exact_pcm_from_one_interval(self):
        pcm = [bytes(BYTES)] * 10 + self.pcm[:50] + [bytes(BYTES)] * 50
        framed = [frame(block, FIRST + n * SAMPLES) for n, block in enumerate(pcm)]
        with tempfile.TemporaryDirectory() as directory:
            def capture(mode, stream, name):
                destination = Path(directory) / name
                result = subprocess.run([*self.detector, mode, destination], input=b''.join(stream),
                                        capture_output=True, timeout=15)
                return result.returncode, destination.read_bytes() if destination.exists() else None

            rc, expected = capture('capture', pcm, 'plain.wav')
            self.assertEqual(rc, 0)
            self.assertEqual(capture('capture-epoch', framed, 'epoch.wav'), (0, expected))
            framed[30] = frame(pcm[30], FIRST + 30 * SAMPLES, idle=NEW_IDLE)
            self.assertEqual(capture('capture-epoch', framed, 'invalid.wav'), (3, None))
            # A broken utterance is discarded. Subsequent uninterrupted voice
            # starts a fresh recording only after a full end-of-speech pause.
            broken=pcm[:40] + [bytes(BYTES)]*30 + pcm
            shifted=[frame(block,FIRST+i*SAMPLES,idle=NEW_IDLE if i>=30 else IDLE)
                     for i,block in enumerate(broken)]
            baseline=[bytes(BYTES)]*5+pcm
            baseline_rc, fresh=capture('capture',baseline,'fresh.wav')
            self.assertEqual(baseline_rc,0)
            self.assertEqual(capture('capture-epoch',shifted,'recovered.wav'),(0,fresh))
            # A producer rotation in the quiet lead-in need not cancel
            # enrollment, but its earlier preroll must never be included.
            early=[frame(block,FIRST+i*SAMPLES,idle=NEW_IDLE if i>=2 else IDLE)
                   for i,block in enumerate(pcm)]
            self.assertEqual(capture('capture-epoch',early,'early.wav'),
                             capture('capture',pcm[2:],'post-change.wav'))

    def test_new_raw_recording_only_trims_confirmed_quiet_lead(self):
        silence = bytes(BYTES)
        weak = struct.pack('<320h', *([55, -55] * 160))
        with tempfile.TemporaryDirectory() as directory:
            def capture(mode, blocks):
                path = Path(directory) / f'{mode}.wav'
                stream = (frame(b, FIRST+i*SAMPLES) for i,b in enumerate(blocks)) if mode == 'capture-epoch' else blocks
                subprocess.run([*self.detector, mode, path], input=b''.join(stream), check=True, capture_output=True)
                with wave.open(str(path),'rb') as inp:
                    return inp.readframes(inp.getnframes())
            for prefix,cut in (([silence]*40,6), ([silence]*40+[weak]*5,1), ([],0)):
                blocks = prefix + self.pcm[:50] + [silence]*35
                plain = capture('capture', blocks)
                raw = capture('capture-epoch', blocks)
                self.assertEqual(raw, plain[cut*BYTES:])
                if weak in prefix:
                    self.assertTrue(raw.startswith(silence*3+weak*5))

    def test_holdout_compares_to_legacy_and_carries_scored_interval(self):
        legacy, hits = self.detect('detect', self.pcm)
        self.assertEqual(legacy.returncode, 0, legacy.stderr)
        self.assertEqual(len(hits), 1)
        self.assertEqual(hits[0][1], LABEL)
        same, owned = self.detect('detect-epoch', self.frames(NEW_IDLE))
        self.assertEqual(same.returncode, 0, same.stderr)
        self.assertEqual(len(owned), 1)
        block_ms = 1000 * SAMPLES // RATE
        decision = next(line for line in same.stderr.decode().splitlines() if line.startswith('HIT '))
        end_samples = int(decision.split('end_ms=')[1]) // block_ms * SAMPLES
        self.assertEqual(owned[0][:5], ['WAKE_EPOCH', LABEL, hits[0][2], SOURCE_ID.hex(),NEW_IDLE.hex()])
        first,end,available=map(int,owned[0][5:])
        self.assertGreaterEqual(first,FIRST)
        self.assertLessEqual(end,FIRST+end_samples)
        self.assertIn(end-first,(RATE*960//1000,RATE*1040//1000))
        self.assertEqual(available,1000+(end-SAMPLES)//(RATE//1000))

    def test_cannot_finish_candidate_with_a_new_or_invalid_interval(self):
        reference, hits = self.detect('detect-epoch', self.frames())
        self.assertEqual(reference.returncode, 0, reference.stderr)
        self.assertEqual(len(hits), 1)
        # Stop just before the decision's final block and inject its failing
        # replacement. The original prefix is sufficient to leave a pending hit.
        decision=next(line for line in reference.stderr.decode().splitlines() if line.startswith('HIT '))
        index=int(decision.split('end_ms=')[1])//20-1
        position = FIRST + index * SAMPLES
        pcm = self.pcm[index]
        valid = self.frames()
        replacements = {
            'complete session between windows': frame(pcm, position, idle=NEW_IDLE),
            'producer restarted': frame(pcm, position, source=b'B' * 16),
            'dropped frame': frame(pcm, position + SAMPLES),
            'replayed frame': valid[index - 1],
            'truncated record': valid[index][:-1],
            'wrong format': frame(pcm, position, magic=b'BAD1'),
            'reversed time': frame(pcm, position, available=1),
        }
        for description, replacement in replacements.items():
            with self.subTest(description=description):
                rest = [] if description == 'truncated record' else valid[index + 1:]
                result, hits = self.detect('detect-epoch', [*valid[:index], replacement, *rest])
                self.assertEqual(result.returncode, 3, result.stderr)
                self.assertEqual(hits, [])

    def test_invalid_first_record_fails_closed(self):
        for invalid in (frame(self.pcm[0], FIRST, idle=bytes(16)),
                        frame(self.pcm[0], (1 << 64) - SAMPLES),
                        self.frames()[0][:12]):
            with self.subTest(length=len(invalid)):
                result, hits = self.detect('detect-epoch', [invalid])
                self.assertEqual(result.returncode, 3, result.stderr)
                self.assertEqual(hits, [])


if __name__ == '__main__':
    unittest.main()
