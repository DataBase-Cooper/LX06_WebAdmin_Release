"""Real supervisors, inherited channels, forked backends and lease fencing."""
import array
import os
from pathlib import Path
import signal
import socket
import subprocess
import tempfile
import time
import unittest

ROOT=Path(__file__).resolve().parents[1]

class DialogLights(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory(prefix='lx06-lights-')
        self.p=Path(self.tmp.name); self.log=self.p/'led.log'
        self.owner=self.p/'owner';self.run=self.p/'session-run';self.api=self.p/'light'
        self.mem=self.p/'meminfo';self.mem.write_text('MemAvailable: 100000 kB\nMemFree: 32000 kB\n')
        driver='''#!/usr/bin/python3
import os,sys,time,json
from pathlib import Path
with open(os.environ['LIGHT_LOG'],'a',buffering=1) as log:
 log.write(sys.argv[5]+' '+str(json.loads(sys.argv[6])['L'])+'\\n')
 if os.environ.get('BLOCK_LED')=='1': time.sleep(30)
'''
        for name in ['ubus']:
            f=self.p/name;f.write_text(driver);f.chmod(0o755)
        subprocess.run(['gcc','-O2',f'-DLX06_SESSION_FILE="{self.owner}"',
                        f'-DLX06_LED_UBUS="{self.p}/ubus"',f'-DLX06_SILENT_FILE="{self.p}/silent"',f'-DLX06_MEMINFO_FILE="{self.mem}"',
                        str(ROOT/'hooks/xiaoai/session-run.c'),'-o',str(self.run)],check=True)
        subprocess.run(['gcc','-O2',str(ROOT/'hooks/xiaoai/dialog-light.c'),'-o',str(self.api)],check=True)
        self.env=dict(os.environ,LX06_DIALOG_LIGHTS='1',LIGHT_LOG=str(self.log),LIGHT_API=str(self.api))
        self.children=[]

    def tearDown(self):
        for process in self.children:
            if process.poll() is None:process.terminate();process.wait(6)
            process.stderr.close()
        self.tmp.cleanup()

    def start(self,code,extra=None):
        env=self.env.copy();env.update(extra or {})
        process=subprocess.Popen([str(self.run),'run','fixture','python3','-c',code],env=env,stderr=subprocess.PIPE)
        self.children.append(process);return process

    def rows(self):return self.log.read_text().splitlines() if self.log.exists() else []

    def wait_for(self,predicate,timeout=4):
        end=time.monotonic()+timeout
        while not predicate():
            self.assertLess(time.monotonic(),end);time.sleep(.01)

    def test_states_deduplicate_and_end_before_unlock(self):
        code='''import os,subprocess,time
for state in ['wake','wake','thinking','speaking','interrupted','listening','ending']:
 subprocess.run([os.environ['LIGHT_API'],state],check=True,pass_fds=(int(os.environ['LX06_DIALOG_FD']),))
 time.sleep(.22)
'''
        process=self.start(code);self.assertEqual(process.wait(5),0)
        shown=[x for x in self.rows() if x.startswith('show ')]
        self.assertEqual(shown,['show 1','show 2','show 3','show 1','show 11'])
        self.assertEqual(self.rows()[-1],'shut 11')
        self.assertEqual(subprocess.run([str(self.run),'busy']).returncode,1)
        self.assertTrue(all(x.split()[1] in ['1','2','3','9','11','14'] for x in self.rows()))
        for effect in (1, 2, 3):
            start = self.rows().index(f'show {effect}')
            self.assertEqual(self.rows()[start + 1], 'shut 14')

    def test_preempt_keeps_dialogue_lit_until_session_cleanup(self):
        # Exercise the actual session supervisor, inherited light API and the
        # production preempt command; ubus alone is replaced by a call recorder.
        marker=self.p/'advance'
        code=f'''import os,subprocess,time
from pathlib import Path
p=Path({str(marker)!r})
for i,state in enumerate(['listening','thinking','speaking','ending']):
 subprocess.run([os.environ['LIGHT_API'],state],check=True,pass_fds=(int(os.environ['LX06_DIALOG_FD']),))
 Path(str(p)+'.'+state).touch()
 while not Path(str(p)+'.'+str(i+1)).exists(): time.sleep(.01)
'''
        process=self.start(code)
        for i,effect in enumerate((1,2,3),1):
            self.wait_for(lambda: f'show {effect}' in self.rows())
            # Wait for that worker's complete transition, not just its show.
            self.wait_for(lambda: self.rows() and self.rows()[-1]=='shut 11')
            self.assertIsNone(process.poll())
            marker.with_name(marker.name+'.'+str(i)).touch()
        self.wait_for(lambda: marker.with_name(marker.name+'.ending').exists())
        time.sleep(.3)  # An ending message is only a segment end, not session end.
        rows=self.rows();self.assertEqual(rows.count('show 11'),0)
        self.assertNotIn('shut 3',rows[rows.index('show 3')+1:])
        self.assertEqual(subprocess.run([str(self.run),'preempt'],timeout=3).returncode,0)
        self.assertEqual(process.wait(5),0)
        rows=self.rows();self.assertIn('show 11',rows)
        self.assertIn('shut 3',rows[rows.index('show 11')+1:])
        self.assertEqual(rows[-1],'shut 11')
        self.assertEqual(subprocess.run([str(self.run),'busy']).returncode,1)

    def test_no_opt_in_does_not_touch_system_lights(self):
        process=self.start('pass',{'LX06_DIALOG_LIGHTS':'0'})
        self.assertEqual(process.wait(3),0);self.assertEqual(self.rows(),[])

    def test_crash_timeout_and_preempt_cleanup(self):
        for mode in ['crash','timeout','preempt']:
            with self.subTest(mode=mode):
                process=self.start('import os,signal,time;time.sleep(.3);'+
                    ('os.kill(os.getpid(),signal.SIGSEGV)' if mode=='crash' else 'time.sleep(30)'),
                    {'LX06_SESSION_MAX_SECONDS':'1'} if mode=='timeout' else {})
                if mode=='preempt':
                    self.wait_for(lambda:'show 1' in self.rows());process.send_signal(signal.SIGUSR1)
                self.assertEqual(process.wait(5),{'crash':139,'timeout':124,'preempt':0}[mode])
                self.assertEqual(self.rows()[-1],'shut 11')
                self.assertEqual(subprocess.run([str(self.run),'busy']).returncode,1)
                self.log.unlink()

    def test_hung_backend_does_not_hold_audio_or_handoff_forever(self):
        marker=self.p/'audio-progress'
        process=self.start(f'import time;from pathlib import Path;time.sleep(.15);Path({str(marker)!r}).touch();time.sleep(30)',{'BLOCK_LED':'1'})
        self.wait_for(marker.exists,.8)
        start=time.monotonic();process.send_signal(signal.SIGUSR1)
        self.assertEqual(process.wait(4),0)
        self.assertLess(time.monotonic()-start,3)
        self.assertIn('backend failed',process.stderr.read().decode())

    def test_channel_cannot_control_next_owner(self):
        address=str(self.p/'transfer');listener=socket.socket(socket.AF_UNIX,socket.SOCK_DGRAM);listener.bind(address)
        listener.settimeout(3)
        process=self.start(f'''import socket,os,array,time
s=socket.socket(socket.AF_UNIX,socket.SOCK_DGRAM)
s.sendmsg([os.environ['LX06_DIALOG_CHANNEL'].encode()],[(socket.SOL_SOCKET,socket.SCM_RIGHTS,array.array('i',[int(os.environ['LX06_DIALOG_FD'])]))],0,{address!r})
time.sleep(.3)
''')
        identity,ancillary,_,_=listener.recvmsg(100,socket.CMSG_SPACE(4));listener.close()
        fds=array.array('i');fds.frombytes(ancillary[0][2][:4]);fd=fds[0]
        try:
            self.assertEqual(process.wait(4),0)
            later=self.start('import time;time.sleep(30)')
            self.wait_for(lambda:self.rows()[-1]=='shut 11' and self.rows().count('show 1')==2)
            before=self.rows()
            result=subprocess.run([str(self.api),'speaking'],env=dict(self.env,LX06_DIALOG_FD=str(fd),LX06_DIALOG_CHANNEL=identity.decode()),pass_fds=(fd,))
            self.assertEqual(result.returncode,1);time.sleep(.15);self.assertEqual(self.rows(),before)
            later.send_signal(signal.SIGUSR1);later.wait(4)
        finally:os.close(fd)

    def test_reused_fd_and_invalid_state_are_rejected(self):
        left,right=socket.socketpair(socket.AF_UNIX,socket.SOCK_DGRAM)
        try:
            result=subprocess.run([str(self.api),'speaking'],env=dict(self.env,LX06_DIALOG_FD=str(right.fileno()),LX06_DIALOG_CHANNEL='socket:[0]'),pass_fds=(right.fileno(),))
            self.assertEqual(result.returncode,1)
            self.assertEqual(subprocess.run([str(self.api),'arbitrary']).returncode,2)
        finally:left.close();right.close()

    def test_silent_setting_keeps_system_lights_off(self):
        (self.p/'silent').write_text('1\n')
        process=self.start('import time;time.sleep(.4)')
        self.assertEqual(process.wait(3),0)
        self.assertFalse(any(s.startswith('show ') for s in self.rows()))

    def test_free_reserve_refuses_and_sheds_only_session(self):
        # Remaining memory is MemAvailable. Only a reading below 13 MiB is tight.
        self.mem.write_text('MemAvailable: 12000 kB\nMemFree: 7000 kB\n')
        refused=self.start('raise RuntimeError("must not launch")')
        self.assertEqual(refused.wait(3),125);self.assertEqual(self.rows(),[])
        self.mem.write_text('MemAvailable: 24000 kB\nMemFree: 12000 kB\n')
        process=self.start('import time;time.sleep(30)')
        self.wait_for(lambda:'show 1' in self.rows())
        self.mem.write_text('MemAvailable: 12000 kB\nMemFree: 5200 kB\n')
        self.assertEqual(process.wait(4),125)
        self.assertIn('memory pressure',process.stderr.read().decode())
        self.assertEqual(self.rows()[-1],'shut 11')

    def test_reclaimable_cache_does_not_kill_healthy_session(self):
        self.mem.write_text('MemAvailable: 28540 kB\nMemFree: 6028 kB\n')
        process=self.start('import time;time.sleep(.5)')
        self.assertEqual(process.wait(3),0)
        self.assertNotIn('memory pressure',process.stderr.read().decode())
        self.assertIn('show 1',self.rows())

if __name__=='__main__':unittest.main()
