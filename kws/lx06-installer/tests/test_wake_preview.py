"""Execute the real Web playback handler with a supervised controllable player."""
import fcntl
import os
from pathlib import Path
import subprocess
import tempfile
import time
import unittest

ROOT=Path(__file__).resolve().parents[1]

class PreviewTest(unittest.TestCase):
    def test_player_result_and_recording_exclusion(self):
        source=(ROOT/'hooks/webd/webd.c').read_text()
        handler=source[source.index('static void h_ww_rec_play('):source.index('/* --- Online upgrade integrity preflight')]
        with tempfile.TemporaryDirectory(dir=os.environ.get('TMPDIR')) as folder:
            base=Path(folder); rec=base/'recs/word'; rec.mkdir(parents=True)
            (rec/'3.wav').write_bytes(b'unchanged-recording')
            helper=base/'session-run'; owner=base/'owner'; player=base/'player'
            subprocess.run(['gcc','-O2','-DLX06_SESSION_FILE="'+str(owner)+'"',
                            str(ROOT/'hooks/xiaoai/session-run.c'),'-o',str(helper)],check=True)
            player.write_text('#!/bin/sh\necho started > "$TEST_ROOT/started"\nsleep .4\ncat "$4" > "$TEST_ROOT/played"\nexit "$PLAYER_RC"\n')
            player.chmod(0o755)
            prefix=r'''
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <fcntl.h>
#include <signal.h>
#include <sys/file.h>
#include <sys/socket.h>
#include <sys/wait.h>
static int ww_mutation_fd=-1;
static int ww_body_word(const char*b,char*n,size_t s){snprintf(n,s,"word");return 0;}
static int app_json_str(const char*b,const char*k,char*n,size_t s){snprintf(n,s,"3");return 0;}
static int lx06_session_busy(void){return getenv("BUSY")!=NULL;}
static void app_http_error(int fd,int status,const char*m){dprintf(fd,"error=%d",status);}
static void send_json(int fd,const char*m){dprintf(fd,"%s",m);}
static void ww_log(const char*f,...){ }
static int webd_log_sink(const char *key){ (void)key; return -1; }
'''
            handler=handler.replace('/usr/lib/lx06/xiaoai/session-run',str(helper)).replace('/usr/bin/aplay',str(player))
            handler=handler.replace('/tmp/lx06-wake.log',str(base/'log')).replace('/tmp/lx06-ww-preview',str(base/'preview'))
            suffix=r'''
int main(void){
  int pair[2];socketpair(AF_UNIX,SOCK_STREAM,0,pair);
  ww_mutation_fd=open(LOCK,O_RDWR|O_CREAT|O_CLOEXEC,0600);
  if(flock(ww_mutation_fd,LOCK_EX|LOCK_NB))return 2;
  h_ww_rec_play(pair[1],"{}");
  close(pair[1]);close(ww_mutation_fd);
  char result[512]={0};ssize_t got=read(pair[0],result,sizeof(result)-1);
  if(got<=0)return 3;
  puts(result);while(wait(NULL)>0){}return 0;
}
'''
            code=prefix+f'\n#define WWRECS "{base}/recs"\n#define LOCK "{base}/mutate"\n'+handler+suffix
            (base/'test.c').write_text(code)
            subprocess.run(['gcc','-O2',str(base/'test.c'),'-o',str(base/'test')],check=True)
            for player_rc in (0,9):
                (base/'started').unlink(missing_ok=True)
                run=subprocess.Popen([str(base/'test')],stdout=subprocess.PIPE,text=True,
                                     env=dict(os.environ,TEST_ROOT=str(base),PLAYER_RC=str(player_rc)))
                deadline=time.monotonic()+3
                while not (base/'started').exists():
                    self.assertLess(time.monotonic(),deadline);time.sleep(.01)
                # The HTTP parent has returned; the worker must still own the
                # same mutation lock, excluding recording/deletion during audio.
                with (base/'mutate').open('r+') as lock:
                    with self.assertRaises(BlockingIOError): fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
                result=run.communicate(timeout=3)[0]
                self.assertEqual(run.returncode,0)
                self.assertIn('"ok":true' if player_rc==0 else 'error=503',result)
                self.assertEqual((base/'played').read_bytes(),(rec/'3.wav').read_bytes())
                self.assertEqual(subprocess.run([str(helper),'busy']).returncode,1)
            result=subprocess.check_output([str(base/'test')],env=dict(os.environ,BUSY='1'),text=True)
            self.assertIn('error=409',result)

if __name__=='__main__': unittest.main()
