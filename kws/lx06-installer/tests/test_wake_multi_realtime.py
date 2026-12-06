"""Opt-in private two-word/real acoustic regression, plus cache equivalence.

LX06_MULTI_WAKE_FIXTURE: before/models/*.lwt, before/recs/<word>/*.wav,
live.wav (each enrolled word twice), optional user-multi-*.wav.
The private recordings are never exported with this test.
"""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
import wave

ROOT=Path(__file__).resolve().parents[1]

def pcm(path):
    with wave.open(str(path)) as stream:return stream.readframes(stream.getnframes())

class MultiRealtimeTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        fixture=os.environ.get('LX06_MULTI_WAKE_FIXTURE')
        if not fixture:raise unittest.SkipTest('private multi-word recordings not supplied')
        cls.fixture=Path(fixture);cls.temp=tempfile.TemporaryDirectory();cls.work=Path(cls.temp.name)
        for name,source,flags in [('detector','wakeword_template',['-DWW_MFCC=3']),('reference','wakeword_template',['-DWW_MFCC=3','-DWW_DISABLE_MEL_CACHE']),('calibrate','wakeword_calibrate',[]),('calibrate_reference','wakeword_calibrate',['-DWW_DISABLE_MEL_CACHE'])]:
            subprocess.run(['gcc','-O3','-ffast-math',*flags,str(ROOT/'hooks/wakeword'/(source+'.c')),'-o',str(cls.work/name),'-lm'],check=True)
        cls.args=[];cls.models=list((cls.fixture/'before/models').glob('*.lwt'))
        for model in cls.models:
            recs=sorted((cls.fixture/'before/recs'/model.stem).glob('*.wav'))
            args=[str(model),*map(str,recs)]
            a=subprocess.check_output([str(cls.work/'calibrate'),*args],stderr=subprocess.DEVNULL,text=True)
            b=subprocess.check_output([str(cls.work/'calibrate_reference'),*args],stderr=subprocess.DEVNULL,text=True)
            if a!=b:raise AssertionError('cached calibration differs from reference')
            cls.args.append(f'{model.stem}={model}:{a.split()[1]}')

    @classmethod
    def tearDownClass(cls):cls.temp.cleanup()

    def detect(self,name,raw):
        return subprocess.run([str(self.work/name),'detect',*self.args],input=raw,capture_output=True,check=True).stdout.decode().splitlines()

    def test_two_words_each_wake_twice_and_cache_is_exact(self):
        raw=pcm(self.fixture/'live.wav')
        actual=self.detect('detector',raw)
        self.assertEqual(actual,self.detect('reference',raw))
        for model in self.models:self.assertEqual(sum(line.split()[1]==model.stem for line in actual),2,actual)

    def test_real_human_phrase_generalization(self):
        files=list(self.fixture.glob('user-multi-*.wav'))
        if not files:self.skipTest('human follow-up capture absent')
        events=[]
        for path in files:
            raw=pcm(path);actual=self.detect('detector',raw)
            self.assertEqual(actual,self.detect('reference',raw));events+=actual
        for model in self.models:self.assertTrue(any(line.split()[1]==model.stem for line in events),events)

if __name__=='__main__':unittest.main()
