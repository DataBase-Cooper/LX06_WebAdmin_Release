"""Exercise real enrollment calibration, atomic binding and the shared duration-bank detector."""
import fcntl
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
import wave
from record_fixture import recorder_fixture

ROOT=Path(__file__).resolve().parents[1]
RECS=ROOT/'docs/evidence/20261028-wake-stability/doubao-user-fix/before/wakeword/recs/豆包豆包'

class AutoCalibrationTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp=tempfile.TemporaryDirectory(dir=os.environ.get('LX06_TEST_SCRATCH'))
        cls.bin=Path(cls.tmp.name)
        for name,flags in [('wakeword_template',['-DWW_MFCC=3']),('wakeword_calibrate',[])]:
            subprocess.run(['gcc','-O3','-ffast-math',*flags,str(ROOT/'hooks/wakeword'/(name+'.c')),
                            '-o',str(cls.bin/name),'-lm'],check=True,capture_output=True)

    @classmethod
    def tearDownClass(cls): cls.tmp.cleanup()

    def prepare(self,root):
        data=root/'data'; runtime=root/'runtime'; runtime.mkdir(exist_ok=True)
        rec=data/'recs/豆包豆包'; rec.mkdir(parents=True)
        for n in range(1,6): shutil.copyfile(RECS/f'{n}.wav',rec/f'{n}.wav')
        conf=data/'wakeword.conf'
        conf.write_text('word=豆包豆包|threshold=0.18|link=xz_watch.sh|enabled=0|custom=keep\nword=other|threshold=0.1\n')
        for name in ('wakeword_template','wakeword_calibrate'):shutil.copyfile(self.bin/name,runtime/name);(runtime/name).chmod(0o755)
        self.install_script(root,runtime)
        return data,runtime

    def install_script(self,root,runtime):
        text=(ROOT/'hooks/wakeword/ww-train.sh').read_text().replace('base=/usr/lib/lx06/wakeword','base='+str(runtime))
        text=text.replace('data=/data/wakeword','data='+str(root/'data')).replace('/tmp/ww-train-',str(root/'train-'))
        text=text.replace('/tmp/lx06-ww-mutate.lock',str(root/'mutate.lock'))
        (runtime/'ww-train.sh').write_text(text)

    def train(self,runtime):
        return subprocess.run(['sh',str(runtime/'ww-train.sh'),'豆包豆包'],capture_output=True,text=True,timeout=30)

    def test_real_recordings_binding_holdout_and_all_phase_recall(self):
        with tempfile.TemporaryDirectory(dir=os.environ.get('LX06_TEST_SCRATCH')) as td:
            root=Path(td);data,runtime=self.prepare(root)
            result=self.train(runtime);self.assertEqual(result.returncode,0,result.stderr)
            text=(data/'wakeword.conf').read_text();line=text.splitlines()[0]
            fields=dict(x.split('=',1) for x in line.split('|'));gate=float(fields['threshold'])
            self.assertGreater(gate,0);self.assertLessEqual(gate,.35)
            self.assertEqual(fields['feature'],'mfcc-lifter32:8:duration-bank2-candidate2-norm')
            model=data/'models/豆包豆包.lwt'
            self.assertEqual(fields['model_sha256'],hashlib.sha256(model.read_bytes()).hexdigest())
            self.assertIn('link=xz_watch.sh|enabled=0|custom=keep',text)
            self.assertIn('word=other|threshold=0.1',text)
            # The real unchanged production detector checks every recording and
            # a held-out user recording at four distinct input alignments.
            for wav in [*(RECS/f'{n}.wav' for n in range(1,6)),RECS/'_test.wav']:
                with wave.open(str(wav)) as stream:pcm=stream.readframes(stream.getnframes())
                for phase in range(4):
                    audio=bytes(16000+phase*640)+pcm+bytes(64000)
                    actual=subprocess.run([str(runtime/'wakeword_template'),'detect',f'word={model}:{gate}'],input=audio,capture_output=True,check=True)
                    self.assertIn(b'WAKE word',actual.stdout,(wav.name,phase,actual.stderr))
            old=model.read_bytes();(data/'recs/豆包豆包/2.wav').unlink()
            result=self.train(runtime);self.assertEqual(result.returncode,0,result.stderr)
            self.assertNotEqual(model.read_bytes(),old)
            self.assertIn(hashlib.sha256(model.read_bytes()).hexdigest(),(data/'wakeword.conf').read_text())

    def test_bad_recording_failed_training_and_lock_preserve_published_model(self):
        with tempfile.TemporaryDirectory(dir=os.environ.get('LX06_TEST_SCRATCH')) as td:
            root=Path(td);data,runtime=self.prepare(root)
            self.assertEqual(self.train(runtime).returncode,0)
            model=data/'models/豆包豆包.lwt';old=model.read_bytes();conf=(data/'wakeword.conf').read_bytes()
            with (root/'mutate.lock').open('w') as lock:
                fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
                self.assertNotEqual(self.train(runtime).returncode,0)
            with wave.open(str(data/'recs/豆包豆包/8.wav'),'wb') as out:
                out.setparams((1,2,16000,0,'NONE',''));out.writeframes(bytes(32000))
            result=self.train(runtime);self.assertNotEqual(result.returncode,0)
            self.assertIn('第8条',result.stdout)
            self.assertEqual(model.read_bytes(),old);self.assertEqual((data/'wakeword.conf').read_bytes(),conf)
            # A different feature must not inherit MFCC numeric thresholds.
            (runtime/'wakeword_template').write_text('#!/bin/sh\necho FEATURE embedding-int8 model_version=7 dimension=96\n')
            self.assertNotEqual(self.train(runtime).returncode,0)
            self.assertEqual(model.read_bytes(),old);self.assertEqual((data/'wakeword.conf').read_bytes(),conf)

    def test_third_recording_automatically_trains_and_binds_without_manual_save(self):
        with recorder_fixture() as (root,run):
            runtime=root/'runtime';self.install_script(root,runtime)
            shutil.copyfile(self.bin/'wakeword_calibrate',runtime/'wakeword_calibrate');(runtime/'wakeword_calibrate').chmod(0o755)
            data=root/'data';data.mkdir();(data/'wakeword.conf').write_text('word=小智小智|threshold=0.18|link=|enabled=1\n')
            # Substitute only acoustic capture; train/info/calibrate remain real.
            (runtime/'wakeword_template').write_text('#!/usr/bin/env python3\nimport os,sys,shutil\nif sys.argv[1]=="capture":\n sys.stdin.buffer.read();shutil.copyfile('+repr(str(RECS/'1.wav'))+',sys.argv[2])\nelse:os.execv('+repr(str(self.bin/'wakeword_template'))+',["wakeword_template",*sys.argv[1:]])\n')
            for i in range(3):
                (root/'audio-delivered').unlink(missing_ok=True)
                result,state=run();self.assertEqual(result.returncode,0,(state,result.stderr,(root/'wake.log').read_text() if (root/'wake.log').exists() else 'no capture log'));self.assertEqual(state['status'],'done')
            model=data/'models/小智小智.lwt';self.assertTrue(model.exists())
            self.assertIn('自动阈值已保存',state['detail'])
            self.assertIn(hashlib.sha256(model.read_bytes()).hexdigest(),(data/'wakeword.conf').read_text())

    @unittest.skipUnless(os.environ.get('LX06_ENROLLMENT_FIXTURE'), 'private user fixture not requested')
    def test_complete_natural_enrollment_without_inflating_live_gate(self):
        fixture=Path(os.environ['LX06_ENROLLMENT_FIXTURE'])
        with tempfile.TemporaryDirectory(dir=os.environ.get('LX06_TEST_SCRATCH')) as td:
            root=Path(td)
            wavs=sorted((fixture/'recs/小智你好').glob('[0-9]*.wav'))
            self.assertEqual(len(wavs),4)
            model=root/'model'
            subprocess.run([str(self.bin/'wakeword_template'),'train','小智你好',str(model),*map(str,wavs)],check=True,capture_output=True)
            result=subprocess.run([str(self.bin/'wakeword_calibrate'),str(model),*map(str,wavs)],capture_output=True,text=True)
            self.assertEqual(result.returncode,0,result.stderr)
            gate=float(result.stdout.split()[1])
            self.assertLess(gate,.32) # Previously failed requesting 0.374303.
            for wav in wavs:
                with wave.open(str(wav)) as stream:pcm=stream.readframes(stream.getnframes())
                for phase in range(4):
                    actual=subprocess.run([str(self.bin/'wakeword_template'),'detect',f'word={model}:{gate}'],input=bytes(16000+phase*640)+pcm+bytes(64000),capture_output=True,check=True)
                    self.assertIn(b'WAKE word',actual.stdout,(wav.name,phase))
            # A recording of another phrase must still fail consistency.
            bad=[*wavs[:3],fixture/'recs/贾维斯/1.wav']
            subprocess.run([str(self.bin/'wakeword_template'),'train','小智你好',str(model),*map(str,bad)],check=True,capture_output=True)
            result=subprocess.run([str(self.bin/'wakeword_calibrate'),str(model),*map(str,bad)],capture_output=True,text=True)
            self.assertNotEqual(result.returncode,0)
            self.assertIn('reason=consistency',result.stderr)

if __name__=='__main__':unittest.main()
