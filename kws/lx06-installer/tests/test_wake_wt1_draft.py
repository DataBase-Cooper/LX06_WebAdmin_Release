"""Compile isolated WT1 patch in private TMP. Never edits production sources."""
from pathlib import Path
import hashlib
import importlib.util
import json
import os
import shutil
import subprocess
import tempfile
import unittest
from types import SimpleNamespace
from unittest.mock import Mock
ROOT=Path(__file__).resolve().parents[3]
D=ROOT/'docs/plan/parallel-evidence/a/wt1-draft'
X=ROOT/'kws/lx06-installer/hooks/xiaoai'
class Draft(unittest.TestCase):
    def test_patch_build_and_real_child_release(self):
        pins=json.loads((D/'inputs.json').read_text())
        for name,digest in pins['source_refs'].items():
            self.assertEqual(hashlib.sha256((ROOT/name).read_bytes()).hexdigest(),digest,name)
        with tempfile.TemporaryDirectory(prefix='lane-a-wt1-') as td:
            p=Path(td)
            for n in ('template-matcher.h','template-matcher.c','listen-window.h','listen-window.c','channel-route.h','session-owner.h'):
                shutil.copyfile(X/n,p/n)
            subprocess.run(['patch','--batch','--fuzz=0','-p1','-i',str(D/'matcher-listen.patch')],cwd=p,check=True,capture_output=True)
            cmd=['gcc','-std=c11','-O2','-Wall','-Wextra','-Werror','-Wno-unused-function','-DLX06_TEST_FIXTURE_ONLY','-I',str(p),'-I',str(D),str(D/'test-draft.c'),str(D/'dispatch-draft.c'),str(p/'template-matcher.c'),str(p/'listen-window.c'),'-o',str(p/'test')]
            if os.environ.get('LX06_WT1_SANITIZE')=='1':
                cmd[cmd.index('-O2')]='-O1'
                cmd[1:1]=['-g','-fsanitize=address,undefined','-fno-omit-frame-pointer']
            r=subprocess.run(cmd,capture_output=True,text=True);self.assertEqual(r.returncode,0,r.stderr)
            r=subprocess.run([str(p/'test')],capture_output=True,text=True,timeout=15);self.assertEqual(r.returncode,0,r.stderr)
            print(r.stdout.strip())
            r=subprocess.run(['gcc','-I',str(p),'-I',str(D),'-c',str(D/'dispatch-draft.c'),'-o',str(p/'no.o')],capture_output=True)
            self.assertNotEqual(r.returncode,0,'production must reject draft')

    def test_prompt_consumes_owner_stub(self):
        b=Path(os.environ.get('LX06_LANE_B_REFERENCE',str(ROOT.parent/'lane-b')))
        path=b/'kws/lx06-installer/tests/parallel/b/shared/stubs.py'
        if not path.exists():
            self.skipTest('B K5 stub absent; set LX06_LANE_B_REFERENCE (read-only)')
        expected=json.loads((D/'inputs.json').read_text())['external_reference_only']['sha256']
        self.assertEqual(hashlib.sha256(path.read_bytes()).hexdigest(),expected,'B stub changed; review owner contract before repinning')
        def module(name,path):
            spec=importlib.util.spec_from_file_location(name,path);m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m);return m
        owner=module('b_k5',path);consumer=module('prompt_consumer',D/'prompt-consumer.py')
        # The C suite separately exercises the real patched listen state machine.
        class Outcome:
            prompt='你要听什么歌？';prompt_pending=True
        class Window:
            def __init__(self):self.resumed=[];self.cancelled=[]
            def poll(self):return False,Outcome()
            def prompt_done(self,played,now):self.resumed.append((played,now))
            def cancel(self,now):self.cancelled.append(now)
        for status in ('done','failed','cancelled'):
            clock=owner.Clock();ann=owner.AnnounceStub(clock);w=Window();c=consumer.PromptConsumer(w,ann,clock,4,9)
            c.poll();self.assertIsNone(ann.poll(busy=True));self.assertIsNone(ann.active)
            playing=ann.poll(busy=False);self.assertEqual(playing['text'],Outcome.prompt)
            c.poll();self.assertEqual(c.sequence,1)
            clock.advance(40);ann.finish(status);c.complete(status,'prompt-1',4,9);self.assertEqual(w.resumed,[(status=='done',40)])
        clock=owner.Clock();ann=owner.AnnounceStub(clock);w=Window();c=consumer.PromptConsumer(w,ann,clock,4,9);c.poll()
        ann.poll(busy=False)
        self.assertFalse(c.cancel(4,8));self.assertTrue(c.cancel(4,9));ann.finish('cancelled');c.complete('cancelled','prompt-1',4,9)
        self.assertEqual(w.resumed,[]);self.assertEqual(w.cancelled,[0])

    def policy_consumer(self):
        # A-side callback policy only. This mock is NOT a K5 provider/stub or
        # audio implementation; the separate owner-consumption test may skip.
        spec=importlib.util.spec_from_file_location('a_prompt_policy',D/'prompt-consumer.py')
        m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
        window,port=Mock(),Mock();port.result.return_value='queued'
        window.prompt_done.return_value=0
        window.poll.return_value=(False,SimpleNamespace(prompt='你要听什么歌？',prompt_pending=True))
        return m.PromptConsumer(window,port,SimpleNamespace(ms=123),4,9),window,port

    def test_a_prompt_callback_fencing_not_audio(self):
        c,w,p=self.policy_consumer();c.poll();c.poll()
        self.assertEqual(p.result.call_count,1)
        p.poll.assert_not_called()
        for args in [('done','prompt-1',4,8),('done','prompt-2',4,9),('unknown','prompt-1',4,9)]:
            self.assertFalse(c.complete(*args))
        p.finish.assert_not_called();w.prompt_done.assert_not_called()
        self.assertTrue(c.complete('done','prompt-1',4,9))
        w.prompt_done.assert_called_once_with(True,123)
        w.poll.return_value=(True,SimpleNamespace(prompt='没听清，请再说一遍',prompt_pending=False))
        c.poll();self.assertEqual(c.sequence,2)
        self.assertFalse(c.complete('done','prompt-1',4,9))
        self.assertTrue(c.complete('done','prompt-2',4,9));self.assertTrue(c.done)

    def test_a_prompt_cancel_and_reopen_failure_not_audio(self):
        c,w,p=self.policy_consumer();c.poll()
        self.assertFalse(c.cancel(4,8));self.assertTrue(c.cancel(4,9))
        self.assertTrue(c.complete('done','prompt-1',4,9))
        w.prompt_done.assert_not_called();w.cancel.assert_called_once_with(123)
        self.assertFalse(c.complete('done','prompt-1',4,9))
        c,w,p=self.policy_consumer();w.prompt_done.return_value=-1;c.poll()
        self.assertTrue(c.complete('done','prompt-1',4,9));self.assertTrue(c.done)
