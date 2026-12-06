"""P0.5 offline checks: logic, normalized margin, synthetic matrix, burst ASR."""
import math
import os
from pathlib import Path
import socket
import struct
import subprocess
import tempfile
import threading
import unittest
import wave

ROOT = Path(__file__).resolve().parents[1]
WAKE = ROOT / "hooks/wakeword"


def compile_cc(source, output, extra=None):
    cmd = ["gcc", "-O2", "-Wall", "-Wextra", *(extra or []), str(source), "-o", str(output), "-lm"]
    subprocess.run(cmd, check=True, capture_output=True)


class P05Offline(unittest.TestCase):
    def test_low_frequency_periodicity_is_not_speech_evidence(self):
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            probe = root / 'speech.c'
            probe.write_text(r'''
#define main wakeword_main
#include "wakeword_template.c"
#undef main
int main(void) {
    int16_t pcm[MAX_UTT_SAMPLES];
    int n = (int)fread(pcm, sizeof(*pcm), MAX_UTT_SAMPLES, stdin);
    printf("%d\n", ww_speech_evidence(pcm, n));
    return 0;
}
''')
            engine = root / 'speech'
            compile_cc(probe, engine, ['-I', str(WAKE), '-DWW_MFCC=3', '-ffast-math'])

            def sample(rumble, gain):
                pcm = []
                phase = 0.0
                for i in range(16000):
                    t = i / 16000
                    envelope = math.sin(math.pi*t)**2 * (.35+.65*math.sin(4*math.pi*t)**2)
                    hz = 115+20*math.sin(2*math.pi*t) if rumble else 170+75*math.sin(2*math.pi*t)+13*math.sin(7*math.pi*t)
                    phase += 2*math.pi*hz/16000
                    harmonic = 95 if rumble else 3500
                    pcm.append(round(gain * envelope * (6000*math.sin(phase)+harmonic*math.sin(3*phase))))
                return struct.pack('<16000h', *pcm)

            for rumble, gain, expected in ((True, 1, b'0'), (True, .1, b'0'),
                                          (False, 1, b'1'), (False, .1, b'1')):
                with self.subTest(rumble=rumble, gain=gain):
                    result = subprocess.check_output([engine], input=sample(rumble, gain))
                    self.assertEqual(result.strip(), expected)

    def test_logic_program(self):
        with tempfile.TemporaryDirectory() as td:
            binary = Path(td) / "logic"
            compile_cc(ROOT / "tests/test_wake_p05_logic.c", binary)
            result = subprocess.run([str(binary)], check=True, capture_output=True, text=True)
            self.assertIn("ALL_OK", result.stdout)

    def test_synthetic_matrix_has_no_crosstalk(self):
        """Silence clips are labeled synthetic. They prove the tool, not acoustics."""
        with tempfile.TemporaryDirectory() as td:
            work = Path(td)
            binary = work / "wakeword_template"
            compile_cc(WAKE / "wakeword_template.c", binary, ["-DWW_MFCC=3", "-ffast-math"])
            def tone(path, freq):
                import math, struct
                frames = [int(8000 * math.sin(2 * math.pi * freq * i / 16000)) for i in range(16000)]
                with wave.open(str(path), "w") as handle:
                    handle.setnchannels(1); handle.setsampwidth(2); handle.setframerate(16000)
                    handle.writeframes(struct.pack("<" + "h" * len(frames), *frames))
            for name, freq in (("甲甲甲", 440), ("乙乙乙", 660)):
                recs = []
                for n in range(3):
                    path = work / f"{name}-{n}.wav"
                    tone(path, freq + n * 15)
                    recs.append(path)
                subprocess.run([str(binary), "train", name, str(work / f"{name}.lwt"), *map(str, recs)],
                               check=True, capture_output=True)
            silence = work / "silence.wav"
            with wave.open(str(silence), "w") as handle:
                handle.setnchannels(1); handle.setsampwidth(2); handle.setframerate(16000)
                handle.writeframes(b"\0\0" * 16000)
            result = subprocess.run([
                str(binary), "matrix", "--policy", "norm", "--phases", "1",
                f"甲甲甲={work/'甲甲甲.lwt'}:0.20", str(silence), "--",
                f"乙乙乙={work/'乙乙乙.lwt'}:0.20", str(silence),
            ], check=True, capture_output=True, text=True, env={**os.environ, "LX06_WAKE_FORENSICS": "0"})
            self.assertIn("SUMMARY crosstalk=0", result.stdout)
            self.assertIn("duration-bank2-candidate2-norm", result.stdout)

    def test_burst_helper_sends_audio_before_end_without_realtime_pacing(self):
        with tempfile.TemporaryDirectory() as td:
            work = Path(td)
            binary = work / "wake_cloud_asr"
            subprocess.run(["gcc", "-O2", "-I", str(ROOT / "runtime/doubao/src"),
                            str(WAKE / "wake_cloud_asr.c"), str(ROOT / "runtime/doubao/src/json.c"),
                            "-o", str(binary), "-lopus"], check=True, capture_output=True)
            sock_path = str(work / "asr.sock")
            server = socket.socket(socket.AF_UNIX, socket.SOCK_SEQPACKET)
            server.bind(sock_path)
            server.listen(1)
            seen = []
            def serve():
                conn, _ = server.accept()
                import time
                conn.send(b'{"type":"hello","asr_only":true}')
                start = time.monotonic()
                while True:
                    try:
                        packet = conn.recv(8192)
                    except OSError:
                        break
                    if not packet:
                        break
                    seen.append((packet[:1], time.monotonic() - start))
                    if packet[:1] in (b"S", b"V"):
                        conn.send(b'{"type":"ready","dialog":"lx06-ctrl-test-1","epoch":0}')
                    if packet[:1] == b"E":
                        body = ('{"header":{"dialog_id":"lx06-ctrl-test-1","namespace":"SpeechRecognizer",'
                                '"name":"RecognizeResult"},"payload":{"is_final":true,"results":[{"text":"小吱小吱"}]}}').encode()
                        conn.send(body)
                        break
                conn.close()
            thread = threading.Thread(target=serve)
            thread.start()
            pcm = b"\0\0" * 16000
            result = subprocess.run([str(binary), sock_path], input=pcm, capture_output=True, timeout=5)
            thread.join(timeout=2)
            server.close()
            kinds = [item[0] for item in seen]
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn("小吱小吱", result.stdout.decode())
            self.assertIn(b"S", kinds)
            self.assertIn(b"A", kinds)
            self.assertEqual(kinds[-1], b"E")
            audio_times = [item[1] for item in seen if item[0] == b"A"]
            self.assertGreater(len(audio_times), 10)
            self.assertLess(audio_times[-1] - audio_times[0], 0.25, "audio was paced in realtime")


