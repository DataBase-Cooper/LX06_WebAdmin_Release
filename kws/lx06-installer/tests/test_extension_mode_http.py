"""Offline production HTTP-action handler with synthetic schema and keeper boundary."""
import json
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class ExtensionModeHttpTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        p = Path(cls.tmp.name)
        source = (ROOT / 'hooks/webd/app-extension-api.h').read_text()
        handler = source[source.index('static void h_extension_action('):source.index('/* Uninstall stops')]
        code = r'''
#define _GNU_SOURCE
#include <sys/stat.h>
#include <fcntl.h>
#include "app-extension.h"
#include "keeper_client.h"
#define APPPERSIST "/synthetic"
#define APP_RUN_ROOT 1
static struct lk_reply keeper_cached;
static int response, reached;
static char schema_json[EXT_CAP+1];
static int lx06_scripts_allowed(void){return 1;}
static void app_http_error(int fd,int code,const char *msg){(void)fd;(void)msg;response=code;}
static int ext_same_origin(const char*h){(void)h;return 1;}
static int app_name_safe(const char*n){return !strcmp(n,"synthetic.sh");}
static int deploy_lock_active(char*h,size_t n){(void)h;(void)n;return 0;}
static int ext_running(const char*n){(void)n;return 0;}
static int ext_schema_load(const char*n,struct ext_schema*s){(void)n;snprintf(s->json,sizeof(s->json),"%s",schema_json);return ext_parse(s);}
static int ext_dir_open(const char*n,int c,char*p,size_t z){(void)n;(void)c;(void)p;(void)z;return -1;}
static int ext_cache_load(struct ext_schema*s,int d){(void)s;(void)d;return 0;}
static void ext_reap_idle(void){reached++;}
static void ext_job(const char*n,char*j){(void)n;strcpy(j,"fixture");}
static int app_atomic(int d,const char*n,const char*b,size_t z,int m){(void)d;(void)n;(void)b;(void)z;(void)m;return -1;}
static int ext_save_state(int d,int a,int b,const char*c){(void)d;(void)a;(void)b;(void)c;return -1;}
static int app_file_marker_flags(const char*n){(void)n;return 0;}
static int fake_call(const struct lk_request*q,struct lk_reply*r,int t){(void)q;(void)r;(void)t;return -1;}
#define lk_call fake_call
static int keeper_status_read(int f){(void)f;return 0;}
static int ext_cache_handoff(struct ext_schema*s,int d,uid_t u){(void)s;(void)d;(void)u;return -1;}
static int app_open_file(int d,const char*n,int f){(void)d;(void)n;(void)f;return -1;}
static void keeper_invalidate(void){}
static void send_json(int fd,const char*s){(void)fd;(void)s;response=200;}
''' + handler + r'''
int main(int argc,char**argv){if(argc!=3)return 2;snprintf(schema_json,sizeof(schema_json),"%s",argv[1]);h_extension_action(1,"",argv[2]);printf("%d %d\n",response,reached);return 0;}
'''
        (p / 'harness.c').write_text(code)
        cls.exe = p / 'handler'
        subprocess.run(['gcc', '-O2', '-I'+str(ROOT/'hooks/webd'), '-I'+str(ROOT/'hooks/robust'), str(p/'harness.c'), '-o', str(cls.exe)], check=True)

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def invoke(self, fields, actions, action, values):
        schema = dict(version=1, title='Synthetic', fields=fields, actions=actions)
        body = dict(name='synthetic.sh', action=action, values=values)
        result = subprocess.run([str(self.exe), json.dumps(schema), json.dumps(body)], text=True, capture_output=True, check=True)
        return tuple(map(int, result.stdout.split()))

    def test_mode_action_is_rejected_before_keeper(self):
        fields = [dict(name='MODEL_BARGE_ANY', label='mode', type='select', options=['0', '1']),
                  dict(name='prompt', label='prompt', type='text')]
        actions = [dict(id='save', label='save', fields=['MODEL_BARGE_ANY', 'prompt'])]
        for value in ('0', '1'):
            with self.subTest(value=value):
                status, reached = self.invoke(fields, actions, 'save', {'MODEL_BARGE_ANY': value, 'prompt':'synthetic'})
                self.assertEqual((status, reached), (403, 0))

    def test_generated_account_save_reaches_normal_path_with_other_settings(self):
        import sys
        sys.path.insert(0, str(ROOT / 'runtime/model-adapter'))
        try:
            from build_accounts import build
            dest = Path(self.tmp.name) / 'generated'
            build(dest)
        finally:
            sys.path.pop(0)
        for provider in ('chatgpt', 'grok'):
            with self.subTest(provider=provider):
                text = (dest / (provider + '_account.sh')).read_text(encoding='utf-8')
                schema = json.loads(text.split('# LX06-EXTENSION-BEGIN\n# ', 1)[1].split('\n', 1)[0])
                action = next(a for a in schema['actions'] if a['id'] == 'save')
                fields = {f['name']: f for f in schema['fields']}
                values = {name: fields[name]['default'] for name in action['fields']}
                status, reached = self.invoke(schema['fields'], schema['actions'], 'save', values)
                self.assertEqual((status, reached), (503, 1))

    def test_declared_mode_env_alias_is_rejected_before_keeper(self):
        fields = [dict(name='mode_alias', env='MODEL_BARGE_ANY', label='mode', type='select', options=['0', '1'])]
        actions = [dict(id='save', label='save', fields=['mode_alias'])]
        for value in ('0', '1'):
            with self.subTest(value=value):
                self.assertEqual(self.invoke(fields, actions, 'save', {'mode_alias': value}), (403, 0))

    def test_settings_tool_alone_still_accepts_mode_save(self):
        # This intentionally documents the trust boundary: the HTTP guard does
        # not sandbox arbitrary scripts or direct local settings-tool invocations.
        p = Path(self.tmp.name)
        binary = p / 'settings-tool'
        store = p / 'fixture-store'
        subprocess.run(['gcc', '-O2', f'-DLX06_SETTINGS_DIR="{store}"',
                        str(ROOT/'runtime/model-adapter/script-settings.c'), '-o', str(binary)], check=True)
        schema = dict(version=1, title='Synthetic',
                      fields=[dict(name='MODEL_BARGE_ANY', label='mode', type='select', options=['0','1'])],
                      actions=[dict(id='save', label='save', fields=['MODEL_BARGE_ANY'])])
        script = p / 'fixture.sh'
        script.write_text('#!/bin/sh\n# LX06-EXTENSION-BEGIN\n# '+json.dumps(schema)+'\n# LX06-EXTENSION-END\n')
        script.chmod(0o600)
        body = json.dumps(dict(name=script.name, action='save', values={'MODEL_BARGE_ANY':'1'}))
        result = subprocess.run([str(binary), 'save', str(script)], input=body, text=True, capture_output=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(json.loads((store/(script.name+'.json')).read_text())['MODEL_BARGE_ANY'], '1')

    def test_unrelated_actions_and_separate_modes_reach_normal_path(self):
        fields = [dict(name='MODEL_BARGE_ANY', label='mode', type='select', options=['0', '1']),
                  dict(name='OTHER_BARGE_ANY', label='other', type='select', options=['0', '1'])]
        actions = [dict(id='load', label='load', fields=[]), dict(id='saveother', label='save', fields=['OTHER_BARGE_ANY'])]
        for action, values in [('load', {}), ('saveother', {'OTHER_BARGE_ANY':'1'})]:
            with self.subTest(action=action):
                self.assertEqual(self.invoke(fields, actions, action, values), (503, 1))


if __name__ == '__main__':
    unittest.main()
