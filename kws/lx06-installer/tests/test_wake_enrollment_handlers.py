"""T06/T08 exact production update handler: no implicit force or eager gate save."""
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT=Path(__file__).resolve().parents[1]
H=ROOT/'hooks/webd'

class UpdateHandler(unittest.TestCase):
    def test_pending_conflict_confirmation_and_threshold_order(self):
        web=(H/'webd.c').read_text()
        words=web[web.index('typedef struct {\n  char name[24]'):web.index('static void ww_feature_id')]
        read=web[web.index('static int ww_read_conf('):web.index('static int ww_link_missing(')]
        names=web[web.index('static int ww_cjk3'):web.index('/* A compatible feature')]
        helpers=web[web.index('static int ww_body_word'):web.index('#ifndef RENAME_NOREPLACE')]
        handler=web[web.index('static void h_ww_update(int fd'):web.index('/* POST /api/wakeword/record')]
        harness=r'''
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <math.h>
#include <assert.h>
#include "../wakeword/ww_store.h"
#define WWBASE "data"
#define WW_STORE_PATH(suffix) WWBASE suffix
#define WWCONF "data/wakeword.conf"
#define WW_MAXWORDS 6
#define WW_MINRECS 3
#define WW_GATE_CEILING 0.25
''' + words + r'''
static int status, starts, recorded=3, stale=0;
static int ww_reccount(const char *word){(void)word;return recorded;}
static void ww_feature_id(char *buffer,size_t cap){snprintf(buffer,cap,"valid");}
static int ww_calibration_required(const ww_word_t *w,const char *feature){(void)w;assert(!strcmp(feature,"valid"));return stale;}
static void app_http_error(int fd,int code,const char *msg){(void)fd;(void)msg;status=code;}
static void send_json(int fd,const char *msg){(void)fd;(void)msg;status=200;}
static void send_err(int fd,int code,const char *why,const char *msg){(void)fd;(void)why;(void)msg;status=code;}
static int app_json_str(const char *body,const char *key,char *out,size_t cap){
 char pat[80];snprintf(pat,sizeof(pat),"\"%s\":\"",key);const char *p=strstr(body,pat);out[0]=0;
 if(!p)return -1;p+=strlen(pat);size_t n=strcspn(p,"\"");if(n>=cap)return -1;memcpy(out,p,n);out[n]=0;return 0;
}
static int app_json_strx(const char *b,const char *key,char *out,size_t cap,int *found){*found=app_json_str(b,key,out,cap)==0;return 0;}
static int app_name_safe(const char *s){(void)s;return 1;}
#define APP_LOCAL_WAKEWORD 1
static int app_file_marker_flags(const char *s){(void)s;return 1;}
static void ww_log(const char *s,...){(void)s;}
static void ww_service_restart(void){}
static int ww_joint_start(const char *name,const char *gate){assert(!strcmp(name,"测试测试"));assert(!strcmp(gate,"0.210000"));starts++;return 0;}
''' + names + read + helpers + handler + r'''
static void fixture(int pending,int conflict) {
 FILE *f=fopen(WWCONF,"w");assert(f);
 fprintf(f,"official=untouched\nword=测试测试|threshold=0.2|enabled=0|p05_pending=%d|p05_conflict=%d|feature=mfcc-lifter32:8:duration-bank2-candidate2-norm|model_sha256=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa|" WW_ACCEPTED_GATE_FIELD "0.19\n",pending,conflict);fclose(f);
}
int main(void){
 mkdir("data",0700); ww_word_t word[6];
 fixture(1,1);
 h_ww_update(1,"{\"name\":\"测试测试\",\"enabled\":\"1\",\"force_conflict\":\"1\"}");assert(status==409);ww_read_conf(word,6);assert(!word[0].enabled && word[0].p05_pending);
 fixture(0,1);
 h_ww_update(1,"{\"name\":\"测试测试\",\"enabled\":\"1\"}");assert(status==409);
 h_ww_update(1,"{\"name\":\"测试测试\",\"enabled\":\"1\",\"force_conflict\":\"1\"}");assert(status==200);ww_read_conf(word,6);assert(word[0].enabled && word[0].p05_conflict && word[0].accepted_gate==.19);
 h_ww_update(1,"{\"name\":\"测试测试\",\"th\":\"0.21\"}");assert(status==200 && starts==1);ww_read_conf(word,6);assert(word[0].th==.2);
 h_ww_update(1,"{\"name\":\"测试测试\",\"th\":\"0.21\",\"enabled\":\"1\"}");assert(status==400 && starts==1);
 h_ww_update(1,"{\"name\":\"测试测试\",\"th\":\"nan\"}");assert(status==400 && starts==1);
 fixture(0,0);
 recorded=2;h_ww_update(1,"{\"name\":\"测试测试\",\"enabled\":\"1\"}");assert(status==409);
 recorded=3;stale=1;h_ww_update(1,"{\"name\":\"测试测试\",\"enabled\":\"1\"}");assert(status==409);
 h_ww_update(1,"{\"name\":\"测试测试\",\"th\":\"0.251\"}");assert(status==400 && starts==1);
 stale=0;h_ww_update(1,"{\"name\":\"测试测试\",\"enabled\":\"1\"}");assert(status==200);
}
'''
        with tempfile.TemporaryDirectory(prefix='lane-a-update-') as td:
            p=Path(td);(p/'test.c').write_text(harness)
            r=subprocess.run(['gcc','-O2','-I',str(H),str(p/'test.c'),'-lm','-o',str(p/'test')],capture_output=True,text=True)
            self.assertEqual(r.returncode,0,r.stderr)
            r=subprocess.run([str(p/'test')],cwd=p,capture_output=True,text=True)
            self.assertEqual(r.returncode,0,r.stderr)

