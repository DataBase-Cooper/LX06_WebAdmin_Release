"""Run real subprocesses to verify cleanup and keeper-safe action failures."""
import json,os,signal,subprocess,tempfile,time,unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]

class RunnerTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp=tempfile.TemporaryDirectory()
        cls.path=Path(cls.tmp.name);(cls.path/'apps').mkdir()
        code='''#define _GNU_SOURCE
#include <sys/stat.h>
#include <sys/wait.h>
#include <signal.h>
#include <fcntl.h>
#include "keeper_client.h"
#include "app-extension.h"
#define LX06_STATBUF struct stat
#define LX06_FSTAT fstat
#define EXT_TIMEOUT_MS 350
#define APPPERSIST "%s/apps"
static int write_all(int fd,const char*s,size_t n) { while(n) {ssize_t w=write(fd,s,n);if(w<=0)return -1;s+=w;n-=w;}return 0; }
#include "app-extension-runner.h"
int main(int argc,char**argv){return webd_extension_main(argc,argv);}
'''%cls.path
        (cls.path/'runner.c').write_text(code)
        subprocess.run(['gcc','-O2','-I'+str(ROOT/'hooks/webd'),'-I'+str(ROOT/'hooks/robust'),str(cls.path/'runner.c'),'-o',str(cls.path/'runner')],check=True)
        Path('/tmp/lx06-extensions').mkdir(exist_ok=True)

    @classmethod
    def tearDownClass(cls):cls.tmp.cleanup()

    def execute(self,code,stop=False):
        script=self.path/'apps/test.sh';script.write_text('#!/bin/sh\n'+code)
        with tempfile.TemporaryDirectory(prefix='ext-',dir='/tmp/lx06-extensions') as temp:
            p=Path(temp);(p/'input.json').write_text('{"values":{"secret":"private"}}');os.chmod(p/'input.json',0o600)
            proc=subprocess.Popen([str(self.path/'runner'),'--extension-run',temp,str(script),'test'],stdout=subprocess.PIPE,stderr=subprocess.PIPE)
            if stop:
                time.sleep(.12);proc.send_signal(signal.SIGTERM)
            stdout,stderr=proc.communicate(timeout=4)
            self.assertEqual(proc.returncode,0,'business errors must not quarantine keeper')
            self.assertEqual(stdout,b'');self.assertEqual(stderr,b'')
            self.assertFalse((p/'input.json').exists())
            state=json.loads((p/'state.json').read_text())
            self.assertFalse(state['running']);return state

    def test_success_and_nonzero_business_result(self):
        state=self.execute('cat >/dev/null\nprintf \'%s\\n\' \'{"message":"done"}\'\n')
        self.assertEqual(state['exit'],0);self.assertEqual(state['event']['message'],'done')
        self.assertEqual(self.execute('exit 7\n')['exit'],7)

    def test_invalid_output_never_leaks_or_quarantines(self):
        for text in ['{"access_token":"private"}','not json','{"message":"no newline"}']:
            newline='' if text.endswith('newline"}') else '\\n'
            state=self.execute("printf '%s"+newline+"' '"+text+"'\n")
            self.assertEqual(state['exit'],65)
            self.assertNotIn('private',json.dumps(state))

    def test_timeout_and_term_are_ui_results(self):
        state=self.execute('sleep 20\n');self.assertEqual(state['exit'],124)
        state=self.execute('sleep 20\n',stop=True);self.assertEqual(state['exit'],130)

    def test_bounded_output(self):
        state=self.execute("head -c 5000 /dev/zero | tr '\\0' x\n")
        self.assertEqual(state['exit'],65)

if __name__=='__main__':unittest.main()
