"""T04/T05 rev12 G05: real local writer; synthetic disposable evidence only."""
import ctypes as C
import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

W = Path(__file__).resolve().parents[1] / 'hooks/wakeword'
CAP = 4 * 1024 * 1024

HARNESS = r'''
#define _GNU_SOURCE
#include <stdio.h>
#include <string.h>
#include <errno.h>
static int fault_where, fault_errno;
static FILE *capacity_fopen(const char *path,const char *mode) {
    if (mode[0]=='w' && ((fault_where==1 && strstr(path,".wav.tmp")) ||
                        (fault_where==2 && strstr(path,".json.tmp")))) {
        fault_where=0; errno=fault_errno; return NULL;
    }
    return fopen(path,mode);
}
#define fopen capacity_fopen
#include "wake_forensics.c"
#undef fopen
void capacity_fault(int where,int error) {fault_where=where;fault_errno=error;}
unsigned capacity_drops(const char *dir) { return forensics_dropped(dir); }
#ifdef CAPACITY_RUNNER
#include <assert.h>
#include <dirent.h>
static int fds(void) {
    DIR *d=opendir("/proc/self/fd"); assert(d); int n=0;
    while(readdir(d)) n++;
    assert(!closedir(d)); return n;
}
int main(int argc,char **argv) {
    assert(argc==2); int initial=fds(); int16_t pcm[160]={0};
    for(int loop=0;loop<100;loop++) {
        char name[32]; snprintf(name,sizeof(name),"round%d",loop);
        assert(wake_forensics_commit_pcm(argv[1],name,"{\"pinned\":false}",pcm,160,1,5,4096,10)==0);
        assert(wake_forensics_update_json(argv[1],name,"{\"pinned\":true}",5,4096,10)==0);
        assert(wake_forensics_commit(argv[1],name,"{}",NULL,0,5,4096,10)==2);
        assert(!remove_id(argv[1],name)); assert(fds()==initial);
    }
    assert(forensics_dropped(argv[1])==100);
    puts("100 PCM/update/collision cycles; FD stable"); return 0;
}
#endif
'''