class DeleteRecordingHandler(unittest.TestCase):
    def test_delete_exact_legacy_sixth_sample_and_preserve_other_indices(self):
        web = (H / "webd.c").read_text(encoding="utf-8")
        start = web.index("static void h_ww_rec_del(")
        handler = web[start:web.index("/* All recording/model mutations", start)]
        harness = r'''
#define _GNU_SOURCE
#include <assert.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>
#include "ww_store.h"
#define WWBASE "data"
#define WW_STORE_PATH(suffix) WWBASE suffix
#define WWCONF "data/wakeword.conf"
#define WWRECS "data/recs"
#define WW_MINRECS 3
#define WW_MAXRECS 10
#define LX06_STATBUF struct stat
#define LX06_STATAT fstatat
static const char *number;
static int status;
static int ww_body_word(const char *b,char *s,size_t cap){(void)b;snprintf(s,cap,"小智小智");return 0;}
static int app_json_str(const char *b,const char *k,char *s,size_t cap){(void)b;(void)k;snprintf(s,cap,"%s",number);return 0;}
static int ww_retrain_start(int fd,const char *n){(void)fd;(void)n;return -1;}
static void ww_log(const char *s,...){(void)s;}
static void app_http_error(int fd,int code,const char *msg){(void)fd;(void)msg;status=code;}
static void send_json(int fd,const char *msg){(void)fd;assert(strstr(msg,"\"ok\":true"));status=200;}
/* The real delete runs; a rejected fork makes the test independent of the
 * actual training helper and demonstrates that deletion need not be repeated. */
''' + handler + r'''
static void put(const char *path,const char *text){
  FILE *f=fopen(path,"w");assert(f);fputs(text,f);assert(!fclose(f));
}
static void check_config(int deleted){
  char line[512];
  FILE *f=fopen(WWCONF,"r");assert(f);
  assert(fgets(line,sizeof(line),f)&&!strcmp(line,"official=untouched\n"));
  assert(fgets(line,sizeof(line),f));
  assert(strstr(line,"word=小智小智|")&&strstr(line,"link=xz.sh|"));
  if(deleted){
    assert(strstr(line,"|enabled=0|p05_pending=1|p05_requested=1\n"));
    assert(!strstr(line,"model_sha256="));
  }else{
    assert(strstr(line,"|enabled=1\n")&&strstr(line,"model_sha256="));
    assert(!strstr(line,"p05_pending="));
  }
  assert(fgets(line,sizeof(line),f)&&!strcmp(line,"word=豆包豆包|enabled=1|link=doubao.sh\n"));
  assert(!fgets(line,sizeof(line),f));assert(!fclose(f));
}
int main(void) {
  assert(!mkdir("data",0700));assert(!mkdir("data/recs",0700));
  assert(!mkdir("data/recs/小智小智",0700));assert(!mkdir("data/recs/豆包豆包",0700));
  const int indexes[]={1,2,4,5,6,7};
  char p[128], value[8];
  for(size_t i=0;i<sizeof(indexes)/sizeof(indexes[0]);++i){
    snprintf(p,sizeof(p),"data/recs/小智小智/%d.wav",indexes[i]);put(p,"pcm");
    snprintf(p,sizeof(p),"data/recs/小智小智/%d.asr.json",indexes[i]);
    snprintf(value,sizeof(value),"%d",indexes[i]);put(p,value);
  }
  put("data/recs/小智小智/6.asr.json.tmp","partial");
  put("data/recs/豆包豆包/6.wav","other");
  put(WWCONF,"official=untouched\n"
      "word=小智小智|threshold=0.2|link=xz.sh|model_sha256=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa|enabled=1\n"
      "word=豆包豆包|enabled=1|link=doubao.sh\n");
  number="6x";h_ww_rec_del(1,"");assert(status==400);check_config(0);
  assert(!access("data/recs/小智小智/6.wav",F_OK));
  number="6";h_ww_rec_del(1,"");assert(status==200);check_config(1);
  assert(access("data/recs/小智小智/6.wav",F_OK)&&errno==ENOENT);
  assert(access("data/recs/小智小智/6.asr.json",F_OK)&&errno==ENOENT);
  assert(access("data/recs/小智小智/6.asr.json.tmp",F_OK)&&errno==ENOENT);
  assert(!access("data/recs/豆包豆包/6.wav",F_OK));
  for(size_t i=0;i<sizeof(indexes)/sizeof(indexes[0]);++i){
    if(indexes[i]==6)continue;
    snprintf(p,sizeof(p),"data/recs/小智小智/%d.wav",indexes[i]);assert(!access(p,F_OK));
    snprintf(p,sizeof(p),"data/recs/小智小智/%d.asr.json",indexes[i]);
    FILE *f=fopen(p,"r");assert(f);assert(fgets(value,sizeof(value),f));fclose(f);assert(atoi(value)==indexes[i]);
  }
}
'''
        with tempfile.TemporaryDirectory(prefix="lx06-delete-recording-") as directory:
            root = Path(directory)
            source, binary = root / "test.c", root / "test"
            source.write_text(harness, encoding="utf-8")
            store = ROOT / "hooks/wakeword/ww_store.c"
            built = subprocess.run(["gcc", "-O2", "-I", str(store.parent),
                                    str(source), str(store), "-o", str(binary)],
                                   capture_output=True, text=True)
            self.assertEqual(built.returncode, 0, built.stderr)
            result = subprocess.run([str(binary)], cwd=root, capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)


if __name__=='__main__':unittest.main()
