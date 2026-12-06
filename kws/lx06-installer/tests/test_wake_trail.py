"""T04 runtime glue: genuine confirmation snapshots and bounded PCM evidence."""
import json
import math
import os
from pathlib import Path
import select
import struct
import subprocess
import tempfile
import unittest
import wave

ROOT = Path(__file__).resolve().parents[1]
W = ROOT / "hooks/wakeword"
HARNESS = r'''
#define main detector_main
#include "wakeword_template.c"
#undef main
#include <assert.h>
static void test_pcm(int16_t *block,int index,int marker) {
    for(int i=0;i<BLOCK_SAMPLES;i++) {
        double t=(index*BLOCK_SAMPLES+i)/16000.;
        double env=.38+.62*pow(sin(13*t),2);
        double phase=6.2831853*(140*t+34*t*t+2*sin(8*t));
        block[i]=(int16_t)(env*(4200*sin(phase)+2300*sin(2*phase)));
    }
    block[0]=marker;
}
int main(int argc, char **argv) {
    assert(argc == 3);
    if(!strcmp(argv[2],"stable")) {
        float scores[2]={.209f,.28f}, gates[2]={.212f,.228f};
        int ends[2]={7120,7120},width[2]={39680,39680},windows[2]={2,2};
        float hist[2][WW_MAX_WINDOWS][3]={0};
        #define STABLE() wake_stable_single_candidate(2,7200,39680,scores,gates,ends,width,windows,hist)
        assert(STABLE());
        ends[1]=7200;assert(!STABLE()); /* improving runner outside near band */
        ends[1]=7120;scores[1]=.25f;assert(!STABLE()); /* runner entered band */
        scores[1]=.28f;ends[0]=7200;assert(!STABLE());
        ends[0]=7120;width[0]=38400;assert(!STABLE()); /* longer runner */
        width[0]=39680;hist[1][1][0]=99;assert(!STABLE());
        hist[1][1][0]=.28f;ends[1]=0;assert(!STABLE());
        return 0;
    }
    float ring[3] = {99,99,99}, snapshot[3];
    for (int step=0; step<12; step++) {
        ring[step%3]=(float)step;
        p05_save_trail(snapshot,ring,step);
        if(step>=2) for(int j=0;j<3;j++) assert(snapshot[j]==step-2+j);
    }
    Model models[2] = {{0}};
    strcpy(models[0].label,"alpha"); strcpy(models[1].label,"beta");
    float scores[2]={.18f,99}, rms[2]={1200,0}, gates[2]={.24f,.24f};
    float trails[2][3]={{.14f,.18f,.16f},{0,0,0}};
    int wins[2]={16000,0}, ends[2]={1840,0};
    int cooldown=0, used=32000;
    int16_t block[BLOCK_SAMPLES]={0};
    if(!strcmp(argv[2],"paired-near")) {
        paired=calloc(1,sizeof(*paired));
        assert(paired);
        for(int n=0;n<100;n++) {
            if(n>=42 && n<92) test_pcm(block,n-42,400);
            else memset(block,0,sizeof block);
            p05_ring_push(block);
        }
        gates[0]=.259392f;
        scores[0]=.288227f; rms[0]=317.44f;
        p05_decide(models,2,scores,rms,wins,trails,ends,gates,used,100,&cooldown,&used);
        assert(!cooldown && !p05_ev.live && !p05_seq);
        scores[0]=.264f;
        p05_decide(models,2,scores,rms,wins,trails,ends,gates,used,100,&cooldown,&used);
        assert(!cooldown && p05_ev.live && p05_seq==1);
        p05_flush_event();
        free(paired);
        return 0;
    }
    if(!strcmp(argv[2],"replay")) {
        /* First utterance spans 250..327. One shifted window is published
         * 76 frames later, after distinct speech has already started. */
        for(int n=0;n<416;n++) {
            if(n>=250 && n<328) test_pcm(block,n-250,1000+n);
            else if(n>=360 && n<405) test_pcm(block,n-360,1000+n);
            else memset(block,0,sizeof block);
            p05_ring_push(block);
            if(n==339 || n==415) {
                scores[0]=.26f; scores[1]=.40f;
                wins[0]=38400; wins[1]=40000; ends[1]=60;  /* stale other word */
                ends[0]=(n==339 ? 328 : 340)*20;
                p05_decide(models,2,scores,rms,wins,trails,ends,gates,used,n+1,&cooldown,&used);
                assert(!cooldown && used==32000 && p05_seq==1);
            }
        }
        ends[0]=405*20;
        p05_decide(models,2,scores,rms,wins,trails,ends,gates,used,416,&cooldown,&used);
        assert(!cooldown && used==32000 && p05_seq==2);
        p05_flush_event();
        return 0;
    }
    for(int n=0;n<100;n++) {
        if(n>=42 && n<92) test_pcm(block,n-42,n);
        else { memset(block,0,sizeof block); block[0]=(int16_t)n; }
        p05_ring_push(block);
    }
    if(!strcmp(argv[2],"order")) {
        p05_ev.live=1; strcpy(p05_ev.id,"prior");
    }
    p05_decide(models,2,scores,rms,wins,trails,ends,gates,used,100,&cooldown,&used);
    assert(cooldown==75 && used==0);
    if(!strncmp(argv[2],"receipt-",8)) {
        p05_ev.receipt_id=queued_receipt_id=17;
        pending_after=pending_ticket.stamp=pair_now_ms();
        assert(p05_receipt_pending());
        pending_after=0;
        published_receipt_id=!strcmp(argv[2],"receipt-published") ? 17 : 16;
        assert(!p05_receipt_pending());
    }
    if(!strcmp(argv[2],"full")) for(int n=0;n<100;n++) p05_ring_push(block);
    if(!strcmp(argv[2],"partial")) p05_ring_push(block);
    p05_flush_event();
    return 0;
}
'''