class Capacity(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory(prefix='lane-a-evidence-capacity-')
        cls.work = Path(cls.tmp.name)
        source = cls.work / 'capacity.c'
        source.write_text(HARNESS)
        cls.runners = []
        for name, flags in [('capacity.so', ['-shared', '-fPIC', '-Wl,-z,defs']),
                            ('runner', ['-DCAPACITY_RUNNER']),
                            ('sanitized', ['-DCAPACITY_RUNNER', '-O1', '-g', '-fsanitize=address,undefined',
                                           '-fno-omit-frame-pointer', '-fno-pie', '-no-pie'])]:
            result = subprocess.run(['gcc', '-std=c11', '-O2', '-Wall', '-Wextra', '-Werror', '-Wno-unused-function',
                                     '-I', str(W), str(source), *flags, '-o', str(cls.work/name)], capture_output=True)
            if result.returncode:
                raise AssertionError(result.stderr.decode())
            if name.endswith('.so'):
                cls.lib = C.CDLL(str(cls.work/name))
            else:
                cls.runners.append(cls.work/name)
        cls.lib.wake_forensics_commit.argtypes = [C.c_char_p]*3 + [C.c_void_p, C.c_size_t] + [C.c_int]*3
        cls.lib.wake_forensics_commit_pcm.argtypes = [C.c_char_p]*3 + [C.c_void_p] + [C.c_int]*5
        cls.lib.wake_forensics_update_json.argtypes = [C.c_char_p]*3 + [C.c_int]*3
        cls.lib.capacity_drops.argtypes = [C.c_char_p]
        cls.lib.capacity_drops.restype = C.c_uint
        cls.lib.capacity_fault.argtypes = [C.c_int, C.c_int]

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def setUp(self):
        self.tmpdir = tempfile.TemporaryDirectory(dir=self.work)
        self.addCleanup(self.tmpdir.cleanup)
        self.path = Path(self.tmpdir.name)
        self.rawdir = os.fsencode(self.path)
        self.lib.capacity_fault(0, 0)

    def event(self, name, *, pin=False, audio=4, stamp=1):
        obj = {'id': name, 'label': {'pinned': pin}, 'score': .23}
        path = self.path / (name+'.json')
        path.write_text(json.dumps(obj, separators=(',', ':')))
        os.utime(path, (stamp, stamp))
        if audio:
            (self.path/(name+'.wav')).write_bytes(b'x'*audio)
        return obj

    def snapshots(self):
        return {p.name: hashlib.sha256(p.read_bytes()).hexdigest()
                for p in self.path.iterdir() if p.suffix in ('.json', '.wav') and p.is_file()}

    def commit(self, name='new', *, pin=False, audio=b'RIFF', keep=5, cap=CAP, max_pins=10):
        body = json.dumps({'id': name, 'label': {'pinned': pin}}, separators=(',', ':')).encode()
        return self.lib.wake_forensics_commit(self.rawdir, name.encode(), body, audio,
                                              len(audio or b''), keep, cap, max_pins)

    def update(self, name, obj, *, keep=5, cap=CAP):
        return self.lib.wake_forensics_update_json(self.rawdir, name.encode(),
            json.dumps(obj, separators=(',', ':')).encode(), keep, cap, 10)

    def dropped(self):
        return self.lib.capacity_drops(self.rawdir)

    def test_all_pinned_at_n_drop_new_pair_and_keep_every_original_byte(self):
        for i in range(5): self.event('pin'+str(i), pin=True)
        before = self.snapshots()
        for i in range(7): self.assertEqual(self.commit('new'+str(i)), 2)
        self.assertEqual(self.snapshots(), before)
        self.assertEqual(self.dropped(), 7)
        self.assertEqual((self.path/'.dropped').stat().st_size, 11)

    def test_oldest_unpinned_evicted_even_when_pin_is_older(self):
        self.event('pin', pin=True, stamp=1)
        for i in range(4): self.event('old'+str(i), stamp=2+i)
        pin = (self.path/'pin.json').read_bytes()
        self.assertEqual(self.commit(), 0)
        self.assertFalse((self.path/'old0.json').exists())
        self.assertFalse((self.path/'old0.wav').exists())
        self.assertEqual((self.path/'pin.json').read_bytes(), pin)
        self.assertEqual(len(list(self.path.glob('*.json'))), 5)
        self.assertEqual(self.dropped(), 0)

    def test_byte_budget_counts_pins_before_any_unpinned_eviction(self):
        self.event('pin', pin=True, audio=900)
        self.event('old', audio=20)
        before = self.snapshots()
        # Incoming event cannot fit beside the pin even if old is evicted.
        self.assertEqual(self.commit(audio=b'a'*300, cap=1100), 2)
        self.assertEqual(self.snapshots(), before)
        self.assertEqual(self.dropped(), 1)

    def test_byte_limit_evicts_only_needed_unpinned_pair(self):
        self.event('pin', pin=True, audio=200)
        self.event('old', audio=200)
        self.assertEqual(self.commit(audio=b'a'*100, cap=500), 0)
        self.assertTrue((self.path/'pin.wav').exists())
        self.assertFalse((self.path/'old.wav').exists())
        actual = sum(p.stat().st_size for p in self.path.iterdir() if p.suffix in ('.json', '.wav'))
        self.assertLessEqual(actual+11, 500)

    def test_oversized_single_event_does_not_destroy_any_old_evidence(self):
        self.event('old')
        before = self.snapshots()
        self.assertEqual(self.commit(audio=b'a'*(CAP+1)), 2)
        self.assertEqual(self.snapshots(), before)

    def test_duplicate_detector_id_cannot_overwrite_pinned_or_unpinned_event(self):
        for pin in (False, True):
            self.event('collision', pin=pin)
            before = self.snapshots()
            self.assertEqual(self.commit('collision', pin=not pin, audio=b'changed'), 2)
            self.assertEqual(self.snapshots(), before)
        self.assertEqual(self.dropped(), 2)

    def test_counter_saturates_without_growing(self):
        self.event('collision')
        (self.path/'.dropped').write_text('4294967295\n')
        for _ in range(3): self.assertEqual(self.commit('collision'), 2)
        self.assertEqual(self.dropped(), 4294967295)
        self.assertEqual((self.path/'.dropped').read_bytes(), b'4294967295\n')

    def test_existing_overfull_pin_set_is_preserved_and_rejects_new_event(self):
        for i in range(11): self.event('pin'+str(i), pin=True)
        before = self.snapshots()
        self.assertEqual(self.commit(keep=30), 2)
        self.assertEqual(self.snapshots(), before)

    def test_explicit_annotation_keeps_wav_and_does_not_count_as_drop(self):
        obj = self.event('pin', pin=True)
        wav = self.path/'pin.wav'; identity = wav.stat().st_ino
        obj['label']['should_be'] = 'fixture'
        self.assertEqual(self.update('pin', obj), 0)
        self.assertEqual((wav.stat().st_ino, wav.read_bytes()), (identity, b'xxxx'))
        self.assertEqual(json.loads((self.path/'pin.json').read_bytes()), obj)
        self.assertEqual(self.dropped(), 0)

    def test_failed_annotation_capacity_keeps_original_label_and_audio(self):
        obj = self.event('pin', pin=True, audio=200)
        before = self.snapshots(); obj['label']['should_be'] = 'x'*200
        self.assertEqual(self.update('pin', obj, cap=300), 2)
        self.assertEqual(self.snapshots(), before)
        self.assertEqual(self.dropped(), 0)

    def test_annotation_can_unpin_overfull_pin_set_without_deleting_another_pin(self):
        for i in range(6): self.event('pin'+str(i), pin=True)
        obj = json.loads((self.path/'pin0.json').read_bytes()); obj['label']['pinned'] = False
        before = self.snapshots()
        # N=5 still cannot retain 6 entries while protecting the annotated one.
        self.assertEqual(self.update('pin0', obj, keep=6), 0)
        after = self.snapshots(); self.assertEqual(len(before), len(after))
        for name in before:
            if name != 'pin0.json': self.assertEqual(after[name], before[name])

    def test_orphan_audio_is_budgeted_and_never_silently_overwritten(self):
        (self.path/'orphan.wav').write_bytes(b'x'*900)
        self.assertEqual(self.commit(cap=950), 2)
        self.assertEqual(self.commit('orphan'), 2)
        self.assertEqual((self.path/'orphan.wav').read_bytes(), b'x'*900)

    def test_pcm_header_and_low_memory_json_only_use_actual_byte_budget(self):
        pcm = (C.c_int16*160)()
        self.assertEqual(self.lib.wake_forensics_commit_pcm(self.rawdir, b'pcm', b'{}', pcm, 160, 1, 5, 400, 10), 0)
        self.assertEqual((self.path/'pcm.wav').stat().st_size, 364)
        before = self.snapshots()
        self.assertEqual(self.lib.wake_forensics_commit_pcm(self.rawdir, b'too-big', b'{}', pcm, 160, 1, 5, 300, 10), 2)
        self.assertEqual(self.snapshots(), before)
        self.assertEqual(self.lib.wake_forensics_commit_pcm(self.rawdir, b'low', b'{}', pcm, 160, 0, 5, 400, 10), 1)
        self.assertFalse((self.path/'low.wav').exists())

    def test_unsafe_or_unreadable_inventory_fails_without_deleting(self):
        self.event('safe', pin=True)
        foreign = self.work/'outside-fixture'
        foreign.write_bytes(b'{}')
        (self.path/'unsafe.json').symlink_to(foreign)
        before = self.snapshots()
        self.assertEqual(self.commit(), -1)
        self.assertEqual(self.snapshots(), before)
        self.assertEqual(foreign.read_bytes(), b'{}')

    def test_inventory_bound_refuses_instead_of_ignoring_the_129th_event(self):
        for i in range(129): self.event(str(i), audio=0)
        before = self.snapshots()
        self.assertEqual(self.commit(), -1)
        self.assertEqual(self.snapshots(), before)

    def test_missing_annotation_target_and_huge_json_are_not_new_events(self):
        self.assertEqual(self.update('missing', {}), -1)
        self.assertEqual(self.lib.wake_forensics_commit(self.rawdir, b'large', b'x'*8192, None, 0, 5, CAP, 10), -1)
        self.assertEqual(self.snapshots(), {})

    def test_spacing_in_pin_metadata_is_still_protected(self):
        for i in range(5):
            (self.path/(str(i)+'.json')).write_bytes(b'{"label":{"pinned" \t:\n true }}')
        before = self.snapshots()
        self.assertEqual(self.commit(), 2)
        self.assertEqual(self.snapshots(), before)

    def test_exact_byte_boundary_includes_counter_reservation(self):
        body=b'{"id":"new","label":{"pinned":false}}'
        budget=len(body)+4+11
        self.assertEqual(self.commit(cap=budget-1),2)
        self.assertEqual(self.snapshots(),{})
        self.assertEqual(self.commit(cap=budget),0)
        self.assertEqual(sum(p.stat().st_size for p in self.path.iterdir()),budget)

    def test_storage_full_never_publishes_a_partial_new_event(self):
        import errno
        self.event('pin',pin=True);before=self.snapshots()
        for stage in (1,2):
            self.lib.capacity_fault(stage,errno.ENOSPC)
            self.assertEqual(self.commit('failed'+str(stage)),2)
            self.assertEqual(self.snapshots(),before)
            self.assertFalse(list(self.path.glob('*.tmp')))
        self.assertEqual(self.dropped(),2)

    def test_pcm_and_plain_io_errors_clean_new_audio_without_reporting_json_only(self):
        import errno
        self.event('pin',pin=True);before=self.snapshots()
        self.lib.capacity_fault(2,errno.EIO)
        self.assertEqual(self.commit(),-1)
        self.assertEqual(self.snapshots(),before)
        pcm=(C.c_int16*160)()
        for stage in (1,2):
            self.lib.capacity_fault(stage,errno.ENOSPC)
            self.assertEqual(self.lib.wake_forensics_commit_pcm(self.rawdir,b'pcm',b'{}',pcm,160,1,5,CAP,10),2)
            self.assertEqual(self.snapshots(),before)
        self.assertEqual(self.dropped(),2)

    def test_annotation_write_failure_preserves_original_without_drop_increment(self):
        import errno
        obj=self.event('pin',pin=True);before=self.snapshots()
        obj['label']['should_be']='fixture'
        self.lib.capacity_fault(2,errno.ENOSPC)
        self.assertEqual(self.update('pin',obj),-1)
        self.assertEqual(self.snapshots(),before)
        self.assertEqual(self.dropped(),0)

    def test_separate_writers_serialize_counter_and_preserve_pins(self):
        for i in range(5): self.event(str(i), pin=True)
        before = self.snapshots(); children = []
        for child in range(4):
            pid = os.fork()
            if not pid:
                good = all(self.commit(f'child{child}-{i}') == 2 for i in range(10))
                os._exit(0 if good else 1)
            children.append(pid)
        for pid in children: self.assertEqual(os.waitpid(pid, 0)[1], 0)
        self.assertEqual(self.dropped(), 40)
        self.assertEqual(self.snapshots(), before)

    def test_native_and_sanitizer_lifecycle_runners(self):
        for runner in self.runners:
            path = self.path/runner.name; path.mkdir()
            result = subprocess.run([str(runner), str(path)], capture_output=True, timeout=20,
                env={**os.environ, 'ASAN_OPTIONS': 'detect_leaks=1:halt_on_error=1', 'UBSAN_OPTIONS': 'halt_on_error=1'})
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(result.stderr, b'')
            self.assertIn(b'100 PCM/update/collision cycles; FD stable', result.stdout)


if __name__ == '__main__':
    unittest.main()
