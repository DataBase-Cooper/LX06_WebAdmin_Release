"""T07/T08 real C all-word calibration. Synthetic audio, no device/network."""
import hashlib
import json
import math
import os
from pathlib import Path
import re
import shlex
import shutil
import struct
import subprocess
import tempfile
import unittest
import wave

W = Path(__file__).resolve().parents[1] / 'hooks/wakeword'
FEATURE = 'mfcc-lifter32:8:duration-bank2-candidate2-norm'
NAMES = ('甲甲甲甲', '乙乙乙乙')

class Joint(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory(prefix='lane-a-joint-')
        cls.root = Path(cls.tmp.name)
        for name, source, flags in [('tpl','wakeword_template.c',['-DWW_MFCC=3']),('cal','wakeword_calibrate.c',[]),('cal-ref','wakeword_calibrate.c',['-DWW_DISABLE_MEL_CACHE']),('store','ww_store.c',['-DWW_STORE_TOOL'])]:
            subprocess.run(['gcc','-O2',*flags,str(W/source),'-lm','-o',str(cls.root/name)],check=True,capture_output=True)
        cls.seed = cls.root/'seed';(cls.seed/'models').mkdir(parents=True)
        lines=[]
        for name in NAMES:
            rec=cls.seed/'recs'/name;rec.mkdir(parents=True)
            files=[]
            for n in range(1,7):
                p=rec/f'{n}.wav';files.append(str(p))
                with wave.open(str(p),'w') as f:
                    f.setparams((1,2,16000,0,'NONE',''))
                    f.writeframes(struct.pack('<16000h',*[int(6000*math.sin(2*math.pi*(440+n)*i/16000)) for i in range(16000)]))
            model=cls.seed/'models'/f'{name}.lwt'
            subprocess.run([str(cls.root/'tpl'),'train',name,str(model),*files],check=True,capture_output=True)
            digest=hashlib.sha256(model.read_bytes()).hexdigest()
            lines.append(f'word={name}|threshold=0.24|enabled=1|link=placeholder.sh|feature={FEATURE}|model_sha256={digest}|unknown=keep')
        (cls.seed/'wakeword.conf').write_text('official=untouched\n'+'\n'.join(lines)+'\n')
        (cls.seed/'official_xiaoai').write_text('0\n')

    @classmethod
    def tearDownClass(cls): cls.tmp.cleanup()

    def fixture(self):
        temp=tempfile.TemporaryDirectory(prefix='case-',dir=self.root);self.addCleanup(temp.cleanup)
        p=Path(temp.name);shutil.copytree(self.seed,p/'data');return p

    def run_joint(self,p,crash=None,binary='cal',extra=()):
        env={**os.environ,'LX06_WAKE_FORENSICS_DIR':str(p/'forensics')}
        if crash: env['WW_STORE_CRASH']=crash
        return subprocess.run([str(self.root/binary),'joint',str(p/'data'),str(p/'reports'),*extra],capture_output=True,text=True,env=env,timeout=90)

    def reports(self,p):
        run=p/'reports'/(p/'reports/latest').read_text().strip()
        return run,json.loads((run/'original.json').read_text()),json.loads((run/'calibrated.json').read_text())

    def test_original_preserved_conflicts_disabled_and_cache_agrees(self):
        p=self.fixture();r=self.run_joint(p);self.assertEqual(r.returncode,0,r.stderr)
        run,raw,after=self.reports(p)
        frozen=(run/'original.json').read_bytes()
        self.assertTrue(all(w['conflict'] for w in raw['words']))
        self.assertTrue(any(c['c']<1 for c in raw['cells'] if c['actual']!=c['model']))
        self.assertNotEqual(raw,after)
        self.assertEqual((run/'original.json').read_bytes(),frozen)
        for word in after['words']:
            self.assertLessEqual(word['next_threshold'],word['threshold'])
        conf=(p/'data/wakeword.conf').read_text()
        self.assertEqual(conf.count('enabled=0'),2)
        self.assertEqual(conf.count('unknown=keep'),2)
        self.assertIn('official=untouched',conf)
        self.assertEqual((p/'data/official_xiaoai').read_text(),'0\n')
        # Re-run identical source input without mel cache, including all C scores.
        q=self.fixture();r=self.run_joint(q,binary='cal-ref');self.assertEqual(r.returncode,0,r.stderr)
        _,refraw,refafter=self.reports(q)
        self.assertEqual(raw,refraw)
        self.assertEqual(after,refafter)

    def test_crash_order_original_then_disable_and_atomic_conf(self):
        for point in ('joint-after-original','joint-after-disable'):
            with self.subTest(point=point):
                p=self.fixture();before=(p/'data/wakeword.conf').read_bytes()
                r=self.run_joint(p,point);self.assertEqual(r.returncode,99,r.stderr)
                run=p/'reports'/(p/'reports/latest').read_text().strip()
                raw=json.loads((run/'original.json').read_text());self.assertEqual(raw['phase'],'original')
                self.assertFalse((run/'calibrated.json').exists())
                now=(p/'data/wakeword.conf').read_bytes()
                if point.endswith('original'): self.assertEqual(before,now)
                else: self.assertEqual(now.count(b'enabled=0'),2)

        # A first candidate can have no cross conflicts, yet still need the
        # final holdout/quiet pass. A stop during it must leave it disabled.
        p=self.fixture()
        conf=p/'data/wakeword.conf'
        word=conf.read_text().splitlines()[1].replace('enabled=1', 'enabled=0')
        conf.write_text(word+'|p05_pending=1|p05_requested=1\n')
        r=self.run_joint(p,'joint-after-disable')
        self.assertEqual(r.returncode,99,r.stderr)
        self.assertIn('enabled=0',conf.read_text())
        self.assertIn('p05_pending=1|p05_requested=1',conf.read_text())

    def test_invalid_model_or_recordings_do_not_publish(self):
        for bad in ('hash','count','changed-audio','invalid-threshold'):
            with self.subTest(bad=bad):
                p=self.fixture();conf=p/'data/wakeword.conf';before=conf.read_bytes()
                extra=()
                if bad=='hash': (p/'data/models'/f'{NAMES[0]}.lwt').write_bytes(b'invalid')
                if bad=='count': (p/'data/recs'/NAMES[0]/'6.wav').unlink()
                if bad=='changed-audio': shutil.copyfile(p/'data/recs'/NAMES[0]/'2.wav',p/'data/recs'/NAMES[0]/'1.wav')
                if bad=='invalid-threshold': extra=(NAMES[0],'nan')
                r=self.run_joint(p,extra=extra);self.assertNotEqual(r.returncode,0)
                self.assertEqual(conf.read_bytes(),before)
                self.assertFalse((p/'reports/latest').exists())

    def test_changed_model_can_recertify_a_stricter_prior_gate(self):
        for negative in (False, True):
            with self.subTest(negative=negative):
                p = self.fixture()
                data = p/'data'
                name = NAMES[0]
                conf = data/'wakeword.conf'
                previous = conf.read_text().splitlines()[1].replace('threshold=0.24', 'threshold=0.000001')
                conf.write_text(previous+'\n')
                cmd = [self.root/'store']
                subprocess.run([*cmd, 'mark-unready', data, name], check=True)
                recs = data/'recs'/name
                for index in (5, 6):
                    (recs/f'{index}.wav').unlink()
                files = sorted(recs.glob('*.wav'))
                model = p/'replacement'
                subprocess.run([self.root/'tpl', 'train', name, model, *files], check=True, capture_output=True)
                cal = subprocess.run([self.root/'cal', model, *files], check=True, capture_output=True, text=True)
                gate = cal.stdout.split()[1]
                # The independently proposed gate may be in the newly supported
                # interval. Joint calibration must still certify its own minimum.
                self.assertLessEqual(float(gate), .255)
                candidate = '0.255000'
                digest = hashlib.sha256(model.read_bytes()).hexdigest()
                subprocess.run([*cmd, 'publish-candidate', data, name, model, candidate, FEATURE, digest], check=True)
                self.assertIn('threshold=0.000001|', conf.read_text())
                self.assertIn(f'p05_candidate={candidate}', conf.read_text())
                self.assertIn('enabled=0|p05_pending=1', conf.read_text())
                if negative:
                    diag = p/'forensics'
                    diag.mkdir()
                    shutil.copyfile(files[0],diag/'negative.wav')
                    (diag/'negative.json').write_text(json.dumps(
                        {'label':{'should_be':'不是唤醒词','cross_sample':True}},
                        ensure_ascii=False, separators=(',',':')))
                result = self.run_joint(p)
                self.assertEqual(result.returncode, 0, result.stderr)
                fields = dict(field.split('=',1) for field in conf.read_text().strip().split('|'))
                self.assertEqual(fields['enabled'], '0' if negative else '1')
                self.assertEqual(fields['p05_conflict'], '1' if negative else '0')
                if negative:
                    self.assertEqual(fields['p05_accepted_gate'], '0.000001')
                else:
                    self.assertGreater(float(fields['p05_accepted_gate']), .000001)
                    self.assertLessEqual(float(fields['p05_accepted_gate']), float(gate))

    def test_real_train_script_runs_all_word_pipeline_and_failed_input_keeps_candidate_disabled(self):
        p=self.fixture();data=p/'data';runtime=p/'runtime';runtime.mkdir()
        for source,dest in [('tpl','wakeword_template'),('cal','wakeword_calibrate'),('store','ww_store')]:
            shutil.copyfile(self.root/source,runtime/dest);(runtime/dest).chmod(0o755)
        script=(W/'ww-train.sh').read_text().replace('/tmp/',str(p)+'/').replace('/usr/lib/lx06/wakeword',str(runtime)).replace('/data/wakeword',str(data))
        (runtime/'ww-train.sh').write_text(script)
        conf=data/'wakeword.conf'
        # One newly added model: no prior calibration identity, so its default
        # .18 is not mistaken for a previously accepted calibrated threshold.
        conf.write_text('official=untouched\n'+f'word={NAMES[0]}|threshold=0.18|enabled=1|link=placeholder.sh|feature=|model_sha256=\n')
        (data/'models'/f'{NAMES[0]}.lwt').unlink()
        # An upgraded speaker can already have four recordings but no model.
        own_recs = data/'recs'/NAMES[0]
        for index in (5, 6):
            (own_recs/f'{index}.wav').unlink()
        original = {wav.name: wav.read_bytes() for wav in own_recs.glob('*.wav')}
        env={**os.environ,'LX06_WAKE_FORENSICS_DIR':str(p/'none')}
        r=subprocess.run(['sh',str(runtime/'ww-train.sh'),NAMES[0]],env=env,capture_output=True,text=True,timeout=90)
        self.assertEqual(r.returncode,0,(r.stdout,r.stderr))
        self.assertEqual({wav.name: wav.read_bytes() for wav in own_recs.glob('*.wav')}, original)
        self.assertTrue((data/'models'/f'{NAMES[0]}.lwt').stat().st_size > 0)
        text=conf.read_text();self.assertNotIn('p05_pending=1',text);self.assertIn(FEATURE,text)
        self.assertEqual(text.count('|feature='),1)
        self.assertEqual(text.count('|model_sha256='),1)
        self.assertTrue((p/'lx06-wake-joint/latest').exists())
        old_gate=float(text.split('threshold=')[1].split('|')[0])
        # A rejected additional clip must not invalidate the enabled model
        # or change any previously enrolled sample.
        retained=(data/'models'/f'{NAMES[0]}.lwt').read_bytes()
        invalid=p/'invalid.wav'
        invalid.write_bytes(b'invalid')
        check=subprocess.run(['sh',str(runtime/'ww-train.sh'),NAMES[0],'--check-append','5',str(invalid)],
                             env=env,capture_output=True,text=True,timeout=90)
        self.assertNotEqual(check.returncode,0)
        self.assertIn('录音质量不合格',check.stdout)
        check=subprocess.run(['sh',str(runtime/'ww-train.sh'),NAMES[0],'--check-replace','2',str(invalid)],
                             env=env,capture_output=True,text=True,timeout=90)
        self.assertNotEqual(check.returncode,0)
        self.assertIn('第2条录音质量不合格',check.stdout)
        self.assertEqual(conf.read_text(),text)
        self.assertEqual((data/'models'/f'{NAMES[0]}.lwt').read_bytes(),retained)
        self.assertEqual({wav.name:wav.read_bytes() for wav in own_recs.glob('*.wav')},original)
        # An existing bad peer prevents completion; newly published candidate
        # stays disabled/pending and cannot be enabled through the Web API.
        peer=(self.seed/'wakeword.conf').read_text().splitlines()[2]
        conf.write_text(text+peer+'\n');(data/'recs'/NAMES[1]/'6.wav').unlink()
        r=subprocess.run(['sh',str(runtime/'ww-train.sh'),NAMES[0]],env=env,capture_output=True,text=True,timeout=90)
        self.assertNotEqual(r.returncode,0)
        own=conf.read_text().splitlines()[1]
        self.assertIn('enabled=0',own);self.assertIn('p05_pending=1',own)
        self.assertLessEqual(float(own.split('threshold=')[1].split('|')[0]),old_gate)

    def test_acceptance_not_used_and_opted_in_diagnostics_used(self):
        p=self.fixture()
        # Malformed acceptance/calibration names outside recs must not be read.
        (p/'data/acceptance').mkdir();(p/'data/acceptance/bad.wav').write_bytes(b'never tune on this')
        diag=p/'forensics';diag.mkdir()
        # An explicitly opted-in malformed diagnostic is an error, not skipped.
        (diag/'event.json').write_text('{"label":{"should_be":"不是唤醒词","cross_sample":true}}')
        (diag/'event.wav').write_bytes(b'invalid')
        before=(p/'data/wakeword.conf').read_bytes()
        self.assertNotEqual(self.run_joint(p).returncode,0)
        self.assertEqual((p/'data/wakeword.conf').read_bytes(),before)
        # Removing opt-in excludes that private sample from tuning.
        (diag/'event.json').write_text('{"label":{"should_be":"不是唤醒词","cross_sample":false}}')
        self.assertEqual(self.run_joint(p).returncode,0)

    @unittest.skipUnless(os.environ.get('LX06_DOUBAO_FIVE_RECS'), 'private five-recording fixture not supplied')
    def test_each_production_duration_can_certify_a_held_out_recording(self):
        fixture=Path(os.environ['LX06_DOUBAO_FIVE_RECS'])
        word='豆包豆包'
        for count,gate in ((3,0.24),(4,0.225),(5,0.212)):
            with self.subTest(count=count):
                p=self.fixture()
                recordings=p/'data/recs'/word
                recordings.mkdir()
                files=[]
                for n in range(1,count+1):
                    dest=recordings/f'{n}.wav'
                    shutil.copyfile(fixture/dest.name,dest)
                    files.append(dest)
                model=p/'data/models'/f'{word}.lwt'
                subprocess.run([self.root/'tpl','train',word,model,*files],check=True,capture_output=True)
                digest=hashlib.sha256(model.read_bytes()).hexdigest()
                conf=p/'data/wakeword.conf'
                conf.write_text(f'word={word}|threshold={gate}|enabled=1|link=|feature={FEATURE}|model_sha256={digest}\n')
                run=self.run_joint(p)
                self.assertEqual(run.returncode,0,run.stderr)
                self.assertIn('enabled=1|p05_conflict=0',conf.read_text())
                self.assertIn(f'|threshold={gate:.6f}|',conf.read_text())
                for f in files:
                    with wave.open(str(f)) as w:
                        audio=w.readframes(w.getnframes())
                    for phase in range(4):
                        raw=bytes(16000+640*phase)+audio+bytes(80000)
                        det=subprocess.run([self.root/'tpl','detect',f'{word}={model}:{gate}'],
                                           input=raw,capture_output=True,check=True)
                        wakes=[line for line in det.stdout.splitlines() if line.startswith(b'WAKE ')]
                        self.assertEqual(len(wakes),1,(f.name,phase,det.stdout))

    @unittest.skipUnless(shutil.which('qemu-arm') and shutil.which('arm-linux-gnueabihf-gcc'),
                         'requires GNU ARM compiler and QEMU')
    def test_arm_trainer_and_joint_reproduce_four_recording_features(self):
        p = self.fixture()
        wake = p/'hooks/wakeword'
        wake.mkdir(parents=True)
        for pattern in ('*.c', '*.h', '*.inc', 'build_ww_mfcc.sh'):
            for source in W.glob(pattern):
                shutil.copyfile(source, wake/source.name)
        (p/'hooks/xiaoai').mkdir()
        for header in ('glibc_ni_trap.h', 'wake-capture-frame.h', 'session-epoch.h', 'session-owner.h'):
            shutil.copyfile(W.parent/'xiaoai'/header, p/'hooks/xiaoai'/header)
        json_src=Path('runtime/doubao/src')
        (p/json_src).mkdir(parents=True)
        for filename in ('json.c','json.h'):
            shutil.copyfile(W.parents[1]/json_src/filename,p/json_src/filename)
        env = dict(os.environ, CC='arm-linux-gnueabihf-gcc', OPUS_A='', OPUS_INC='',
                   LX06_WAKE_FORENSICS_DIR=str(p/'empty'))
        subprocess.run(['sh', 'build_ww_mfcc.sh', 'robust'], cwd=wake, env=env, check=True,
                       capture_output=True, timeout=90)
        runtime = p/'arm-tools'
        runtime.mkdir()
        for name, binary in [('wakeword_template','wakeword_template_mfcc_robust'),
                             ('wakeword_calibrate','wakeword_calibrate'), ('ww_store','ww_store')]:
            wrapper = runtime/name
            wrapper.write_text('#!/bin/sh\nexec qemu-arm ' + shlex.quote(str(wake/'build'/binary)) + ' "$@"\n')
            wrapper.chmod(0o700)
        name = NAMES[0]
        data = p/'data'
        conf = data/'wakeword.conf'
        conf.write_text(f'word={name}|threshold=0.18|enabled=1|feature=|model_sha256=\n')
        (data/'models'/f'{name}.lwt').unlink()
        for index in (5, 6):
            (data/'recs'/name/f'{index}.wav').unlink()
        script = (W/'ww-train.sh').read_text().replace('/tmp/', str(p)+'/')
        script = script.replace('/data/wakeword',str(data)).replace('/usr/lib/lx06/wakeword',str(runtime))
        (runtime/'ww-train.sh').write_text(script)
        run = subprocess.run(['sh',str(runtime/'ww-train.sh'),name],env=env,capture_output=True,
                             text=True,timeout=120)
        self.assertEqual(run.returncode, 0, (run.stdout, run.stderr))
        self.assertIn('JOINT_SAVED', run.stderr)
        accepted = conf.read_text()
        self.assertIn('enabled=1|p05_conflict=0', accepted)
        self.assertRegex(accepted, r'\|p05_accepted_gate=0\.[0-9]{6}\|')
        # An old failed first training attempt has no accepted limit. A
        # candidate release must be able to correct that old draft in place.
        failed_draft = re.sub(r'\|p05_accepted_gate=[0-9.]+', '', accepted)
        failed_draft = re.sub(r'\|threshold=[0-9.]+', '|threshold=0.000001', failed_draft)
        failed_draft = failed_draft.replace('enabled=1|p05_conflict=0', 'enabled=0|p05_conflict=1')
        conf.write_text(failed_draft)
        run = subprocess.run(['sh',str(runtime/'ww-train.sh'),name],env=env,capture_output=True,
                             text=True,timeout=120)
        self.assertEqual(run.returncode, 0, (run.stdout, run.stderr))
        self.assertNotIn('|threshold=0.000001|', conf.read_text())
        # Preserve a previous strict gate; report the original sparse file
        # numbers when the current four recordings cannot satisfy that gate.
        conf.write_text(re.sub(r'\|p05_accepted_gate=[0-9.]+', '|p05_accepted_gate=0.000001',
                               conf.read_text()))
        (data/'recs'/name/'4.wav').rename(data/'recs'/name/'6.wav')
        run = subprocess.run(['sh',str(runtime/'ww-train.sh'),name],env=env,capture_output=True,
                             text=True,timeout=120)
        self.assertNotEqual(run.returncode, 0)
        self.assertEqual(run.stdout.strip(), '第1、2、3、6条录音未通过校准，请重录')
        self.assertIn('threshold=0.000001|enabled=0|p05_conflict=1', conf.read_text())

if __name__=='__main__': unittest.main()
