"""T06: real C quality checks and offline shell entry, synthetic samples only."""
import math
import struct
import subprocess
import tempfile
import unittest
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
W = ROOT / 'hooks/wakeword'

class Enrollment(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory(prefix='lane-a-enroll-')
        cls.work = Path(cls.tmp.name)
        cls.bin = cls.work / 'wakeword_template'
        subprocess.run(['gcc', '-O2', '-DWW_MFCC=3', str(W/'wakeword_template.c'), '-lm', '-o', str(cls.bin)], check=True, capture_output=True)

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def quality(self, duration=1, amplitude=2000, clipped=False):
        path = self.work/'sample.wav'
        frames = [32767 if clipped else int(amplitude*math.sin(i*0.15)) for i in range(int(duration*16000))]
        with wave.open(str(path), 'w') as f:
            f.setparams((1, 2, 16000, 0, 'NONE', ''))
            f.writeframes(struct.pack('<'+'h'*len(frames), *frames))
        return subprocess.run([str(self.bin), 'quality', str(path)], capture_output=True, text=True)

    def test_duration_volume_and_clipping(self):
        for duration in (.5, 1, 2.5):
            self.assertEqual(self.quality(duration).returncode, 0)
        for duration in (.49, 2.51, 6):
            self.assertNotEqual(self.quality(duration).returncode, 0)
        self.assertIn('音量过低', self.quality(amplitude=50).stderr)
        self.assertIn('削波', self.quality(clipped=True).stderr)

    def test_one_or_two_never_invoke_training(self):
        for count in (1, 2):
            with self.subTest(count=count), tempfile.TemporaryDirectory() as td:
                p = Path(td); base=p/'bin'; base.mkdir(); data=p/'data'
                rec=data/'recs/测试测试'; rec.mkdir(parents=True)
                for i in range(1,count+1): (rec/f'{i}.wav').write_bytes(b'synthetic')
                tpl=base/'wakeword_template'
                tpl.write_text('#!/bin/sh\necho unexpected >> '+str(p/'called')+'\nexit 1\n'); tpl.chmod(0o755)
                script=p/'train.sh'
                script.write_text((W/'ww-train.sh').read_text().replace('/usr/lib/lx06/wakeword',str(base)).replace('/data/wakeword',str(data)).replace('/tmp/',td+'/'))
                r=subprocess.run(['sh',str(script),'测试测试'], capture_output=True, text=True)
                self.assertEqual(r.returncode,2, r.stderr)
                self.assertIn('3 条',r.stdout)
                self.assertFalse((p/'called').exists())

    def test_recorder_trains_on_third_and_stops_at_five(self):
        from record_fixture import recorder_fixture
        with recorder_fixture() as (root,run):
            runtime=root/'runtime'
            (runtime/'ww-train.sh').write_text('#!/bin/sh\necho trained >> '+str(root/'trained')+'\necho synthetic-training-done\n')
            store=runtime/'ww_store'
            store.write_text('#!/bin/sh\n[ "$1" = mark-unready ]\n')
            store.chmod(0o755)
            for n in range(1,6):
                (root/'audio-delivered').unlink(missing_ok=True)
                result,state=run()
                self.assertEqual(result.returncode,0,(state,result.stderr))
                self.assertEqual(state['status'],'done')
                self.assertEqual((root/'trained').exists(),n>=3)
                if n>=3:self.assertEqual(len((root/'trained').read_text().splitlines()),n-2)
            rec = root/'data/recs/小智小智'
            saved = {p.name: p.read_bytes() for p in rec.glob('*.wav')}
            self.assertEqual(set(saved), {f'{n}.wav' for n in range(1, 6)})
            trained = (root/'trained').read_bytes()
            (root/'audio-delivered').unlink(missing_ok=True)
            result,state=run();self.assertNotEqual(result.returncode,0)
            self.assertIn('最多保留5条',state['detail'].replace(' ',''))
            self.assertEqual({p.name: p.read_bytes() for p in rec.glob('*.wav')}, saved)
            self.assertEqual((root/'trained').read_bytes(), trained)

    def test_rejected_fourth_recording_keeps_accepted_word(self):
        from record_fixture import recorder_fixture
        with recorder_fixture() as (root,run):
            data=root/'data'
            word='小智小智'
            rec=data/'recs'/word
            rec.mkdir(parents=True)
            for n in (1,2,3):
                (rec/f'{n}.wav').write_bytes(f'sample {n}'.encode())
            (data/'models').mkdir()
            model=data/'models'/f'{word}.lwt'
            model.write_bytes(b'accepted model')
            conf=data/'wakeword.conf'
            conf.write_text(f'word={word}|enabled=1|link=example.sh\n')
            (root/'runtime/ww-train.sh').write_text(
                '#!/bin/sh\n[ "$2" = --check-append ] && [ "$3" = 4 ] && [ -s "$4" ] || exit 2\n'
                'echo 第4条录音差异过大，请重录\nexit 1\n')
            before={p.relative_to(data):p.read_bytes() for p in data.rglob('*') if p.is_file()}
            result,state=run()
            self.assertNotEqual(result.returncode,0)
            self.assertIn('第4条录音差异过大',state['detail'])
            self.assertIn('原录音和模型已保留',state['detail'])
            self.assertEqual(before,{p.relative_to(data):p.read_bytes() for p in data.rglob('*') if p.is_file()})

    def test_replacement_quality_failure_preserves_old_and_asr_failure_removes_old_pinyin(self):
        from record_fixture import recorder_fixture
        with recorder_fixture() as (root,run):
            rec=root/'data/recs/小智小智';rec.mkdir(parents=True)
            (rec/'1.wav').write_bytes(b'original')
            (rec/'1.asr.json').write_text('{"status":"ok","pinyin":"old pinyin"}')
            result,state=run('quality',replace=1)
            self.assertNotEqual(result.returncode,0)
            self.assertEqual((rec/'1.wav').read_bytes(),b'original')
            self.assertIn('old pinyin',(rec/'1.asr.json').read_text())
            (root/'audio-delivered').unlink(missing_ok=True)
            (root/'runtime/ww-enroll-asr.sh').write_text('#!/bin/sh\nexit 1\n')
            result,state=run(replace=1)
            self.assertEqual(result.returncode,0,(state,result.stderr))
            self.assertFalse((rec/'1.asr.json').exists())
            self.assertIn('asr=needs_rerecord',state['detail'])

if __name__ == '__main__': unittest.main()
