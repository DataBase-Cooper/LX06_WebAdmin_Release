"""T02 actual sample store + web88 collection handlers, synthetic private TMP only."""
from pathlib import Path
import hashlib
import io
import json
import os
import shutil
import subprocess
import tarfile
import tempfile
import unittest
import wave
import struct
import sys
from urllib.parse import urlencode
ROOT=Path(__file__).resolve().parents[1]
W=ROOT/'hooks/wakeword';H=ROOT/'hooks/webd'
class Collection(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory(prefix='lane-a-collection-');self.p=Path(self.tmp.name)
        self.wav=self.p/'capture.wav';self.wav.write_bytes(b'synthetic-wav-fixture')
    def tearDown(self):self.tmp.cleanup()
    def store(self,purpose='acceptance',condition='normal',word='测试测试'):
        return subprocess.run(['sh',str(W/'ww-sample-store.sh'),str(self.p/'data'),word,purpose,condition,str(self.wav)],capture_output=True,text=True)
    def test_private_atomic_publication_and_purpose_limit(self):
        for purpose in ('acceptance','calibration','diagnostic'):
            r=self.store(purpose,'far');self.assertEqual(r.returncode,0,r.stderr)
            folder=self.p/'data/samples'/purpose/'测试测试';slot=next(folder.iterdir())
            meta=json.loads((slot/'sample.json').read_text())
            self.assertEqual(meta['purpose'],purpose);self.assertEqual(meta['condition'],'far')
            self.assertEqual(meta['sha256'],hashlib.sha256(self.wav.read_bytes()).hexdigest())
            self.assertTrue((slot/'ready').is_file());self.assertEqual((slot/'audio.wav').stat().st_mode&0o777,0o600)
            self.assertEqual(slot.stat().st_mode&0o777,0o700)
        self.assertFalse((self.p/'data/recs').exists());self.assertFalse((self.p/'data/models').exists())
        self.assertNotEqual(self.store('train').returncode,0)
        self.assertNotEqual(self.store(condition='unknown').returncode,0)
        self.assertNotEqual(self.store(word='../escape').returncode,0)
        folder=self.p/'data/samples/acceptance/测试测试'
        for i in range(99):(folder/f's-{i:06d}').mkdir()
        self.assertNotEqual(self.store().returncode,0)
        self.assertEqual(len(list(folder.iterdir())),100)

    def test_recorder_collection_does_not_train_or_score(self):
        from record_fixture import recorder_fixture,assert_children_gone
        with recorder_fixture() as (root,run):
            shutil.copyfile(W/'ww-sample-store.sh',root/'runtime/ww-sample-store.sh')
            r=subprocess.run(['sh',str(root/'record.sh'),'小智小智','acceptance','soft'],env=dict(os.environ,RECORD_FIXTURE=str(root)),capture_output=True,text=True,timeout=8)
            state=json.loads((root/'record-state').read_text());self.assertEqual(r.returncode,0,(state,r.stderr))
            self.assertEqual(state['status'],'done');self.assertIn('未评分、未训练',state['detail'])
            self.assertEqual(len(list((root/'transient-samples/samples/acceptance/小智小智').glob('s-*/ready'))),1)
            self.assertFalse((root/'data/samples').exists())
            self.assertEqual(list((root/'data/recs/小智小智').glob('*.wav')),[])
            self.assertEqual(list((root/'data/models').iterdir()),[]);assert_children_gone(self,root)

    def test_record_handler_optional_purpose_and_untrained_collection(self):
        web=(H/'webd.c').read_text()
        start=web.index('static int app_json_hex(')
        end=web.index('\n}',web.index('static int app_json_str(const'))+2
        parser=web[start:end]
        handler=web[web.index('static void h_ww_record(int fd'):web.index('/* POST /api/wakeword/service')]
        src=r''' 
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <unistd.h>
#include <fcntl.h>
#include <signal.h>
#include <sys/stat.h>
#include <ctype.h>
#include <errno.h>
#include <assert.h>
#define WW_MAXWORDS 6
#define WW_MAXRECS 10
#define WW_NEW_MAXRECS 5
#define WW_MINRECS 3
#define WW_GATE_CEILING 0.25
#define WW_RECFREE_MIN_KB 1024
#define WWRECS "data/recs"
#define WWHOME "runtime"
#define LX06_STAT stat
#define LX06_STATBUF struct stat
static int status,reserved,recs,model;
static int ww_mutation_fd=-1;
typedef struct {char name[24]; int p05_pending; double th;} ww_word_t;
static void app_http_error(int fd,int code,const char *msg){(void)fd;(void)msg;status=code;}
static void send_json(int fd,const char *msg){(void)fd;(void)msg;status=200;}
static int ww_body_word(const char *b,char *n,size_t c){(void)b;snprintf(n,c,"测试测试");return 0;}
static int ww_read_conf(ww_word_t *w,int n){(void)n;memset(w,0,sizeof(*w));return 1;}
static int ww_word_find(ww_word_t *w,int n,const char *s){(void)w;(void)n;(void)s;return 0;}
static int ww_reccount(const char *n){(void)n;return recs;}
static void ww_feature_id(char *out,size_t n){snprintf(out,n,"valid");}
static int ww_calibration_required(const ww_word_t *w,const char *feature){return !model;}
static int ww_recording_active(void){return reserved;}
static int lx06_session_busy(void){return 0;}
static int data_free_kb(void){return 999999;}
static void ww_state_write(const char *s,const char *n,int test,const char *detail){(void)n;(void)test;(void)detail;reserved=!strcmp(s,"recording");}
static int ww_service_up(void){return 0;}
static pid_t fixture_fork(void){return 123;}
#define fork fixture_fork
'''+parser+handler+r'''
int main(void){
 h_ww_record(1,"{\"name\":\"测试测试\"}");assert(status==200 && reserved);reserved=0;
 h_ww_record(1,"{\"name\":\"测试测试\",\"test\":\"1\"}");assert(status==409 && !reserved);
 h_ww_record(1,"{\"name\":\"测试测试\",\"purpose\":\"acceptance\",\"condition\":\"far\"}");assert(status==200 && reserved);reserved=0;
 h_ww_record(1,"{\"name\":\"测试测试\",\"purpose\":\"\",\"condition\":\"far\"}");assert(status==400 && !reserved);
 h_ww_record(1,"{\"name\":\"测试测试\",\"purpose\":\"acceptance\"}");assert(status==400 && !reserved);
 h_ww_record(1,"{\"name\":\"测试测试\",\"purpose\":\"acceptance-value-too-long\",\"condition\":\"far\"}");assert(status==400 && !reserved);
}
'''
        (self.p/'record.c').write_text(src)
        r=subprocess.run(['gcc','-O2',str(self.p/'record.c'),'-o',str(self.p/'record')],capture_output=True,text=True)
        self.assertEqual(r.returncode,0,r.stderr)
        r=subprocess.run([str(self.p/'record')],cwd=self.p,capture_output=True,text=True)
        self.assertEqual(r.returncode,0,r.stderr)

    def test_actual_web_count_export_percent_encoding_and_rejects(self):
        for index,condition in enumerate(('normal','far','soft')):
            with wave.open(str(self.wav),'wb') as wav:
                wav.setparams((1,2,16000,8000,'NONE','not compressed'))
                wav.writeframes(struct.pack('<h',index+1)*8000)
            self.assertEqual(self.store(condition=condition).returncode,0)
        # A partial capture, a linked slot, and a malformed metadata slot never count.
        folder=self.p/'data/samples/acceptance/测试测试'
        (folder/'s-Part00').mkdir();(folder/'s-Link00').symlink_to(next(p for p in folder.iterdir() if (p/'ready').exists()))
        bad=folder/'s-Bad000';bad.mkdir();(bad/'ready').touch();(bad/'audio.wav').write_bytes(b'fixture');(bad/'sample.json').write_text('{}')
        web=(H/'webd.c').read_text()
        parser=web[web.index('static int app_json_hex('):web.index('static int app_json_str(const')]
        end=web.index('\n}',web.index('static int app_json_str(const'))+2
        parser+=web[web.index('static int app_json_str(const'):end]
        p05=(H/'wake_p05_api.h').read_text()
        tar=p05[p05.index('static void wake_p05_tar_header'):p05.index('static void wake_p05_export')]
        src=r'''
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <unistd.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <dirent.h>
#include <ctype.h>
#include <errno.h>
#define WWBASE "data"
static int ww_name_ok(const char *s){return !strcmp(s,"测试测试");}
static void app_http_error(int fd,int code,const char *msg){(void)fd;(void)msg;printf("error=%d",code);}
static void send_json(int fd,const char *s){(void)fd;puts(s);}
'''+parser+tar+'\n#include "wake_collection_api.h"\nint main(int argc,char **argv){wake_collection_get(1,argv[1],argc>2);}\n'
        (self.p/'web.c').write_text(src)
        r=subprocess.run(['gcc','-O2','-I',str(H),str(self.p/'web.c'),'-o',str(self.p/'web')],capture_output=True,text=True);self.assertEqual(r.returncode,0,r.stderr)
        query=urlencode({'name':'测试测试','purpose':'acceptance'})
        def call(q=query,export=False):
            return subprocess.run([str(self.p/'web'),q]+(['export'] if export else []),cwd=self.p,capture_output=True,timeout=5).stdout
        counts=json.loads(call());self.assertEqual(counts,dict(ok=True,count=3,normal=1,far=1,soft=1,acceptance_passed=False))
        payload=call(export=True).split(b'\r\n\r\n',1)[1]
        with tarfile.open(fileobj=io.BytesIO(payload)) as archive:
            names=archive.getnames();self.assertEqual(len(names),6)
            for member in archive.getmembers():
                self.assertTrue(member.isfile());self.assertTrue(member.name.startswith('测试测试/s-'))
                if member.name.endswith('sample.json'):
                    meta=json.load(archive.extractfile(member));self.assertIn(meta['path'],names)
                    audio=archive.extractfile(meta['path']).read();self.assertEqual(hashlib.sha256(audio).hexdigest(),meta['sha256'])
        # The real C handler's export feeds the import/ledger tool without editing
        # per-sample paths by hand. Three collected clips still cannot pass acceptance.
        sys.path.insert(0,str(W))
        from wake_collection_import import import_collection
        from wake_matrix import load_ledger
        bundle=self.p/'export.tar';bundle.write_bytes(payload)
        model=self.p/'frozen.lwt';model.write_bytes(b'synthetic-model-identity')
        models=self.p/'models.json';models.write_text(json.dumps(dict(version=1,models=[dict(label='测试测试',path=model.name,sha256=hashlib.sha256(model.read_bytes()).hexdigest(),threshold=.2)])))
        ledger=import_collection(models,[bundle],'acceptance',self.p/'imported')
        self.assertEqual(len(json.loads(ledger.read_text())['samples']),3)
        with self.assertRaisesRegex(ValueError,'>=30'):load_ledger(ledger,'acceptance')
        self.assertIn(b'error=400',call(query+'&purpose=diagnostic'))
        for q in ('name=%00&purpose=acceptance','name=%GG&purpose=acceptance',query+'x','name='+('a'*100)+'&purpose=acceptance','badname=测试测试&purpose=acceptance'):
            self.assertIn(b'error=400',call(q))
