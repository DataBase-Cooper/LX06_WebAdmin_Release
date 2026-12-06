"""T05 production web header against synthetic, disposable local evidence."""
import io
import json
import os
from pathlib import Path
import subprocess
import tarfile
import tempfile
import unittest

ROOT=Path(__file__).resolve().parents[1]
H=ROOT/'hooks/webd'

HARNESS=r'''
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#include <unistd.h>
#include <fcntl.h>
#include <signal.h>
#include <sys/stat.h>
#define WW_MAXWORDS 6
#define WWHOME "/not-a-device"
#define WWMODEL "/not-a-device/models"
#define WWRECS "/not-a-device/recs"
typedef struct {char name[24];double th;} ww_word_t;
static int ww_read_conf(ww_word_t *w,int n){(void)n;strcpy(w[0].name,"测试测试");w[0].th=.2;return 1;}
static int ww_name_ok(const char *n){return !strcmp(n,"测试测试");}
static void send_json(int fd,const char *body){dprintf(fd,"HTTP/1.1 200 OK\r\n\r\n%s",body);}
static void app_http_error(int fd,int code,const char *text){dprintf(fd,"HTTP/1.1 %d Error\r\n\r\n%s",code,text);}
static void send_err(int fd,int code,const char *why,const char *body){(void)why;app_http_error(fd,code,body);}
static int app_json_str(const char *body,const char *key,char *out,size_t cap){
 char needle[80];snprintf(needle,sizeof(needle),"\"%s\":\"",key);const char *p=strstr(body,needle);out[0]=0;
 if(!p)return -1;p+=strlen(needle);size_t n=strcspn(p,"\"");if(n>=cap)return -1;memcpy(out,p,n);out[n]=0;return 0;
}
static int ww_joint_start(const char *name,const char *gate){(void)name;(void)gate;return -1;}
static void ww_modify(void (*fn)(int,const char *),int fd,const char *body){fn(fd,body);}
static int ww_clear_recent_diagnostics(void){return 0;}
#include "wake_p05_api.h"
int main(int argc,char **argv){if(argc!=5)return 2;return !wake_p05_try(argv[1],argv[2],1,argv[3],argv[4]);}
'''

