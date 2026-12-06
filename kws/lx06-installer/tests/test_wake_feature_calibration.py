"""Mode migration must not reuse an earlier feature's numeric threshold."""
import os
import hashlib
from pathlib import Path
import signal
import subprocess
import tempfile
import time
import unittest

ROOT=Path(__file__).resolve().parents[1]

class CalibrationTest(unittest.TestCase):
    def test_watch_requires_matching_feature_and_model(self):
        original=(ROOT/'hooks/wakeword/watch-ww.sh').read_text()
        digest=hashlib.sha256(b'keep-original').hexdigest()
        cases=[('embedding-fp32:6',True,digest,False),('embedding-int8:7',True,digest,True),
               ('embedding-int8:7',False,digest,False),('',True,digest,False),
               ('embedding-int8:7',True,'',False),('embedding-int8:7',True,'0'*64,False)]
        for mode,compatible,model_hash,expected,race in [(*case,False) for case in cases]+[('embedding-int8:7',True,digest,True,True)]:
            with self.subTest(mode=mode,model=compatible),tempfile.TemporaryDirectory() as td:
                root=Path(td); data=root/'data'; (data/'models').mkdir(parents=True)
                model=data/'models/测试词.lwt'; model.write_text('keep-original')
                (data/'wakeword.conf').write_text(f'word=测试词|threshold=0.016300|enabled=1|feature={mode}|model_sha256={model_hash}\n')
                binary=root/'binary'; reader=root/'reader'; watch=root/'watch'
                info='FEATURE embedding-int8 model_version=7 dimension=96' if mode else ''
                binary.write_text('#!/bin/sh\ncase "$1" in\ninfo) echo "'+info+'";;\ncheck) if [ "$MUTATE" = 1 ] && [ "$2" != "$SOURCE_MODEL" ]; then printf changed > "$SOURCE_MODEL"; fi; exit '+('0' if compatible else '1')+';;\ntrain) echo train >> "$TRACE";;\ndetect) echo detect >> "$TRACE"; model=${2#*=}; model=${model%:*}; cat "$model" >> "$LOADED"; cat >/dev/null;;\nesac\n')
                reader.write_text('#!/bin/sh\nprintf pcm\nexec sleep 30\n')
                binary.chmod(0o755);reader.chmod(0o755)
                supervisor=root/'supervisor'
                subprocess.run(['gcc','-O2',str(ROOT/'hooks/wakeword/kws-supervisor.c'),'-o',str(supervisor)],check=True)
                text=original.replace('tpl=/usr/lib/lx06/wakeword/wakeword_template','tpl='+str(binary)).replace('reader=/usr/lib/lx06/xiaoai/processed-mic-read','reader='+str(reader)).replace('data=/data/wakeword','data='+str(data)).replace('work=/tmp/ww-watch-$$','work='+str(root)+'/work-$$').replace('/tmp/lx06-ww-mutate.lock',str(root/'mutate.lock'))
                text=text.replace('supervisor=/usr/lib/lx06/wakeword/kws-supervisor','supervisor='+str(supervisor)).replace('/tmp/',str(root)+'/')
                watch.write_text(text)
                run=subprocess.Popen(['sh',str(watch)],env=dict(os.environ,TRACE=str(root/'trace'),LOADED=str(root/'loaded'),SOURCE_MODEL=str(model),MUTATE=str(int(race))),start_new_session=True,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
                try:
                    time.sleep(.6)
                finally:
                    if run.poll() is None: os.killpg(run.pid,signal.SIGTERM)
                    run.communicate(timeout=3)
                calls=(root/'trace').read_text().splitlines() if (root/'trace').exists() else []
                self.assertEqual('detect' in calls,expected)
                self.assertNotIn('train',calls)
                self.assertEqual(model.read_text(),'changed' if race else 'keep-original')
                if expected:self.assertEqual((root/'loaded').read_text(),'keep-original')

    def test_web_edit_precision_and_partial_updates(self):
        src=(ROOT/'hooks/webd/webd.c').read_text()
        structure=src[src.index('typedef struct {\n  char name[24]'):src.index('static void ww_feature_id')]
        conf=src[src.index('static int ww_read_conf('):src.index('static int ww_model_exists(')]
        update=src[src.index('static void h_ww_update('):src.index('/* POST /api/wakeword/record')]
        identity=src[src.index('static int ww_model_identity('):src.index('/* conf 解析：')]
        with tempfile.TemporaryDirectory() as td:
            p=Path(td)
            prefix=r'''
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <unistd.h>
#include <errno.h>
#include <signal.h>
#include <fcntl.h>
#include <sys/file.h>
#define APPPERSIST "/nonexistent-lx06-test-apps"
#define WW_MAXWORDS 6
#define APP_LOCAL_WAKEWORD 1
static int error, saves, restarts;
static int ww_name_ok(const char *n){return *n!=0;}
static int ww_body_word(const char *b,char *n,size_t s){snprintf(n,s,"word");return 0;}
static int app_json_strx(const char *b,const char *k,char *v,size_t s,int *f){
  *f=!strncmp(b,k,strlen(k)) && b[strlen(k)]=='=';
  if(*f) snprintf(v,s,"%s",b+strlen(k)+1);return 0;
}
static int app_name_safe(const char *n){return 1;}
static int app_file_marker_flags(const char *n){return 1;}
static void app_http_error(int f,int status,const char *m){error=status;}
static void send_json(int f,const char *m){saves++;}
static void ww_log(const char *f,...){ }
static void ww_service_restart(void){ restarts++; }
static void ww_feature_id(char *out,size_t n){snprintf(out,n,"embedding-int8:7");}
'''
            suffix=r'''
int main(void){
  ww_word_t w[6]; int n=ww_read_conf(w,6);
  if(n!=1 || strcmp(w[0].feature,"embedding-fp32:6")) return 1;
  h_ww_update(0,"link=script.sh");
  n=ww_read_conf(w,6);
  if(n!=1 || w[0].th!=0.016300 || strcmp(w[0].feature,"embedding-fp32:6")) return 2;
  h_ww_update(0,"enabled=0");
  n=ww_read_conf(w,6);
  if(w[0].enabled || strcmp(w[0].feature,"embedding-fp32:6")) return 3;
  h_ww_update(0,"th=0.015721");
  n=ww_read_conf(w,6);
  if(w[0].th!=0.015721 || strcmp(w[0].feature,"embedding-int8:7") || error) return 4;
  if(ww_calibration_required(&w[0],"embedding-int8:7")) return 6;
  if(!ww_calibration_required(&w[0],"embedding-fp32:6")) return 7;
  int before=restarts;
  h_ww_update(0,"th=0.015721");
  if(restarts!=before)return 8;
  /* Same feature, new templates: the previous threshold must be suspended. */
  FILE *m=fopen(WWMODEL "/word.lwt","w");fputs("retrained",m);fclose(m);
  if(!ww_calibration_required(&w[0],"embedding-int8:7"))return 9;
  h_ww_update(0,"link=script.sh");n=ww_read_conf(w,6);
  if(!ww_calibration_required(&w[0],"embedding-int8:7"))return 10;
  h_ww_update(0,"th=0.015721");n=ww_read_conf(w,6);
  if(restarts!=before+1 || ww_calibration_required(&w[0],"embedding-int8:7"))return 11;
  unlink(WWMODEL "/word.lwt");error=0;h_ww_update(0,"th=0.015721");
  if(error!=409 || !ww_calibration_required(&w[0],"embedding-int8:7"))return 12;
  const char *bad[]={"th=nan","th=0.1junk","th=0","th=0.36","th="};
  for(int i=0;i<5;i++){ error=0;h_ww_update(0,bad[i]);if(error!=400)return 5; }
  return 0;
}
'''
            finder='static int ww_word_find(ww_word_t *w,int n,const char *s){for(int i=0;i<n;i++)if(!strcmp(w[i].name,s))return i;return -1;}\n'
            (p/'conf').write_text('word=word|threshold=0.016300|link=|enabled=1|feature=embedding-fp32:6\n')
            (p/'word.lwt').write_text('original')
            fake=p/'wakeword_template'
            fake.write_text('#!/bin/sh\n[ "$1" = check ] && [ -s "$2" ]\n');fake.chmod(0o755)
            defines='\n#define WWCONF "'+str(p/'conf')+'"\n#define WWMODEL "'+str(p)+'"\n#define WWHOME "'+str(p)+'"\n'
            code=prefix+defines+structure+identity+finder+conf+update+suffix
            (p/'test.c').write_text(code)
            build=subprocess.run(['gcc','-O2',str(p/'test.c'),'-o',str(p/'test')],capture_output=True,text=True)
            self.assertEqual(build.returncode,0,build.stderr)
            self.assertEqual(subprocess.run([str(p/'test')]).returncode,0)

if __name__=='__main__': unittest.main()
