"""Test the Web88 wake log with temporary synthetic PCM."""
import io
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
import wave

HOOKS = Path(__file__).resolve().parents[1] / "hooks"

FIXTURE = r"""
#define _GNU_SOURCE
#include <assert.h>
#include <stdlib.h>
#include "xiaoai/wake-log.h"

static int write_all(int fd, const char *data, size_t size) {
    return wake_log_write_all(fd, data, size);
}
static void send_simple(int fd, int code, const char *message, const char *type,
                        const char *data, size_t size, const char *headers) {
    assert(code == 200 && message && type && headers && strstr(headers, "no-store"));
    assert(!write_all(fd, data, size));
}
static void app_http_error(int fd, int status, const char *message) {
    assert(message);
    dprintf(fd, "%d", status);
}

NUMBER_PARSER

#include "webd/wake-log-api.inc"

enum { OWW_HOP = 1280, OWW_MODELS = 2, SAMPLE_RATE = 16000,
       BLOCK_SAMPLES = 320, HISTORY = BLOCK_SAMPLES * 70 };
static int16_t history[HISTORY];
static uint64_t p05_stream_end;
static const char *oww_label(unsigned model) {
    assert(model < OWW_MODELS);
    return model ? "nihao_guanjia" : "nihao_xiaozhi";
}

#include "wakeword/openwakeword-history.inc"

static void observe_both(float xiaozhi, float guanjia) {
    const float scores[] = { xiaozhi, guanjia };
    for (unsigned i=0; i<OWW_HOP; ++i, ++p05_stream_end)
        history[p05_stream_end % HISTORY] = 1 + p05_stream_end % 30000;
    oww_log_observe(scores, 3);
}

static void observe(float score) {
    observe_both(score, 0);
}

static void grouped(void) {
    const int thresholds[] = {46, 46};
    oww_log_reset(thresholds);
    p05_stream_end = HISTORY;
    observe_both(.417f,.96f);
    observe_both(.45f,.9999f);
    oww_log_reason(1, WAKE_LOG_PHRASE);
    for (unsigned i=0; i<6; ++i) observe(0);
    observe_both(.81f,.93f);
    oww_log_reason(1, WAKE_LOG_COMPETING);
    oww_log_match(oww_label(0), .81f, 62*BLOCK_SAMPLES, p05_stream_end);
    oww_log_finish();
}

static void sustained_miss(void) {
    const int thresholds[] = {46, 46};
    oww_log_reset(thresholds);
    for (unsigned i=0; i<HISTORY/OWW_HOP+1; ++i) observe(.0f);
    observe(.91f);
    for (unsigned i=0; i<6; ++i) observe(.88f);
    observe(.998f);
    for (unsigned i=0; i<9; ++i) observe(.95f);
    oww_log_reason(0, WAKE_LOG_PHRASE);
    for (unsigned i=0; i<7; ++i) observe(.01f);
    oww_log_finish();
}

static void detect(void) {
    const int thresholds[] = {46, 46};
    oww_log_reset(thresholds);
    for (unsigned i=0; i<HISTORY; ++i) history[i] = 1 + i;
    p05_stream_end=HISTORY;
    observe(.410f);
    observe(.443f);
    observe(.429f);
    for (unsigned i=0; i<7; ++i) observe(.39f);
    observe(.421f);
    observe(.812f);
    uint64_t decision = p05_stream_end;
    /* Capture confirms at the 160 ms direct-retry limit. The newer PCM
     * must not advance the replay boundary. */
    observe(.0f);
    observe(.0f);
    oww_log_match(oww_label(0), .812f, 62*BLOCK_SAMPLES, decision);
    for (unsigned i=0; i<7; ++i) observe(.39f);
}

int main(int argc, char **argv) {
    assert(argc >= 2);
    if (!strcmp(argv[1], "grouped")) {
        grouped();
        return 0;
    }
    if (!strcmp(argv[1], "sustained")) {
        sustained_miss();
        return 0;
    }
    if (!strcmp(argv[1], "detect")) {
        detect();
        return 0;
    }
    if (!strcmp(argv[1], "list")) {
        h_oww_wake_log(1);
        return 0;
    }
    if (!strcmp(argv[1], "audio")) {
        assert(argc == 3);
        h_oww_wake_audio(1, argv[2]);
        return 0;
    }
    const int16_t a[] = {1, 2, 3}, b[] = {4, 5};
    assert(wake_log_local_word("nihao_xiaozhi") == WAKE_LOG_NIHAO);
    for (unsigned i = 1; i <= 22; ++i)
        assert(wake_log_store(WAKE_LOG_NIHAO, 0, a, sizeof(a), b, sizeof(b)) == i);
    assert(wake_log_store(WAKE_LOG_OFFICIAL, 0, NULL, 0, NULL, 0) == 23);
    assert(wake_log_store(WAKE_LOG_OFFICIAL, 23, b, sizeof(b), NULL, 0) == 23);
    assert(!wake_log_store(WAKE_LOG_OFFICIAL, 23, a, sizeof(a), NULL, 0));
    assert(!wake_log_store(WAKE_LOG_OFFICIAL, 3, a, sizeof(a), NULL, 0));
    assert(wake_log_store_result(WAKE_LOG_GROK, 0, wake_log_scored(428, 46, 1),
                                 NULL, 0, NULL, 0) == 24);
    assert(wake_log_store_result(WAKE_LOG_NOVA, 0, wake_log_scored(807, 46, 0),
                                 NULL, 0, NULL, 0) == 25);
    return 0;
}
"""