class TrailTests(unittest.TestCase):
    def test_early_arbitration_requires_all_durations_and_stable_competition(self):
        subprocess.run([self.binary,'unused','stable'],check=True,timeout=5)

    @classmethod
    def setUpClass(cls):
        cls.build = tempfile.TemporaryDirectory(prefix="lx06-trail-build-")
        source = Path(cls.build.name) / "trail.c"
        source.write_text(HARNESS)
        cls.binary = Path(cls.build.name) / "trail"
        subprocess.run(["gcc", "-O2", "-DWW_MFCC=3", "-I", str(W), str(source),
                        "-o", str(cls.binary), "-lm"], check=True, capture_output=True)
        cls.detector = Path(cls.build.name) / "detector"
        subprocess.run(["gcc", "-O2", "-DWW_MFCC=3", str(W / "wakeword_template.c"),
                        "-o", str(cls.detector), "-lm"], check=True, capture_output=True)

    @classmethod
    def tearDownClass(cls):
        cls.build.cleanup()

    def execute(self, mode, memory=32768):
        folder = tempfile.TemporaryDirectory(prefix="lx06-trail-")
        self.addCleanup(folder.cleanup)
        path = Path(folder.name)
        memfile = path / "meminfo"
        memfile.write_text(f"MemAvailable: {memory} kB\n")
        env = {**os.environ, "LX06_WAKE_MEMINFO": str(memfile), "LX06_WAKE_FORENSICS_DIR": str(path / "events"),
               "LX06_WAKE_DATA": str(path / "unused-data"), "LX06_WAKE_FORENSICS": "1", "LX06_WAKE_CLOUD_VERIFY": "off"}
        if mode == "replay":
            env["LX06_WAKE_CLOUD_VERIFY"] = "on"
        if mode == "order":
            memfile.unlink()
            os.mkfifo(memfile)
            proc = subprocess.Popen([str(self.binary), str(path), mode], env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            try:
                # Event persistence blocks at this FIFO. WAKE must already be
                # readable while no writer exists, including a pending old event.
                self.assertTrue(select.select([proc.stdout], [], [], 2)[0], "WAKE blocked behind prior evidence I/O")
                self.assertTrue(proc.stdout.readline().startswith(b"WAKE alpha"))
                fd = os.open(memfile, os.O_WRONLY)
                # Release only the first blocked read through the FIFO; later
                # opens see a regular file. No sleeps or scheduling assumptions.
                memfile.unlink()
                memfile.write_text("MemAvailable: 32768 kB\n")
                os.write(fd, b"MemAvailable: 32768 kB\n")
                os.close(fd)
                _, err = proc.communicate(timeout=5)
                self.assertEqual(proc.returncode, 0, err)
            finally:
                if proc.poll() is None:
                    proc.kill()
                    proc.communicate()
        else:
            subprocess.run([str(self.binary), str(path), mode], env=env, check=True, capture_output=True, timeout=5)
        events = [json.loads(p.read_text()) for p in sorted((path / "events").glob("*.json")) if p.stem != "prior"]
        if mode == "replay":
            self.assertEqual(len(events), 2)
            return events, path
        self.assertEqual(len(events), 1)
        return events[0], path

    def test_real_three_scores_chronological_window_and_unobserved_word(self):
        event, _ = self.execute("partial")
        observed, missing = event["words"]
        self.assertEqual(observed["trail"], [.14, .18, .16])
        self.assertEqual(observed["score"], max(observed["trail"]))
        self.assertEqual((observed["window"], observed["trail_end_ms"], observed["trail_hop_ms"]), (16000, 1840, 80))
        self.assertEqual(missing["trail"], [None] * 3)
        self.assertEqual(missing["window"], 0)
        self.assertFalse(event["cloud"]["sent"])

    def test_saved_event_distinguishes_its_receipt_from_a_previous_publication(self):
        event, _ = self.execute("receipt-published")
        self.assertEqual((event["result"], event["dispatched"]), ("dispatch", "alpha"))
        event, _ = self.execute("receipt-cancelled")
        self.assertEqual((event["result"], event["dispatched"]), ("unpaired", ""))

    def test_no_cloud_diagnostics_keep_only_near_scores_in_diagnostic_range(self):
        event, _ = self.execute("paired-near")
        self.assertEqual((event["result"], event["dispatched"]), ("near_miss", ""))
        self.assertAlmostEqual(event["words"][0]["score"], .264, places=6)

    def test_partial_and_full_post_audio_match_wav_frames(self):
        for mode, post in (("partial", 2880), ("full", 32000)):
            with self.subTest(mode=mode):
                event, path = self.execute(mode)
                self.assertEqual(event["post"], mode)
                self.assertEqual((event["pre_samples"], event["post_samples"]), (22400, post))
                with wave.open(str(path / "events" / (event["id"] + ".wav")), "rb") as wav:
                    self.assertEqual(wav.getnframes(), 22400 + post)
                    self.assertEqual(struct.unpack("<h", wav.readframes(1))[0], 22)

    def test_wrapped_clip_keeps_keyword_onset_and_same_utterance_is_saved_once(self):
        events, path = self.execute("replay")
        for event, first, spoken, score_end in zip(events, (188, 265), (250, 375), (328, 405)):
            self.assertEqual(event["result"], "near_miss")
            self.assertEqual(event["words"][0]["trail_end_ms"], score_end * 20)
            self.assertEqual(event["clip_start_sample"], first * 320)
            self.assertEqual(event["pre_samples"], (score_end - first) * 320)
            with wave.open(str(path / "events" / (event["id"] + ".wav")), "rb") as wav:
                self.assertLessEqual(wav.getnframes(), 64000)
                self.assertEqual(wav.getnframes(), event["pre_samples"] + event["post_samples"])
                wav.setpos((spoken - first) * 320)
                self.assertEqual(struct.unpack("<h", wav.readframes(1))[0], 1000 + spoken)
        for event in events:
            self.assertFalse(event["cloud"]["sent"])
            self.assertEqual(event["cloud"]["verdict"], "not_eligible")

    def test_low_memory_explicitly_unavailable_and_json_only(self):
        event, path = self.execute("partial", memory=16383)
        self.assertFalse(event["audio"])
        self.assertEqual(event["post"], "unavailable")
        self.assertEqual(event["post_samples"], 0)
        self.assertFalse(list((path / "events").glob("*.wav")))

    def test_wake_precedes_even_a_previous_event_write(self):
        self.execute("order")

    def test_actual_continuous_detector_records_the_same_score_as_its_trail(self):
        with tempfile.TemporaryDirectory(prefix="lx06-real-trail-") as folder:
            path = Path(folder)
            recs = []
            for n in range(3):
                def sample(t):
                    phase = 2 * math.pi * ((160+n*.25)*t + 34*t*t + 2*math.sin(8*t))
                    return int((.15+.85*math.sin(13*t)**2)*(4800*math.sin(phase)+2200*math.sin(2*phase)))
                raw = struct.pack("<16000h", *(sample(i/16000) for i in range(16000)))
                rec = path / f"{n}.wav"
                with wave.open(str(rec), "wb") as wav:
                    wav.setparams((1, 2, 16000, 0, "NONE", "not compressed"))
                    wav.writeframes(raw)
                recs.append(rec)
            model = path / "model.lwt"
            subprocess.run([str(self.detector), "train", "alpha", str(model), *map(str, recs)], check=True, capture_output=True)
            mem = path / "meminfo"
            mem.write_text("MemAvailable: 32768 kB\n")
            env = {**os.environ, "LX06_WAKE_MEMINFO": str(mem), "LX06_WAKE_FORENSICS": "1",
                   "LX06_WAKE_CLOUD_VERIFY": "off", "LX06_WAKE_FORENSICS_DIR": str(path / "events")}
            stream = b"\0\0" * 16000 + raw + b"\0\0" * 40000
            args = [str(self.detector), "detect", f"alpha={model}:0.24"]
            result = subprocess.run(args, input=stream, env=env, check=True, capture_output=True)
            plain = subprocess.run(args, input=stream, env={**env, "LX06_WAKE_FORENSICS": "0"}, check=True, capture_output=True)
            self.assertEqual(result.stdout, plain.stdout)
            self.assertIn(b"WAKE alpha", result.stdout)
            events = [json.loads(p.read_text()) for p in (path / "events").glob("*.json")]
            self.assertTrue(events)
            for event in events:
                word = event["words"][0]
                self.assertAlmostEqual(word["score"], max(word["trail"]), places=6)
                self.assertGreater(word["trail_end_ms"], 0)


if __name__ == "__main__":
    unittest.main()
