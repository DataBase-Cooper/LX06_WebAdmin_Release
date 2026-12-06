"""Scope and handoff checks with real Linux processes, before device deployment."""
import fcntl
import os
from pathlib import Path
import signal
import struct
import subprocess
import tempfile
import time
import unittest
import ctypes

ROOT=Path(__file__).resolve().parent
class SessionOwnerTest(unittest.TestCase):
    def test_local_admission_retries_shared_observer_but_keeps_ticket_checks(self):
        with tempfile.TemporaryDirectory() as folder:
            base=Path(folder)
            exe, owner, memory, epoch=(base/name for name in ('run','owner','meminfo','owner.epoch'))
            owner.touch(mode=0o600)
            epoch.touch(mode=0o600)
            memory.write_text('MemFree: 16000 kB\nMemAvailable: 32000 kB\n')
            subprocess.run(['gcc','-O2','-Wall','-Wextra','-Werror',
                            f'-DLX06_SESSION_FILE="{owner}"',f'-DLX06_MEMINFO_FILE="{memory}"',
                            str(ROOT/'session-run.c'),'-o',str(exe)],check=True)
            first=bytes(range(1,17))
            next_epoch=bytes(range(17,33))

            def attempt(hold, expires, replace_epoch=False):
                epoch.write_bytes(first)
                with owner.open('rb') as observer:
                    fcntl.flock(observer,fcntl.LOCK_SH)
                    deadline=str(time.monotonic_ns()//1_000_000+expires)
                    with subprocess.Popen([exe,'run-local','test',first.hex(),deadline,'true'],
                                          stderr=subprocess.PIPE) as worker:
                        time.sleep(hold)
                        if replace_epoch:
                            epoch.write_bytes(next_epoch)
                        fcntl.flock(observer,fcntl.LOCK_UN)
                        log=worker.communicate(timeout=2)[1]
                        return worker.returncode,log

            self.assertEqual(attempt(.025,1000)[0],0)
            self.assertEqual(attempt(.055,25)[0],75)
            code,log=attempt(.025,1000,replace_epoch=True)
            self.assertEqual(code,75)
            self.assertIn(b'local admission lease',log)

    def test_reserve_dip_can_recover_before_group_is_reaped(self):
        with tempfile.TemporaryDirectory() as folder:
            base = Path(folder)
            exe, owner, mem = (base / name for name in ('run', 'owner', 'meminfo'))
            subprocess.run(['gcc', '-O2', '-Wall', '-Wextra', '-Werror',
                            f'-DLX06_SESSION_FILE="{owner}"', f'-DLX06_MEMINFO_FILE="{mem}"',
                            str(ROOT / 'session-run.c'), '-o', str(exe)], check=True)

            def set_memory(free, available):
                staged = mem.with_suffix('.new')
                staged.write_text(f'MemFree: {free} kB\nMemAvailable: {available} kB\n')
                staged.replace(mem)

            set_memory(16000, 32000)
            with subprocess.Popen([str(exe), 'run', 'dip', 'sleep', '30'],
                                  stderr=subprocess.PIPE) as runner:
                try:
                    expires = time.monotonic() + 2
                    while not owner.exists() or owner.stat().st_size != 96:
                        self.assertLess(time.monotonic(), expires)
                        time.sleep(.01)
                    set_memory(6100, 24000)
                    time.sleep(.55)
                    set_memory(16000, 32000)
                    time.sleep(.30)
                    self.assertIsNone(runner.poll())
                    set_memory(6100, 24000)
                    self.assertEqual(runner.wait(3), 125)
                    self.assertIn(b'reserve_grace_ms=1000', runner.stderr.read())
                finally:
                    if runner.poll() is None:
                        runner.terminate()
                        runner.wait(3)

    def test_memory_pressure_rejects_or_reaps_only_owned_group(self):
        with tempfile.TemporaryDirectory() as folder:
            base=Path(folder);exe=base/'run';owner=base/'owner';memory=base/'meminfo'
            subprocess.run(['gcc','-O2','-Wall','-Wextra','-Werror',
                '-DLX06_SESSION_FILE="'+str(owner)+'"','-DLX06_MEMINFO_FILE="'+str(memory)+'"',
                str(ROOT/'session-run.c'),'-o',str(exe)],check=True)
            unrelated=subprocess.Popen(['sleep','30']);runner=None
            try:
                for text in ('MemAvailable: 19000 kB\n','invalid\n'):
                    memory.write_text(text)
                    refused=subprocess.run([str(exe),'run','low','touch',str(base/'unexpected')],capture_output=True)
                    self.assertEqual(refused.returncode,125)
                    self.assertFalse((base/'unexpected').exists())
                memory.write_text('MemFree: 16000 kB\nMemAvailable: 32000 kB\n')
                runner=subprocess.Popen([str(exe),'run','pressure','sh','-c','trap "" TERM; sleep 30 & wait'],stderr=subprocess.PIPE)
                deadline=time.monotonic()+2
                while not owner.exists() or owner.stat().st_size!=96:
                    self.assertLess(time.monotonic(),deadline);time.sleep(.01)
                rec=struct.unpack('=IIIIQQ',owner.read_bytes()[:32]);group=rec[2]
                memory.write_text('MemFree: 6000 kB\nMemAvailable: 10000 kB\n')
                self.assertEqual(runner.wait(2),125)
                self.assertIn(b'memory pressure',runner.stderr.read())
                with self.assertRaises(ProcessLookupError):os.killpg(group,0)
                self.assertIsNone(unrelated.poll())
                self.assertEqual(subprocess.run([str(exe),'busy']).returncode,1)
                memory.write_text('MemFree: 16000 kB\nMemAvailable: 32000 kB\n')
                self.assertEqual(subprocess.run([str(exe),'run','recovered','true']).returncode,0)
            finally:
                unrelated.terminate();unrelated.wait()
                if runner is not None:
                    if runner.poll() is None:runner.terminate();runner.wait(3)
                    runner.stderr.close()

    def test_supervisor_and_leader_killed_lease_reaps_orphan(self):
        # Adopt orphan descendants in this test process so zombies cannot make
        # a dead group appear alive under a minimal container PID 1.
        self.assertEqual(ctypes.CDLL(None).prctl(36,1,0,0,0),0)
        with tempfile.TemporaryDirectory() as folder:
            base=Path(folder); exe=base/'run'; owner=base/'owner'; childfile=base/'child'
            subprocess.run(['gcc','-O2','-DLX06_SESSION_FILE="'+str(owner)+'"',str(ROOT/'session-run.c'),'-o',str(exe)],check=True)
            script='trap "" TERM; sleep 30 & echo $! > "$1"; wait'
            runner=subprocess.Popen([str(exe),'run','crash','sh','-c',script,'sh',str(childfile)],stderr=subprocess.PIPE)
            group=None; orphan=None
            try:
                deadline=time.monotonic()+2
                while not childfile.exists() or not childfile.read_text().strip():
                    self.assertLess(time.monotonic(),deadline);time.sleep(.01)
                rec=struct.unpack('=IIIIQQ',owner.read_bytes()[:32]); group=rec[2]
                orphan=int(childfile.read_text())
                runner.kill();runner.wait(2)
                os.kill(group,signal.SIGKILL)
                deadline=time.monotonic()+2
                while Path(f'/proc/{group}').exists():
                    try: os.waitpid(group,os.WNOHANG)
                    except ChildProcessError: pass
                    self.assertLess(time.monotonic(),deadline);time.sleep(.01)
                self.assertEqual(subprocess.run([str(exe),'busy']).returncode,0)
                self.assertEqual(subprocess.run([str(exe),'run','other','true']).returncode,75)
                self.assertEqual(subprocess.run([str(exe),'preempt']).returncode,0)
                os.waitpid(orphan,0); orphan=None
                self.assertEqual(subprocess.run([str(exe),'busy']).returncode,1)
            finally:
                if runner.poll() is None: runner.kill();runner.wait()
                runner.stderr.close()
                for pid in (group,orphan):
                    if pid:
                        try: os.kill(pid,signal.SIGKILL)
                        except ProcessLookupError: pass
                        try: os.waitpid(pid,0)
                        except ChildProcessError: pass

    def test_exclusion_preemption_and_exit_status(self):
        with tempfile.TemporaryDirectory() as folder:
            base=Path(folder); exe=base/'run'; owner=base/'owner'
            subprocess.run(['gcc','-O2','-Wall','-Wextra','-DLX06_SESSION_FILE="'+str(owner)+'"',str(ROOT/'session-run.c'),'-o',str(exe)],check=True)
            unrelated=subprocess.Popen(['sleep','30'])
            try:
                for sig in [signal.SIGUSR1,signal.SIGTERM]:
                    runner=subprocess.Popen([str(exe),'run','test','sh','-c','sleep 30 & wait'],stderr=subprocess.PIPE)
                    deadline=time.monotonic()+2
                    while not owner.exists() or owner.stat().st_size!=96:
                        self.assertLess(time.monotonic(),deadline);time.sleep(.01)
                    rec=struct.unpack('=IIIIQQ',owner.read_bytes()[:32]);group=rec[2]
                    self.assertEqual(owner.read_bytes()[32:],b'test'+bytes(60))
                    self.assertEqual(subprocess.run([str(exe),'run','other','true']).returncode,75)
                    self.assertEqual(subprocess.run([str(exe),'busy']).returncode,0)
                    start=time.monotonic(); runner.send_signal(sig)
                    self.assertEqual(runner.wait(2),0,runner.stderr.read())
                    runner.stderr.close()
                    self.assertLess(time.monotonic()-start,1)
                    with self.assertRaises(ProcessLookupError): os.killpg(group,0)
                    self.assertEqual(subprocess.run([str(exe),'busy']).returncode,1)
                    self.assertIsNone(unrelated.poll())
                self.assertEqual(subprocess.run([str(exe),'run','bad','sh','-c','exit 7']).returncode,7)
                expired=subprocess.run([str(exe),'run','timeout','sh','-c','trap "" TERM; sleep 30 & wait'],
                                       env=dict(os.environ,LX06_SESSION_MAX_SECONDS='1'),timeout=3)
                self.assertEqual(expired.returncode,124)
                self.assertEqual(subprocess.run([str(exe),'busy']).returncode,1)
                # A reused/unrelated PID with mismatched birth ticks must never
                # be signalled by a stale metadata record.
                owner.write_bytes(struct.pack('=IIIIQQ',0x3153584c,unrelated.pid,unrelated.pid,0,1,1))
                self.assertEqual(subprocess.run([str(exe),'preempt']).returncode,0)
                self.assertIsNone(unrelated.poll())
                for name in ('', 'x'*64, 'bad/name', 'bad name'):
                    self.assertEqual(subprocess.run([str(exe),'run',name,'true']).returncode,2)
            finally: unrelated.terminate();unrelated.wait()

if __name__=='__main__': unittest.main()
