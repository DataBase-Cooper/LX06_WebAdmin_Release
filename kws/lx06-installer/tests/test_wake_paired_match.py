"""Run the actual primary MFCC consumer on tagged stock and witnessed PCM."""
import math
import fcntl
import json
import os
from pathlib import Path
import random
import struct
import subprocess
import socket
import sys
import tempfile
import time
import unittest
import wave

ROOT=Path(__file__).resolve().parents[1]
WORD='小智小智'

def voice(seed):
    rng=random.Random(seed)
    phase=0.0
    samples=[]
    for j in range(16000):
        t=j/16000
        amplitude=math.sin(math.pi*t)**2*(.35+.65*math.sin(4*math.pi*t)**2)
        phase+=2*math.pi*(170+75*math.sin(2*math.pi*t)+13*math.sin(7*math.pi*t))/16000
        samples.append(int(amplitude*(6000*math.sin(phase)+3500*math.sin(3*phase)+rng.randint(-1600,1600))))
    return struct.pack('<16000h',*samples)

class Paired(unittest.TestCase):
    def test_pretrained_reader_recovers_only_short_forward_stock_gaps(self):
        with tempfile.TemporaryDirectory() as td:
            root=Path(td)
            source=root/'stock-gap.c'
            source.write_text(r'''#define LX06_PAIREDCLOCK_OFFLINE 1
#define LX06_OWW_RESYNC_SMALL_GAPS 1
#define LX06_OWW_ROM_ONLY 1
#define main detector_main
#include "openwakeword-detect.c"
#undef main
#include <assert.h>
int main(int argc,char **argv) {
    paired=calloc(1,sizeof(*paired));
    assert(paired);
    int16_t pcm[BLOCK_SAMPLES];
    assert(read_paired_block(pcm)==1 && pcm[0]==100 && pcm[160]==101);
    pending_after=10;
    pair_retry.samples=320;
    cloud_ticket.stamp=10;
    if (argc==2 && strcmp(argv[1],"recover")==0) {
        assert(read_paired_block(pcm)==2 && pcm[0]==106 && pcm[160]==107);
        assert(paired->stock_base==106*160 && paired->stock_floor==paired->stock_base);
        assert(!pending_after && !pair_retry.samples && !cloud_ticket.stamp);
        assert(read_paired_block(pcm)==1 && pcm[0]==108 && pcm[160]==109);
    } else {
        assert(read_paired_block(pcm)==-1);
        assert(paired->stock_base==100*160);
    }
    free(paired);
    return 0;
}
''')
            exe=root/'stock-gap'
            subprocess.run(['gcc','-O2','-ffunction-sections','-fdata-sections',
                '-Wl,--gc-sections','-I',ROOT/'hooks/wakeword',source,'-lm','-o',exe],check=True)
            def frame(seq, identity=b'S'*16, stamp=None):
                return (struct.pack('<4s16sQII',b'KWT1',identity,seq,16000,320)
                        +struct.pack('<160h',*[seq]*160)
                        +struct.pack('<Q',10000+seq*10 if stamp is None else stamp))
            prefix=frame(100)+frame(101)
            suffix=b''.join(frame(seq) for seq in (106,107,108,109))
            for start in (frame(102),frame(105)):
                completed=subprocess.run([exe,'recover'],input=prefix+start+suffix,check=True,capture_output=True)
                self.assertIn(b'stock-resync lost=3',completed.stderr)
            for packet in (frame(103,b'X'*16),frame(107),frame(101),frame(105,stamp=100)):
                completed=subprocess.run([exe],input=prefix+packet,check=True,capture_output=True)
                self.assertIn(b'stock-discontinuity',completed.stderr)

    def test_missing_edge_reports_a_signed_partial_match_without_accepting_it(self):
        with tempfile.TemporaryDirectory() as td:
            root=Path(td)
            source=root/'partial.c'
            source.write_text(r'''#include "wake-pair-match.h"
#include <assert.h>
int main(void) {
    enum { n=16000, p=32000, missing=640 };
    static int16_t clip[n], physical[p];
    uint32_t seed=17413;
    for(int i=0;i<n;i++) {
        seed=1664525*seed+1013904223;
        clip[i]=(int16_t)(seed>>16);
    }
    struct wake_pair_result m;
    memcpy(physical,clip+missing,(n-missing)*sizeof(*clip));
    assert(!wake_pair_match(clip,n,physical,p,&m));
    assert(m.next_offset==-missing && m.next>m.peak);
    memset(physical,0,sizeof(physical));
    memcpy(physical+p-n+missing,clip,(n-missing)*sizeof(*clip));
    assert(!wake_pair_match(clip,n,physical,p,&m));
    assert(m.next_offset==p-n+missing && m.next>m.peak);
    return 0;
}''')
            subprocess.run(['gcc','-O2','-I',ROOT/'hooks/wakeword',source,'-lm','-o',root/'test'],check=True)
            subprocess.run([root/'test'],check=True)

    @classmethod
    def setUpClass(cls):
        td=tempfile.TemporaryDirectory();cls.addClassCleanup(td.cleanup)
        root=Path(td.name)
        host=root/'det'
        (root/'session.epoch').write_bytes(b'I'*16)
        subprocess.run(['gcc','-O3','-ffast-math','-DLX06_PAIREDCLOCK_OFFLINE=1',
                        f'-DLX06_SESSION_FILE="{root}/session"','-DWW_MFCC=3',
                        ROOT/'hooks/wakeword/wakeword_template.c','-lm','-o',host],check=True)
        examples=[]
        for i in range(3):
            path=root/f'{i}.wav'
            with wave.open(str(path),'wb') as w:
                w.setparams((1,2,16000,0,'NONE',''));w.writeframes(voice(i+10))
            examples.append(path)
        model=root/'word.lwt'
        subprocess.run([host,'train',WORD,model,*examples],check=True,capture_output=True)
        cls.model=f'{WORD}={model}:0.22'
        target=os.environ.get('LX06_WAKE_EPOCH_ARM')
        cls.exe=['qemu-arm',target] if target else [str(host)]
        cls.held=voice(99)
        cls.quiet=bytes(64000)
        cls.data=cls.quiet+cls.held+cls.quiet
    def run_route(self,mode):
        stock=self.data*2 if mode=='recover-after-source' else self.data
        if mode.startswith('weak-speech'):
            samples=struct.unpack('<16000h',self.held)
            rms=math.sqrt(sum(x*x for x in samples)/len(samples))
            weak=struct.pack('<16000h',*(round(118*x/rms) for x in samples))
            stock=self.quiet+weak+self.quiet
        if mode=='other':
            witness=self.quiet+voice(100)+self.quiet
        elif mode=='repeat':
            witness=bytes(28000)+self.held+bytes(4000)+self.held+bytes(64000)
        else: witness=stock
        now=time.monotonic_ns()//1_000_000
        proc=subprocess.Popen([*self.exe,'detect-paired',self.model],stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.PIPE,
                              env=dict(os.environ,LX06_WAKE_CLOUD_VERIFY='off',LX06_WAKE_FORENSICS='0'))
        for off in range(0,min(len(stock),len(witness))-639,640):
            idx=off//640
            stock_time=now+idx*20
            completion=stock_time
            if mode.startswith('burst-') and stock_time>=now+2280:
                completion=max(stock_time,now+2280+int(mode.split('-')[1]))
            if mode=='open-burst' and stock_time>=now+2280:
                completion+=160
            if os.environ.get('LX06_WAKE_EPOCH_ARM'):
                time.sleep(max(0,(completion-time.monotonic_ns()//1_000_000)/1000))
            epoch=b'Z'*16 if mode=='changed-epoch' and off>=84000 else b'I'*16
            src=b'Y'*16 if mode in ('changed-source','recover-after-source') and off>=84000 else b'P'*16
            stamp=stock_time-(3100 if mode=='stale' else 180 if mode=='other-time' else 0)
            blocks=[]
            if mode not in ('absent','weak-speech-absent'):
                blocks.append(struct.pack('<4s16s16sQQ',b'KWE2',src,epoch,80000+idx*320,stamp)+witness[off:off+640])
            for half in range(2):
                j=off+half*320
                blocks.append(struct.pack('<4s16sQII',b'KWT1',b'S'*16,200+idx*2+half,16000,320)+stock[j:j+320]+struct.pack('<Q',completion))
            proc.stdin.write(b''.join(blocks));proc.stdin.flush()
        out,err=proc.communicate(timeout=30)
        self.assertEqual(proc.returncode,0,err)
        self.assertIn(b'DETECTED ',err)
        self.assertFalse(any(row.startswith(b'WAKE ') for row in out.splitlines()),out)
        if mode=='other-time': self.assertIn(b'PAIR_REJECT clock-delta',err)
        return [r.split() for r in out.decode().splitlines() if r.startswith('WAKE_PAIRED ')]
    def test_current_unique_voice_exports_exact_coordinates(self):
        receipts=self.run_route('same')
        self.assertEqual(len(receipts),1)
        _,word,_,stock,first,end,physical,idle,pfirst,pend,stamp=receipts[0]
        self.assertEqual((word,stock,physical,idle),(WORD,(b'S'*16).hex(),(b'P'*16).hex(),(b'I'*16).hex()))
        self.assertEqual(int(pfirst)-int(first),80000-200*160)
        self.assertEqual(int(pend)-int(end),80000-200*160)
        self.assertGreaterEqual(int(end)-int(first),9600)
        self.assertGreater(int(stamp),0)
    def test_rejects_ambiguous_other_missing_and_discontinuous_audio(self):
        for mode in ('other','repeat','absent','stale','other-time','changed-epoch','changed-source'):
            with self.subTest(mode=mode): self.assertEqual(self.run_route(mode),[])

    def test_gain_reduced_speech_still_needs_a_complete_pair(self):
        self.assertEqual(len(self.run_route('weak-speech')),1)
        self.assertEqual(self.run_route('weak-speech-absent'),[])

    def test_dnn_callback_batch_requires_bounded_delay_and_recovery(self):
        for delay in (123,294):
            with self.subTest(delay=delay):
                self.assertEqual(len(self.run_route(f'burst-{delay}')),1)
        for mode in ('burst-420','open-burst'):
            with self.subTest(mode=mode):
                self.assertEqual(self.run_route(mode),[])

    def test_new_source_cannot_finish_old_word_but_accepts_a_new_complete_occurrence(self):
        receipts=self.run_route('recover-after-source')
        self.assertEqual(len(receipts),1)
        row=receipts[0]
        self.assertEqual(row[6],(b'Y'*16).hex())
        self.assertGreaterEqual(int(row[8]),80000+len(self.data)//2)

    def test_dual_reader_checks_both_sockets_belong_to_the_same_producer(self):
        with tempfile.TemporaryDirectory() as td:
            path=Path(td); exe=path/'reader'
            subprocess.run(['gcc','-O2',f'-DLX06_PAIRED_MIC_DIR="{td}"',
                            f'-DKWS_PRODUCER_EXE="{os.path.realpath(sys.executable)}"',
                            ROOT/'hooks/xiaoai/processed-mic-read.c','-o',exe],check=True)
            proc=subprocess.Popen([exe,'--name','kws','--kws-paired'],stdout=subprocess.PIPE,stderr=subprocess.PIPE)
            try:
                end=time.monotonic()+3
                while not (path/'kws.ke2').exists() and time.monotonic()<end: time.sleep(.005)
                with socket.socket(socket.AF_UNIX,socket.SOCK_DGRAM) as sender:
                    stock=b'KWT1'+bytes(352)+struct.pack('<Q',time.monotonic_ns()//1000000-92)
                    ke=b'KWE2'+bytes(688)
                    sender.sendto(stock,str(path/'kws.kt1'))
                    self.assertEqual(proc.stdout.read(len(stock)),stock)
                    sender.sendto(ke,str(path/'kws.ke2'))
                    self.assertEqual(proc.stdout.read(len(ke)),ke)
                    # Pause the detector longer than its entire cloud budget
                    # with a 4 KiB pipe. The actual credential-checked reader
                    # must still drain both datagram sockets in real time.
                    fcntl.fcntl(proc.stdout,fcntl.F_SETPIPE_SZ,4096)
                    sender.setblocking(False)
                    start=time.monotonic()
                    expected={b'KWT1':[],b'KWE2':[]}
                    for tick in range(90):
                        time.sleep(max(0,start+.01*tick-time.monotonic()))
                        frame=b'KWT1'+struct.pack('<I',tick)+bytes(348)+struct.pack('<Q',int(start*1000)+10*tick)
                        sender.sendto(frame,str(path/'kws.kt1'))
                        expected[b'KWT1'].append(frame)
                        if not tick%2:
                            frame=b'KWE2'+struct.pack('<I',tick)+bytes(684)
                            sender.sendto(frame,str(path/'kws.ke2'))
                            expected[b'KWE2'].append(frame)
                    actual={b'KWT1':[],b'KWE2':[]}
                    for _ in range(135):
                        kind=proc.stdout.read(4)
                        self.assertIn(kind,actual)
                        actual[kind].append(kind+proc.stdout.read(360 if kind==b'KWT1' else 688))
                    self.assertEqual(actual,expected)
                subprocess.run([sys.executable,'-c',
                                'import socket,sys;socket.socket(socket.AF_UNIX,socket.SOCK_DGRAM).sendto(b"KWE2"+bytes(688),sys.argv[1])',
                                str(path/'kws.ke2')],check=True)
                self.assertEqual(proc.wait(timeout=3),3)
                self.assertEqual(proc.stdout.read(),b'')
            finally:
                if proc.poll() is None: proc.kill()
                proc.communicate(timeout=3)

    def test_cloud_receives_only_current_physical_pcm_then_commits_once(self):
        with tempfile.TemporaryDirectory() as td:
            root=Path(td);exe=root/'cloud'
            subprocess.run(['gcc','-O3','-DWW_MFCC=3',f'-DLX06_SESSION_FILE="{root}/session"',
                            ROOT/'tests/paired-cloud-fixture.c','-lm','-o',exe],check=True)
            helper=root/'helper'; helper.write_text('''#!/usr/bin/env python3
import os,sys
from pathlib import Path
Path("observed.pcm").write_bytes(sys.stdin.buffer.read())
if os.environ['MODE']=='cloud-change':
    Path('session.epoch').write_bytes(b'F'*16)
if os.environ['MODE']=='near-strong-timeout':
    import time
    time.sleep(2)
if os.environ['MODE']=='near-strong-empty':
    sys.exit(0)
if os.environ['MODE']=='near-strong-wrong':
    print('豆包豆包')
    sys.exit(0)
print("小智小智" if os.environ['MODE'].startswith('near-') else "ok")
''');helper.chmod(0o700)
            for mode in ('no-proof','active','normal','capture','post-source','cloud-change'):
                with self.subTest(mode=mode):
                    observed=root/'observed.pcm';observed.unlink(missing_ok=True)
                    run=subprocess.run([exe,mode],cwd=root,env={**os.environ,'MODE':mode,
                                       'LX06_WAKE_CLOUD_HELPER':str(helper),'LX06_WAKE_NATIVE':str(root/'native')},
                                       capture_output=True,timeout=6)
                    self.assertEqual(run.returncode,0,run.stderr)
                    if mode in ('no-proof','active'): self.assertFalse(observed.exists())
                    else: self.assertEqual(observed.read_bytes(),(root/'expected.pcm').read_bytes())
                    self.assertEqual(run.stdout.count(b'WAKE_PAIRED '),int(mode in ('normal','capture')))

            for mode in ('near-match','near-tie','near-other','near-source','near-ceiling','near-band','near-off',
                         'near-off-close','near-off-quiet','near-off-limit','near-off-band','near-off-other','near-off-busy',
                         'near-off-video','near-noise','near-noise-pass','near-off-noise-winner','near-off-distinct',
                         'near-off-rival','near-off-rival-close','near-off-rival-missing','near-off-rival-lowest',
                         'near-off-rival-prior','near-off-rival-same','near-cloud-wide',
                         'near-cloud-close','near-cloud-quiet',
                         'near-off-rival-wide','near-off-rival-wide-limit','near-off-rival-wide-margin'):
                with self.subTest(mode=mode):
                    data=root/mode
                    data.mkdir()
                    refs=('alpha','beta') if mode=='near-tie' else ('beta',) if mode=='near-other' else ('alpha',)
                    for word in refs:
                        rec=data/'recs'/word
                        rec.mkdir(parents=True)
                        (rec/'1.wav').touch()
                        (rec/'1.asr.json').write_text('{"status":"ok","pinyin":"xiao zhi xiao zhi"}')
                    events=data/'events'; events.mkdir()
                    observed.unlink(missing_ok=True)
                    run=subprocess.run([exe,mode],cwd=root,capture_output=True,timeout=6,env=dict(os.environ,
                            MODE=mode,LX06_WAKE_CLOUD_HELPER=str(helper),LX06_WAKE_NATIVE=str(root/'native'),
                            LX06_WAKE_INSTR_LOG=str(root/'instr'),LX06_WAKE_SESSION=str(root/'session'),
                            LX06_WAKE_ROUTER_STATE=str(root/'router'),LX06_WAKE_DATA=str(data),
                            LX06_WAKE_CLOUD_VERIFY='off' if mode.startswith('near-off') else 'on',
                            LX06_WAKE_FORENSICS='1',LX06_WAKE_FORENSICS_DIR=str(events)))
                    self.assertEqual(run.returncode,0,run.stderr)
                    skips_cloud = ('near-ceiling','near-band','near-cloud-wide','near-noise',
                                   'near-noise-pass','near-cloud-close','near-cloud-quiet')
                    self.assertEqual(observed.exists(),mode not in skips_cloud and not mode.startswith('near-off'))
                    self.assertEqual(run.stdout.count(b'WAKE_PAIRED_CLOUD '),int(mode=='near-match'))
                    if mode in ('near-off-noise-winner','near-off-distinct'):
                        self.assertEqual(run.stdout.count(b'WAKE_PAIRED alpha '),1)
                    else:
                        self.assertNotIn(b'WAKE_PAIRED ',run.stdout)
                    self.assertNotIn(b'WAKE_PAIRED_LOCAL_NEAR ',run.stdout)
                    self.assertNotIn(b'WAKE_PAIRED_LOCAL_NEAR_SEPARATED ',run.stdout)
                    rows=[json.loads(f.read_text()) for f in events.glob('*.json')]
                    if mode in ('near-off-rival','near-off-rival-prior'):
                        # A distant rival never rescues an above-gate match.
                        self.assertIn(b'DECISION near_miss -',run.stdout)
                        self.assertEqual([e['result'] for e in rows],['near_miss'])
                    if mode=='near-match':
                        self.assertEqual([(e['result'],e['cloud']['sent'],e['cloud']['verdict']) for e in rows],
                                         [('dispatch',True,'match')])
                    elif mode=='near-source':
                        self.assertEqual([e['result'] for e in rows],['unpaired'])
                        self.assertFalse(rows[0]['audio'])
                        self.assertEqual(list(events.glob('*.wav')),[])
                    elif mode in ('near-cloud-close','near-cloud-quiet'):
                        self.assertEqual(rows,[])
                        self.assertIn(b'CLOUD_SKIP near-ambiguous' if mode.endswith('close') else
                                      b'CLOUD_SKIP near-quiet',run.stderr)
                    elif mode=='near-off-video':
                        self.assertIn(b'DECISION ambiguous -',run.stdout)
                    elif mode in ('near-noise','near-noise-pass'):
                        self.assertIn(b'DECISION non_speech -',run.stdout)

            for case, verdict in (('match','match'), ('empty','unconfirmed'),
                                  ('wrong','discard'), ('timeout','timeout'),
                                  ('unavailable','unavailable'), ('off','off')):
                with self.subTest(cloud_strong=case):
                    mode='near-strong-'+case
                    data=root/mode; rec=data/'recs/alpha'; rec.mkdir(parents=True)
                    (rec/'1.wav').touch()
                    (rec/'1.asr.json').write_text('{"status":"ok","pinyin":"xiao zhi xiao zhi"}')
                    events=data/'events'; events.mkdir()
                    observed.unlink(missing_ok=True)
                    run=subprocess.run([exe,mode],cwd=root,capture_output=True,timeout=6,env=dict(os.environ,
                        MODE=mode,LX06_WAKE_CLOUD_HELPER=str(root/'missing' if case=='unavailable' else helper),
                        LX06_WAKE_NATIVE=str(root/'native'),LX06_WAKE_INSTR_LOG=str(root/'instr'),
                        LX06_WAKE_SESSION=str(root/'session'),LX06_WAKE_ROUTER_STATE=str(root/'router'),
                        LX06_WAKE_DATA=str(data),LX06_WAKE_CLOUD_VERIFY='off' if case=='off' else 'on',
                        LX06_WAKE_FORENSICS='1',LX06_WAKE_FORENSICS_DIR=str(events)))
                    self.assertEqual(run.returncode,0,run.stderr)
                    self.assertEqual(observed.exists(),case not in ('off','unavailable'))
                    self.assertEqual(run.stdout.count(b'WAKE_PAIRED alpha '),int(case in ('match','off')))
                    row,=[json.loads(f.read_text()) for f in events.glob('*.json')]
                    self.assertEqual(row['cloud']['verdict'],verdict)

            for mode in ('tail-match','tail-source','tail-idle','tail-expired','tail-gap'):
                with self.subTest(mode=mode):
                    events=root/mode;events.mkdir()
                    run=subprocess.run([exe,mode],cwd=root,capture_output=True,timeout=6,env=dict(os.environ,
                        LX06_WAKE_CLOUD_VERIFY='off',LX06_WAKE_FORENSICS='1',LX06_WAKE_FORENSICS_DIR=str(events)))
                    self.assertEqual(run.returncode,0,run.stderr)
                    self.assertEqual(run.stdout.count(b'WAKE_PAIRED '),int(mode=='tail-match'))
                    self.assertNotIn(b'WAKE_PAIRED_CLOUD',run.stdout)
                    self.assertEqual([(e['result'],e['dispatched']) for e in
                                      [json.loads(f.read_text()) for f in events.glob('*.json')]],
                                     [('dispatch','alpha') if mode=='tail-match' else ('unpaired','')])

            data=root/'cloud-tail'
            rec=data/'recs/alpha'; rec.mkdir(parents=True)
            (rec/'1.wav').touch()
            (rec/'1.asr.json').write_text('{"status":"ok","pinyin":"xiao zhi xiao zhi"}')
            for variant in ('match','source','idle','expired','gap'):
                with self.subTest(cloud_tail=variant):
                    observed.unlink(missing_ok=True)
                    run=subprocess.run([exe,'cloud-tail-'+variant],cwd=root,capture_output=True,timeout=6,
                        env=dict(os.environ,MODE='near-tail',LX06_WAKE_CLOUD_HELPER=str(helper),
                                 LX06_WAKE_NATIVE=str(root/'native'),LX06_WAKE_INSTR_LOG=str(root/'instr'),
                                 LX06_WAKE_SESSION=str(root/'session'),LX06_WAKE_ROUTER_STATE=str(root/'router'),
                                 LX06_WAKE_DATA=str(data),LX06_WAKE_CLOUD_VERIFY='on'))
                    self.assertEqual(run.returncode,0,run.stderr)
                    self.assertIn(b'PAIR_CLOUD wait-tail',run.stderr)
                    self.assertIn(b'PAIR_CLOUD retry-tail' if variant=='match' else
                                  b'PAIR_CLOUD cancel-tail',run.stderr)
                    self.assertEqual(observed.exists(),variant=='match')
                    self.assertEqual(run.stdout.count(b'WAKE_PAIRED alpha '),int(variant=='match'))

            # Stock AGC can lift the quiet edges above the cloud crop floor.
            # Pair the entire scored window, then crop the actual physical input.
            rng=random.Random(123)
            physical=bytes(22400)+voice(37)+bytes(22400)
            stock=struct.pack(f'<{len(physical)//2}h',
                              *(s+rng.randint(-500,500) for s, in struct.iter_unpack('<h',physical)))
            (root/'stock').write_bytes(stock)
            (root/'physical').write_bytes(physical)
            observed.unlink(missing_ok=True)
            run=subprocess.run([exe,'normal','stock','physical'],cwd=root,capture_output=True,timeout=6,
                               env={**os.environ,'MODE':'normal','LX06_WAKE_CLOUD_HELPER':str(helper),
                                    'LX06_WAKE_NATIVE':str(root/'native')})
            self.assertEqual(run.returncode,0,run.stderr)
            self.assertEqual(run.stdout.count(b'WAKE_PAIRED '),1)
            received=observed.read_bytes()
            self.assertEqual(received,(root/'expected.pcm').read_bytes())
            self.assertIn(received,physical)
            self.assertLessEqual(len(received),1800*32)