class EnrollmentAsr(unittest.TestCase):
    def test_enrollment_stores_pinyin_even_when_cloud_verify_is_off(self):
        with tempfile.TemporaryDirectory() as td:
            work = Path(td)
            commit = work / "wake_sample_commit"
            helper = work / "fake-asr"
            script = work / "ww-enroll-asr.sh"
            wav = work / "1.wav"
            out = work / "1.asr.json"
            compile_cc(WAKE / "wake_sample.c", commit, ["-DWAKE_SAMPLE_TOOL", str(WAKE / "wake_pinyin.c")])
            helper.write_text("#!/bin/sh\ncat >/dev/null\nprintf '%s\\n' '小智小智'\nexit 0\n")
            helper.chmod(0o755)
            script.write_text((WAKE / "ww-enroll-asr.sh").read_text())
            script.chmod(0o755)
            pcm = b"\0\0" * 16000
            with wave.open(str(wav), "w") as handle:
                handle.setnchannels(1)
                handle.setsampwidth(2)
                handle.setframerate(16000)
                handle.writeframes(pcm)
            env = {
                **os.environ,
                "LX06_WAKE_CLOUD_VERIFY": "off",
                "LX06_WAKE_CLOUD_HELPER": str(helper),
                "LX06_WAKE_SAMPLE_COMMIT": str(commit),
                "LX06_WAKE_CLOUD_SOCKET": str(work / "unused.sock"),
            }
            result = subprocess.run(["sh", str(script), str(wav), str(out)], check=True, capture_output=True, text=True, env=env)
            body = out.read_text()
            self.assertIn('"status":"ok"', body)
            self.assertIn("xiao zhi xiao zhi", body)
            self.assertIn("小智小智", body)
            self.assertNotIn("豆包", body)
            self.assertEqual(result.returncode, 0)

    def test_enrollment_marks_unavailable_without_using_a_typed_label(self):
        with tempfile.TemporaryDirectory() as td:
            work = Path(td)
            commit = work / "wake_sample_commit"
            helper = work / "fake-asr"
            script = work / "ww-enroll-asr.sh"
            wav = work / "1.wav"
            out = work / "1.asr.json"
            compile_cc(WAKE / "wake_sample.c", commit, ["-DWAKE_SAMPLE_TOOL", str(WAKE / "wake_pinyin.c")])
            helper.write_text("#!/bin/sh\ncat >/dev/null\nexit 2\n")
            helper.chmod(0o755)
            script.write_text((WAKE / "ww-enroll-asr.sh").read_text())
            script.chmod(0o755)
            with wave.open(str(wav), "w") as handle:
                handle.setnchannels(1)
                handle.setsampwidth(2)
                handle.setframerate(16000)
                handle.writeframes(b"\0\0" * 16000)
            env = {
                **os.environ,
                "LX06_WAKE_CLOUD_VERIFY": "on",
                "LX06_WAKE_CLOUD_HELPER": str(helper),
                "LX06_WAKE_SAMPLE_COMMIT": str(commit),
            }
            subprocess.run(["sh", str(script), str(wav), str(out)], check=True, env=env)
            body = out.read_text()
            self.assertIn('"status":"unavailable"', body)
            self.assertIn('"pinyin":""', body)


if __name__ == "__main__":
    unittest.main()
