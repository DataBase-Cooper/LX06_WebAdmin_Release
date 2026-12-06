"""Finished extension actions must not reserve application identities forever."""
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class ExtensionSlotsTest(unittest.TestCase):
    def test_reap_only_inactive_extension_slots_including_high_slots(self):
        source = (ROOT / 'hooks/webd/app-extension-api.h').read_text()
        function = source[source.index('static void ext_reap_idle(void)'):source.index('static int ext_schema_load')]
        with tempfile.TemporaryDirectory() as temp:
            folder = Path(temp)
            (folder / 'slots').write_text(
                'LKS1\n0 real-script.sh +\n'
                '1 ext-aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa +\n'
                '2 ext-invalid +\n31 ext-bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb +\n')
            code = r'''
#define _GNU_SOURCE
#include <stdio.h>
#include <fcntl.h>
#include <assert.h>
#include "keeper_client.h"
static struct lk_reply keeper_cached;
static int status_ok=1,forgotten,invalidated;
static int app_trusted_dir(const char*p,mode_t m,int c){(void)p;(void)m;(void)c;return open(".",O_DIRECTORY);}
static int app_open_file(int d,const char*n,int f){return openat(d,n,f);}
static int keeper_status_read(int force){(void)force;return status_ok;}
static void keeper_invalidate(void){invalidated++;}
static int fake_call(const struct lk_request*q,struct lk_reply*r,int timeout){
    (void)r;(void)timeout;assert(q->action==LK_FORGET);
    assert(!strcmp(q->name,"ext-bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"));forgotten++;return 0;
}
#define lk_call fake_call
''' + function + r'''
int main(void){
    keeper_cached.jobs=1;
    strcpy(keeper_cached.job[0].name,"ext-aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa");
    ext_reap_idle();assert(forgotten==1 && invalidated==1);
    status_ok=0;ext_reap_idle();assert(forgotten==1);
    return 0;
}
'''
            (folder / 'test.c').write_text(code)
            subprocess.run(['gcc', '-Wall', '-Wextra', '-Werror', '-I'+str(ROOT/'hooks/robust'),
                            str(folder/'test.c'), '-o', str(folder/'test')], check=True)
            subprocess.run([str(folder/'test')], cwd=folder, check=True)


if __name__ == '__main__':
    unittest.main()
