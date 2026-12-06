"""Opt-in five-word/private-voice acceptance; fixture bytes are never exported.

LX06_WAKE_CORPUS_ROOT contains wake-multi-rc16 and wake-mantou-diagnostic.
This runs real calibration/detection at several registration orders and gains.
Attenuation simulates level only, not real far-field reverberation or stock VPM.
"""
import array
import os
import math
import random
from pathlib import Path
import subprocess
import tempfile
import unittest
import wave

ROOT=Path(__file__).resolve().parents[1]

def pcm(path):
    with wave.open(str(path)) as f:
        assert (f.getframerate(),f.getnchannels(),f.getsampwidth())==(16000,1,2)
        return f.readframes(f.getnframes())


class CorpusIsolation(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        folder=os.environ.get('LX06_WAKE_CORPUS_ROOT')
        if not folder:raise unittest.SkipTest('private five-word corpus not supplied')
        cls.temp=tempfile.TemporaryDirectory();cls.addClassCleanup(cls.temp.cleanup);cls.work=Path(cls.temp.name)
        for name,flags in [('wakeword_template',['-DWW_MFCC=3']),('wakeword_calibrate',[])]:
            subprocess.run(['gcc','-O3','-ffast-math',*flags,str(ROOT/'hooks/wakeword'/(name+'.c')),'-lm','-o',str(cls.work/name)],check=True)
        cls.rows=[]
        for key in ('wake-multi-rc16','wake-mantou-diagnostic'):
            fixture=Path(folder)/key
            for model in sorted((fixture/'before/models').glob('*.lwt')):
                recs=sorted((fixture/'before/recs'/model.stem).glob('*.wav'))
                result=subprocess.run([str(cls.work/'wakeword_calibrate'),str(model),*map(str,recs)],check=True,capture_output=True,text=True)
                gate=float(result.stdout.split()[1]);assert gate<=.24
                cls.rows.append((model.stem,f'{model.stem}={model}:{gate}',recs))
        assert len(cls.rows)==5

    def detect(self,raw,args=None):
        r=subprocess.run([str(self.work/'wakeword_template'),'detect',*(args or [row[1] for row in self.rows])],input=raw,capture_output=True,check=True)
        return [line.split()[1] for line in r.stdout.decode().splitlines()]

    def test_independent_gate_blocks_other_enrollments_even_without_their_models(self):
        for expected,arg,recs in self.rows:
            for label,_,others in self.rows:
                for path in others:
                    with self.subTest(model=expected,spoken=label,record=path.name):
                        events=self.detect(bytes(16000)+pcm(path)+bytes(80000),[arg])
                        self.assertEqual(events,[label] if expected==label else [])

    def test_registration_order_and_all_phases_do_not_change_word_identity(self):
        stream=bytes(32000)
        for _,_,recs in self.rows:stream+=pcm(recs[0])+bytes(128000)
        order=[row[1] for row in self.rows];expected=[row[0] for row in self.rows]
        for shift in range(5):
            for args in (order[shift:]+order[:shift],(order[shift:]+order[:shift])[::-1]):
                self.assertEqual(self.detect(stream,args),expected)
        for label,_,recs in self.rows:
            for phase in range(4):
                self.assertEqual(self.detect(bytes(16000+640*phase)+pcm(recs[0])+bytes(80000)),[label])

    def test_quiet_clean_speech_is_not_amplified_or_given_a_wider_gate(self):
        for label,_,recs in self.rows:
            values=array.array('h',pcm(recs[0]))
            for gain in (1,.3,.15):
                scaled=array.array('h',(round(v*gain) for v in values))
                self.assertEqual(self.detect(bytes(16000)+scaled.tobytes()+bytes(80000)),[label])
            # Train/calibrate actual quiet recordings, not only quiet inference.
            quiet=[]
            for i,path in enumerate(recs):
                samples=array.array('h',(round(v*.15) for v in array.array('h',pcm(path))))
                out=self.work/f'quiet-{i}.wav';quiet.append(out)
                with wave.open(str(out),'wb') as f:f.setparams((1,2,16000,0,'NONE',''));f.writeframes(samples.tobytes())
            model=self.work/'quiet.lwt'
            subprocess.run([str(self.work/'wakeword_template'),'train',label,str(model),*map(str,quiet)],check=True,capture_output=True)
            cal=subprocess.run([str(self.work/'wakeword_calibrate'),str(model),*map(str,quiet)],capture_output=True,text=True)
            # Weak/inconsistent input may be rejected explicitly; never broaden
            # the threshold to compensate for details missing after denoising.
            if cal.returncode:
                self.assertIn('CALIBRATION_REJECT',cal.stderr)
            else:
                gate=float(cal.stdout.split()[1]);self.assertLessEqual(gate,.24)
                for path in quiet:
                    self.assertEqual(self.detect(bytes(16000)+pcm(path)+bytes(80000),[f'{label}={model}:{gate}']),[label])

    def test_degraded_enrollment_never_borrows_another_words_gate(self):
        # Reproducible stress only: low-pass loss of detail, a delayed weak
        # reflection and stationary noise. This is NOT a measured room impulse
        # response or a substitute for recording through the stock far-field VPM.
        accepted=0
        for label,_,recs in self.rows:
            for noise_ratio in (.04,.12):
                degraded=[]
                for i,path in enumerate(recs):
                    source=array.array('h',pcm(path));filtered=[];state=0.
                    for v in source:
                        state+=.35*(v-state);filtered.append(state*.25)
                    level=math.sqrt(sum(v*v for v in filtered)/len(filtered))
                    rng=random.Random(931+i);delay=1280
                    samples=array.array('h',(max(-32768,min(32767,round(v+
                        (.12*filtered[j-delay] if j>=delay else 0)+
                        rng.gauss(0,level*noise_ratio)))) for j,v in enumerate(filtered)))
                    out=self.work/f'degraded-{i}.wav';degraded.append(out)
                    with wave.open(str(out),'wb') as f:
                        f.setparams((1,2,16000,0,'NONE',''));f.writeframes(samples.tobytes())
                model=self.work/'degraded.lwt'
                subprocess.run([str(self.work/'wakeword_template'),'train',label,str(model),*map(str,degraded)],check=True,capture_output=True)
                cal=subprocess.run([str(self.work/'wakeword_calibrate'),str(model),*map(str,degraded)],capture_output=True,text=True)
                if cal.returncode:
                    self.assertIn('CALIBRATION_REJECT',cal.stderr);continue
                accepted+=1;gate=float(cal.stdout.split()[1]);self.assertLessEqual(gate,.24)
                arg=f'{label}={model}:{gate}'
                for path in degraded:
                    self.assertEqual(self.detect(bytes(16000)+pcm(path)+bytes(80000),[arg]),[label])
                for other,_,others in self.rows:
                    if other!=label:
                        for path in others:
                            self.assertEqual(self.detect(bytes(16000)+pcm(path)+bytes(80000),[arg]),[])
        self.assertGreater(accepted,0,'stress must exercise accepted models too')


if __name__=='__main__':unittest.main()