class ForensicsAPI(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp=tempfile.TemporaryDirectory(prefix='lane-a-forensics-');cls.root=Path(cls.tmp.name)
        src=cls.root/'api.c';src.write_text(HARNESS);cls.exe=cls.root/'api'
        subprocess.run(['gcc','-O2','-I',str(H),str(src),'-lm','-o',str(cls.exe)],check=True,capture_output=True)

    @classmethod
    def tearDownClass(cls):cls.tmp.cleanup()

    def setUp(self):
        self.t=tempfile.TemporaryDirectory(dir=self.root);self.addCleanup(self.t.cleanup)
        self.p=Path(self.t.name);self.events=self.p/'events';self.events.mkdir()
        self.env={**os.environ,'LX06_WAKE_DATA':str(self.p/'data'),'LX06_WAKE_FORENSICS_DIR':str(self.events)}

    def call(self,method,path,q='',body=None):
        r=subprocess.run([str(self.exe),method,'/api/wakeword/'+path,q,json.dumps(body or {},ensure_ascii=False,separators=(',',':'))],capture_output=True,env=self.env,timeout=5)
        self.assertEqual(r.returncode,0,r.stderr);return r.stdout.split(b'\r\n\r\n',1)

    def event(self,id='event',audio=True,pin=False):
        obj={'id':id,'wall':1,'result':'near','words':[{'label':'测试测试','score':.22,'gate':.2,'ratio':1.1,'trail':[None,.23,.22]}],'audio':audio,'label':{'should_be':'','pinned':pin}}
        (self.events/f'{id}.json').write_text(json.dumps(obj,ensure_ascii=False,separators=(',',':')))
        if audio:(self.events/f'{id}.wav').write_bytes(b'synthetic-wav')

    def test_single_and_all_tar_exact_files_and_symlink_excluded(self):
        self.event();self.event('other');(self.events/'unrelated').write_text('keep')
        (self.events/'x.wav').symlink_to(self.p/'outside');(self.p/'outside').write_text('outside-private')
        (self.events/('x'*100+'.wav')).write_text('long-name')
        for q,names in [('id=event',{'event.json','event.wav'}),('',{'event.json','event.wav','other.json','other.wav'})]:
            hdr,raw=self.call('GET','forensics/export',q)
            self.assertIn(b'200',hdr)
            with tarfile.open(fileobj=io.BytesIO(raw)) as tar:
                self.assertEqual(set(tar.getnames()),names)
                self.assertEqual(tar.extractfile('event.wav').read(),b'synthetic-wav')
                self.assertEqual(json.load(tar.extractfile('event.json'))['id'],'event')

    def test_opt_in_label_preserves_scores_audio_and_pin_limit(self):
        self.event();before=json.loads((self.events/'event.json').read_text())
        hdr,raw=self.call('POST','forensics/label',body={'id':'event','should_be':'测试测试','pin':'1','cross_sample':'1'})
        self.assertIn(b'200',hdr);self.assertTrue(json.loads(raw)['ok'])
        after=json.loads((self.events/'event.json').read_text());self.assertEqual(after['words'],before['words'])
        self.assertEqual(after['label'],{'should_be':'测试测试','pinned':True,'cross_sample':True,'purpose':'diagnostic'})
        self.assertEqual((self.events/'event.wav').read_bytes(),b'synthetic-wav')
        for n in range(9):self.event('pin'+str(n),pin=True)
        self.event('extra');hdr,_=self.call('POST','forensics/label',body={'id':'extra','should_be':'不是唤醒词','pin':'1'})
        self.assertIn(b'409',hdr);self.assertTrue((self.events/'event.wav').exists())
        # User can remove opt-in/pin; no copy remains elsewhere.
        hdr,_=self.call('POST','forensics/label',body={'id':'event','should_be':'测试测试','pin':'0','cross_sample':'0'})
        self.assertIn(b'200',hdr);self.assertFalse(json.loads((self.events/'event.json').read_text())['label']['cross_sample'])

    def test_json_only_cannot_be_cross_sample_and_clear_keeps_unknown(self):
        self.event(audio=False)
        hdr,_=self.call('POST','forensics/label',body={'id':'event','should_be':'测试测试','cross_sample':'1'})
        self.assertIn(b'409',hdr)
        (self.events/('z'*100+'.json')).write_text('foreign')
        self.call('POST','forensics/clear');self.assertFalse((self.events/'event.json').exists())
        self.assertTrue((self.events/('z'*100+'.json')).exists())

    def test_configuration_and_full_list(self):
        self.event();hdr,raw=self.call('GET','forensics');obj=json.loads(raw)
        self.assertTrue(obj['enabled']);self.assertEqual(obj['events'][0]['words'][0]['trail'],[None,.23,.22])
        self.call('POST','forensics/config',body={'enabled':'0','keep':'30'})
        _,raw=self.call('GET','forensics');obj=json.loads(raw);self.assertFalse(obj['enabled']);self.assertEqual(obj['keep'],30)
        hdr,_=self.call('POST','forensics/config',body={'keep':'31'});self.assertIn(b'400',hdr)

    def test_keep_below_pins_rejects_before_changing_enabled_or_evidence(self):
        self.call('POST','forensics/config',body={'enabled':'1','keep':'20'})
        for i in range(7): self.event('pin'+str(i),pin=True)
        before={p.name:p.read_bytes() for p in self.events.glob('*.*') if p.suffix in ('.json','.wav')}
        hdr,body=self.call('POST','forensics/config',body={'enabled':'0','keep':'5'})
        self.assertIn(b'409',hdr);self.assertIn('解除钉住'.encode(),body)
        _,raw=self.call('GET','forensics');state=json.loads(raw)
        self.assertEqual((state['enabled'],state['keep'],state['count'],state['pinned']),(1,20,7,7))
        self.assertEqual({p.name:p.read_bytes() for p in self.events.glob('*.*') if p.suffix in ('.json','.wav')},before)

    def test_invalid_keep_does_not_save_enabled_first(self):
        for keep in ('31','5garbage','0'):
            hdr,_=self.call('POST','forensics/config',body={'enabled':'0','keep':keep})
            self.assertIn(b'400',hdr)
            _,raw=self.call('GET','forensics');self.assertEqual(json.loads(raw)['enabled'],1)

    def test_shrink_removes_oldest_unpinned_pairs_and_preserves_pins(self):
        for i in range(8):
            self.event(str(i),pin=i<2);os.utime(self.events/(str(i)+'.json'),(i+1,i+1))
        pins={p.name:p.read_bytes() for p in self.events.glob('[01].*')}
        hdr,_=self.call('POST','forensics/config',body={'keep':'5'});self.assertIn(b'200',hdr)
        self.assertEqual({p.stem for p in self.events.glob('*.json')},{'0','1','5','6','7'})
        self.assertEqual({p.stem for p in self.events.glob('*.wav')},{'0','1','5','6','7'})
        self.assertEqual({name:(self.events/name).read_bytes() for name in pins},pins)

    def test_pins_are_limited_by_n_as_well_as_ten(self):
        self.call('POST','forensics/config',body={'keep':'5'})
        for i in range(5):self.event('pin'+str(i),pin=True)
        self.event('extra') # Simulate a prior overfull inventory.
        before=(self.events/'extra.json').read_bytes()
        hdr,_=self.call('POST','forensics/label',body={'id':'extra','should_be':'不是唤醒词','pin':'1'})
        self.assertIn(b'409',hdr);self.assertEqual((self.events/'extra.json').read_bytes(),before)
        self.assertFalse((self.events/'.dropped').exists())

    def test_list_reports_bounded_drops_and_capacity_and_clear_resets_counter(self):
        self.event(pin=True)
        (self.events/'.dropped').write_text('0000000042\n')
        _,raw=self.call('GET','forensics');state=json.loads(raw)
        actual=sum(p.stat().st_size for p in self.events.glob('*.*') if p.suffix in ('.json','.wav'))
        self.assertEqual((state['count'],state['pinned'],state['dropped']),(1,1,42))
        self.assertEqual((state['bytes'],state['max_bytes']),(actual+11,4*1024*1024))
        hdr,raw=self.call('GET','forensics/export')
        with tarfile.open(fileobj=io.BytesIO(raw)) as tar:
            self.assertEqual(set(tar.getnames()),{'event.json','event.wav'})
        self.call('POST','forensics/clear')
        _,raw=self.call('GET','forensics');state=json.loads(raw)
        self.assertEqual((state['count'],state['pinned'],state['dropped']),(0,0,0))

    def test_annotation_at_byte_capacity_cannot_erase_pinned_evidence(self):
        self.event(pin=True)
        event=self.events/'event.json';before=event.read_bytes()
        # Leave just one byte beyond the existing record + reserved counter.
        wav=self.events/'event.wav'
        with wav.open('wb') as out:out.truncate(4*1024*1024-len(before)-12)
        inode=wav.stat().st_ino
        hdr,_=self.call('POST','forensics/label',body={'id':'event','should_be':'测试测试','pin':'1'})
        self.assertIn(b'409',hdr)
        self.assertEqual((event.read_bytes(),wav.stat().st_ino),(before,inode))
        self.assertFalse((self.events/'.dropped').exists())

if __name__=='__main__':unittest.main()
