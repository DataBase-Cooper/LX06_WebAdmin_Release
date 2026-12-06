"""Real detector regression; private speech fixtures are opt-in, never exported.

LX06_WAKE_REGRESSION_DIR contains recs/{1..N}.wav, negative.wav, and optionally
source-*.wav. Missing speech skips acoustic cases explicitly, not a fake pass.
"""
import array
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
import wave

ROOT=Path(__file__).resolve().parents[1]

def pcm(path):
    with wave.open(str(path)) as stream:
        assert stream.getnchannels()==1 and stream.getsampwidth()==2 and stream.getframerate()==16000
        return stream.readframes(stream.getnframes())

class DurationBankTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temp=tempfile.TemporaryDirectory();cls.work=Path(cls.temp.name)
        for name,flags in [('wakeword_template',['-DWW_MFCC=3']),('wakeword_calibrate',[])]:
            subprocess.run(['gcc','-O3','-ffast-math',*flags,str(ROOT/'hooks/wakeword'/(name+'.c')),
                            '-o',str(cls.work/name),'-lm'],check=True,capture_output=True)
        folder=os.environ.get('LX06_WAKE_REGRESSION_DIR')
        cls.fixtures=Path(folder) if folder else None
        if cls.fixtures:
            cls.recs=sorted((cls.fixtures/'recs').glob('*.wav'))
            assert len(cls.recs)>=3 and (cls.fixtures/'negative.wav').is_file()
            cls.model=cls.work/'word.lwt'
            subprocess.run([str(cls.work/'wakeword_template'),'train','word',str(cls.model),*map(str,cls.recs)],check=True,capture_output=True)
            result=subprocess.run([str(cls.work/'wakeword_calibrate'),str(cls.model),*map(str,cls.recs)],check=True,capture_output=True,text=True)
            cls.gate=float(result.stdout.split()[1]);cls.identity=result.stdout.split()[2]

    @classmethod
    def tearDownClass(cls):cls.temp.cleanup()

    def detect(self,data):
        return subprocess.run([str(self.work/'wakeword_template'),'detect',f'word={self.model}:{self.gate}'],
                              input=data,capture_output=True,check=True).stdout.decode().splitlines()

    def test_identity_distinguishes_search_policy_without_changing_model_format(self):
        result=subprocess.check_output([str(self.work/'wakeword_template'),'info'],text=True)
        self.assertIn('FEATURE mfcc-lifter32 model_version=8 dimension=32',result)
        self.assertIn('calibration=duration-bank2-candidate2-norm',result)

    def test_variable_duration_recordings_each_trigger_once_at_all_phases(self):
        if not self.fixtures:self.skipTest('private speech fixtures not supplied')
        self.assertEqual(self.identity,'mfcc-lifter32:8:duration-bank2-candidate2-norm')
        self.assertLess(self.gate,.275,'held-out calibration must not reopen the observed false-wake gate')
        for rec in self.recs:
            for phase in range(4):
                with self.subTest(recording=rec.name,phase=phase):
                    events=self.detect(bytes(16000+640*phase)+pcm(rec)+bytes(80000))
                    self.assertEqual(len(events),1,events)
        # A fresh occurrence after a pause must still work; no conversation-wide
        # blanket suppression or permanent one-shot latch is permitted.
        data=bytes(16000)+pcm(self.recs[0])+bytes(96000)+pcm(self.recs[0])+bytes(80000)
        self.assertEqual(len(self.detect(data)),2)

    def test_recorded_false_phrase_and_controls_do_not_wake(self):
        if not self.fixtures:self.skipTest('private speech fixtures not supplied')
        for path in [self.fixtures/'negative.wav',*self.fixtures.glob('source-*.wav')]:
            for gain in (.7,1,1.4):
                values=array.array('h');values.frombytes(pcm(path))
                data=array.array('h',(max(-32768,min(32767,round(v*gain))) for v in values)).tobytes()
                with self.subTest(file=path.name,gain=gain):
                    self.assertEqual(self.detect(bytes(16000)+data+bytes(80000)),[])

if __name__=='__main__':unittest.main()