class WakeLogTest(unittest.TestCase):
    def test_latest_twenty_and_replay_match_event_id(self):
        epoch = (HOOKS / "webd/local-wake-epoch.inc").read_text(encoding="utf8")
        left = epoch.index("static int ww_pair_number")
        parser = epoch[left:epoch.index("static void ww_epoch_poll", left)]
        with tempfile.TemporaryDirectory(prefix="lx06-wake-log-") as tmp:
            directory = Path(tmp)
            records = directory / "records"
            source = directory / "fixture.c"
            executable = directory / "fixture"
            source.write_text(FIXTURE.replace("NUMBER_PARSER", parser), encoding="utf8")
            subprocess.run(["gcc", "-std=c11", "-Wall", "-Wextra", "-Werror", "-Wno-unused-function",
                            "-I", HOOKS, f'-DLX06_WAKE_LOG_DIR="{records}"', source, "-o", executable],
                           check=True, timeout=30)

            def run(*args):
                return subprocess.check_output([executable, *args], timeout=3)

            self.assertEqual(json.loads(run("list")), {"ok": True, "events": []})
            run("seed")
            files = list(records.glob("*.entry"))
            self.assertEqual(len(files), 20)
            self.assertEqual(records.stat().st_mode & 0o777, 0o700)
            self.assertTrue(all(file.stat().st_mode & 0o777 == 0o600 for file in files))
            events = json.loads(run("list"))["events"]
            self.assertEqual([event["id"] for event in events], list(range(25, 5, -1)))
            self.assertEqual([event["word"] for event in events[:4]], ["Hey Nova", "Hey Grok", "小爱同学", "你好小智"])
            self.assertEqual([event["recording"] for event in events[:4]], [False, False, True, True])
            self.assertEqual([(event["score"], event["threshold"], event["matched"]) for event in events[:2]],
                             [(0.807, 0.46, True), (0.428, 0.46, False)])
            self.assertNotIn("score", events[2])
            self.assertNotIn("threshold", events[3])
            self.assertTrue(all(len(event["time"]) == 19 for event in events))

            for event_id, pcm in ((23, b"\x04\0\x05\0"), (22, b"\x01\0\x02\0\x03\0\x04\0\x05\0")):
                with self.subTest(event_id=event_id):
                    headers, data = run("audio", f"id={event_id}").split(b"\r\n\r\n", 1)
                    self.assertIn(b"Content-Type: audio/wav", headers)
                    self.assertIn(b"Cache-Control: no-store", headers)
                    with wave.open(io.BytesIO(data)) as wav:
                        self.assertEqual((wav.getnchannels(), wav.getsampwidth(), wav.getframerate()),
                                         (1, 2, 16000))
                        self.assertEqual(wav.readframes(10), pcm)
            self.assertEqual(run("audio", "id=4"), b"404")
            self.assertEqual(run("audio", "id=24"), b"404")
            self.assertEqual(run("audio", "id=../5"), b"400")
            self.assertEqual(run("audio", "id=4294967296"), b"400")
            (records / "06.entry").unlink()
            (records / "06.entry").symlink_to(records / "07.entry")
            self.assertEqual(run("audio", "id=6"), b"404")
            run("detect")
            rows = json.loads(run("list"))["events"][:2]
            self.assertEqual(
                [(event["id"], event["score"], event["threshold"], event["matched"],
                  event["recording"], event["reason"]) for event in rows],
                [(27, 0.812, 0.46, True, True, ""), (26, 0.443, 0.46, False, True, "below_threshold")],
            )
            _, data = run("audio", "id=27").split(b"\r\n\r\n", 1)
            with wave.open(io.BytesIO(data)) as wav:
                self.assertEqual(wav.getnframes(), 19840)
                self.assertEqual(wav.readframes(19840), b"".join(
                    (1 + sample % 30000).to_bytes(2, "little") for sample in range(17920, 37760)))
            run("sustained")
            event = json.loads(run("list"))["events"][0]
            self.assertEqual((event["score"], event["reason"], event["matched"]), (0.998, "phrase", False))
            _, data = run("audio", f"id={event['id']}").split(b"\r\n\r\n", 1)
            with wave.open(io.BytesIO(data)) as wav:
                self.assertEqual(wav.getnframes(), 22400)
                self.assertEqual(wav.readframes(22400), b"".join(
                    (1 + sample % 30000).to_bytes(2, "little") for sample in range(4480, 26880)))
            run("grouped")
            matched, missed = json.loads(run("list"))["events"][:2]
            self.assertEqual((matched["id"], missed["id"]), (30, 29))
            self.assertEqual((matched["word"], matched["matched"], matched["score"]),
                             ("你好小智", True, 0.81))
            self.assertEqual((missed["word"], missed["matched"], missed["score"], missed["reason"]),
                             ("你好管家", False, 1.0, "phrase"))
            self.assertEqual(matched["alternatives"], [{"word": "你好管家", "score": 0.93,
                                                         "threshold": 0.46, "matched": False,
                                                         "reason": "competing"}])
            self.assertEqual(missed["alternatives"], [{"word": "你好小智", "score": 0.45,
                                                        "threshold": 0.46, "matched": False,
                                                        "reason": "below_threshold"}])
            _, data = run("audio", "id=29").split(b"\r\n\r\n", 1)
            with wave.open(io.BytesIO(data)) as wav:
                self.assertEqual(wav.getnframes(), 22400)
                self.assertEqual(len(data), 44 + 22400 * 2)


if __name__ == "__main__":
    unittest.main()

