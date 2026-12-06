"""Actual dynamic-catalogue validation, runner commits and settings saves.

No device, account or live model endpoint. New IDs are proved against successful
script output; failed actions cannot replace that allowlist or saved settings.
"""
import ctypes
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
import uuid

ROOT = Path(__file__).resolve().parents[1]


def declaration():
    return dict(version=1,title='动态目录',load='load',
        fields=[dict(name='model',label='模型',type='select',dynamic=True,options=['old'],default='old',maxBytes=128,env='MODEL_ID')],
        actions=[dict(id='load',label='读取',fields=[]),dict(id='models',label='获取模型',fields=[]),dict(id='save',label='保存',fields=['model'])])


class DynamicExtensionTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp=tempfile.TemporaryDirectory();cls.p=Path(cls.tmp.name);(cls.p/'apps').mkdir()
        prefix='''#define _GNU_SOURCE
#include <sys/stat.h>
#include <sys/wait.h>
#include <signal.h>
#include <fcntl.h>
#define LX06_STATBUF struct stat
#define LX06_FSTAT fstat
#include "app-extension.h"
#include "app-extension-options.h"
'''
        (cls.p/'check.c').write_text(prefix+'''
int check(const char*schema,const char*event) {struct ext_schema s;snprintf(s.json,sizeof(s.json),"%s",schema);return ext_parse(&s)==1&&ext_public_schema(event,&s);}
int request(const char*schema,const char*path,const char*body) {struct ext_schema s;char action[33];snprintf(s.json,sizeof(s.json),"%s",schema);if(ext_parse(&s)!=1)return 0;int d=open(path,O_DIRECTORY);if(d>=0){ext_cache_load(&s,d);close(d);}return ext_request(&s,body,action);}
int parse(const char*schema){struct ext_schema s;snprintf(s.json,sizeof(s.json),"%s",schema);return ext_parse(&s);}
int handoff(const char*schema,const char*path,int uid){struct ext_schema s;snprintf(s.json,sizeof(s.json),"%s",schema);if(ext_parse(&s)!=1)return -1;int d=open(path,O_DIRECTORY);if(d<0)return -1;ext_cache_load(&s,d);int rc=fchown(d,0,0)||ext_cache_handoff(&s,d,(uid_t)uid)||fchown(d,(uid_t)uid,(uid_t)uid);close(d);return rc;}
int request_uid(const char*schema,const char*path,const char*body,int uid){pid_t p=fork();if(p<0)return 0;if(!p){if(setgid((gid_t)uid)||setuid((uid_t)uid))_exit(2);_exit(request(schema,path,body)?0:1);}int status;waitpid(p,&status,0);return WIFEXITED(status)&&WEXITSTATUS(status)==0;}
''')
        subprocess.run(['gcc','-O2','-shared','-fPIC','-I'+str(ROOT/'hooks/webd'),str(cls.p/'check.c'),'-o',str(cls.p/'check.so')],check=True)
        cls.lib=ctypes.CDLL(str(cls.p/'check.so'))
        for fn,n in [('check',2),('request',3),('parse',1)]:getattr(cls.lib,fn).argtypes=[ctypes.c_char_p]*n
        cls.lib.handoff.argtypes=[ctypes.c_char_p,ctypes.c_char_p,ctypes.c_int]
        cls.lib.request_uid.argtypes=[ctypes.c_char_p,ctypes.c_char_p,ctypes.c_char_p,ctypes.c_int]
        runner=prefix+f'''
#include "keeper_client.h"
#define APPPERSIST "{cls.p}/apps"
#define EXT_TIMEOUT_MS 1200
static int write_all(int fd,const char*p,size_t n){{return ext_cache_write_bytes(fd,p,n);}}
#include "app-extension-runner.h"
int main(int argc,char**argv){{return webd_extension_main(argc,argv);}}
'''
        (cls.p/'runner.c').write_text(runner)
        subprocess.run(['gcc','-O2','-I'+str(ROOT/'hooks/webd'),'-I'+str(ROOT/'hooks/robust'),str(cls.p/'runner.c'),'-o',str(cls.p/'runner')],check=True)
        subprocess.run(['gcc','-O2',f'-DLX06_SETTINGS_DIR="{cls.p}/settings"',str(ROOT/'runtime/model-adapter/script-settings.c'),'-o',str(cls.p/'settings-tool')],check=True)
        api=(ROOT/'hooks/webd/app-extension-api.h').read_text()
        state=api[api.index('static void h_extension_state('):api.index('static int ext_same_origin(')]
        (cls.p/'state.c').write_text(prefix+'''
static const char*script_path,*directory;
static int ext_query_name(const char*q,char n[65]){(void)q;strcpy(n,"test.sh");return 1;}
static int ext_running(const char*n){(void)n;return 0;}
static int ext_schema_load(const char*n,struct ext_schema*s){(void)n;int f=open(script_path,O_RDONLY);int r=ext_read(f,s);close(f);return r;}
static int ext_dir_open(const char*n,int create,char*p,size_t z){(void)n;(void)create;snprintf(p,z,"%s",directory);return open(directory,O_DIRECTORY);}
static void app_http_error(int fd,int code,const char*message){(void)fd;(void)code;(void)message;puts("{\\"ok\\":false}");}
static int app_file_marker_flags(const char*n){(void)n;return 0;}
#define APP_COPY_CODES 1
static void send_json(int fd,const char*s){(void)fd;puts(s);}
'''+state+'''
int main(int argc,char**argv){if(argc!=3)return 2;script_path=argv[1];directory=argv[2];h_extension_state(1,"name=test.sh");return 0;}
''')
        subprocess.run(['gcc','-O2','-I'+str(ROOT/'hooks/webd'),str(cls.p/'state.c'),'-o',str(cls.p/'state-api')],check=True)
        Path('/tmp/lx06-extensions').mkdir(mode=0o755,exist_ok=True)

    @classmethod
    def tearDownClass(cls):cls.tmp.cleanup()

    def setUp(self):
        self.dir=Path('/tmp/lx06-extensions')/('ext-'+uuid.uuid4().hex);self.dir.mkdir(mode=0o700)
        self.addCleanup(shutil.rmtree,self.dir)
        self.s=declaration();self.script=self.p/'apps'/('dynamic-'+uuid.uuid4().hex+'.sh')
        self.catalogue={'options':{'model':[{'value':'new','label':'新模型 <img onerror=never>'},{'value':'fast','label':'快速'}]},'message':'目录已获取'}
        self.write_script()

    def write_script(self,models=None):
        event=json.dumps(self.catalogue,ensure_ascii=False,separators=(',',':'))
        body=models or "printf '%s\\n' '"+event+"'\n"
        self.script.write_text('#!/bin/sh\n# LX06-EXTENSION-BEGIN\n# '+json.dumps(self.s,ensure_ascii=False,separators=(',',':'))+'\n# LX06-EXTENSION-END\nset -e\n'+f'''
case "$2" in
 load) "{self.p}/settings-tool" show "$0";;
 save) "{self.p}/settings-tool" save "$0";printf '%s\\n' '{{"message":"随后状态"}}';;
 models) {body};;
esac
''');self.script.chmod(0o600)

    def settings(self,cmd,values=None):
        raw=None if values is None else json.dumps({'name':self.script.name,'action':'save','values':values})
        return subprocess.run([str(self.p/'settings-tool'),cmd,str(self.script)],input=raw,text=True,capture_output=True,
            env={**os.environ,'LX06_EXTENSION_DIR':str(self.dir)},timeout=3)

    def action(self,action,values=None):
        f=self.dir/'input.json';f.write_text(json.dumps({'name':self.script.name,'action':action,'values':values or {}}));f.chmod(0o600)
        r=subprocess.run([str(self.p/'runner'),'--extension-run',str(self.dir),str(self.script),action],capture_output=True,timeout=4)
        self.assertEqual(r.returncode,0,r.stdout+r.stderr)
        return json.loads((self.dir/'state.json').read_text())

    def request_ok(self,value):
        raw=json.dumps(self.s,ensure_ascii=False,separators=(',',':'))+'\n'
        return self.lib.request(raw.encode(),str(self.dir).encode(),json.dumps({'action':'save','values':{'model':value}}).encode())

    def state_api(self):
        r=subprocess.run([str(self.p/'state-api'),str(self.script),str(self.dir)],capture_output=True,text=True,check=True)
        return json.loads(r.stdout)

    def test_new_id_requires_successful_catalogue_and_save_keeps_multi_event_values(self):
        self.assertEqual(self.request_ok('new'),0)
        self.assertEqual(self.settings('has-options').returncode,1)
        self.assertNotEqual(self.settings('save',{'model':'new'}).returncode,0)
        state=self.action('models');self.assertEqual(state['exit'],0)
        self.assertFalse(state['values_updated'])
        self.assertEqual(self.settings('has-options').returncode,0)
        self.assertEqual(self.request_ok('new'),1);self.assertEqual(self.request_ok('invented'),0)
        shown=json.loads(self.settings('show').stdout)
        self.assertEqual(shown['values']['model'],'old')
        self.assertEqual(shown['options']['model'][0]['value'],'new')
        state=self.action('save',{'model':'new'});self.assertEqual(state['exit'],0)
        self.assertTrue(state['values_updated']);self.assertNotIn('values',state['event'])
        api=self.state_api();self.assertEqual(api['values']['model'],'new')
        self.assertEqual(api['options']['model'][0]['value'],'new')
        self.assertEqual(json.loads(self.settings('show').stdout)['values']['model'],'new')
        self.assertEqual(self.request_ok('invented'),0)

    def test_repeat_select_uses_declared_catalogue_and_preserves_saved_rows(self):
        self.s['fields'].append(dict(name='entries', label='条目', type='textarea', default='[]'))
        self.s['actions'][-1]['fields'] = ['entries']
        self.s['row_types'] = [dict(id='entry', fields=[
            dict(name='selection', label='选择', type='text', required=True, options_source='model')
        ])]
        self.s['repeat_inputs'] = [dict(id='entries', row_type='entry', display_field='selection', maxRows=4)]
        self.write_script()

        def rows(*selections):
            return {'entries': json.dumps([dict(id=identifier, fields=dict(selection=value))
                                           for identifier, value in selections])}

        choice = rows(('row_1', 'new'), ('row_2', 'fast'))
        self.assertNotEqual(self.settings('save', choice).returncode, 0)
        self.assertEqual(self.action('models')['exit'], 0)
        self.assertEqual(self.action('save', choice)['exit'], 0)
        shown = json.loads(self.settings('show').stdout)
        self.assertEqual(json.loads(shown['values']['entries']), json.loads(choice['entries']))
        saved = (self.p/'settings'/(self.script.name+'.json')).read_bytes()
        self.assertNotEqual(self.settings('save', rows(('row_1', 'new'), ('row_2', 'new'))).returncode, 0)
        self.assertEqual((self.p/'settings'/(self.script.name+'.json')).read_bytes(), saved)
        self.assertNotEqual(self.settings('save', rows(('row_1', 'invented'))).returncode, 0)
        self.catalogue = {'options': {'model': []}}
        self.write_script()
        self.assertEqual(self.action('models')['exit'], 0)
        self.assertEqual(self.action('save', rows(('row_2', 'fast')))['exit'], 0)
        self.assertNotEqual(self.settings('save', rows(('row_3', 'new'))).returncode, 0)
        self.assertEqual(self.action('save', rows())['exit'], 0)

    def test_failed_or_invalid_catalogue_does_not_replace_committed_options_or_settings(self):
        self.action('models');self.action('save',{'model':'new'})
        cache=(self.dir/'dynamic.json').read_bytes();saved=(self.p/'settings'/(self.script.name+'.json')).read_bytes()
        good=dict(options={'model':[{'value':'bad-new','label':'新目录'}]})
        self.write_script("printf '%s\\n' '"+json.dumps(good)+"';exit 7\n")
        self.assertEqual(self.action('models')['exit'],7)
        self.assertEqual((self.dir/'dynamic.json').read_bytes(),cache)
        self.assertEqual(self.request_ok('bad-new'),0)
        self.write_script("printf '%s\\n' '{\"options\":{\"unknown\":[]}}'\n")
        self.assertEqual(self.action('models')['exit'],65)
        self.assertEqual((self.dir/'dynamic.json').read_bytes(),cache)
        self.assertEqual((self.p/'settings'/(self.script.name+'.json')).read_bytes(),saved)
        api=self.state_api();self.assertIsNone(api['values'])
        self.assertEqual(api['options']['model'][0]['value'],'new')

    def test_options_only_success_cannot_republish_old_values_as_current_action(self):
        self.action('load');self.action('models')
        self.assertIsNone(self.state_api()['values'])
        self.assertEqual(self.state_api()['options']['model'][0]['value'],'new')

    def test_partial_catalogues_and_multiple_output_lines_keep_other_fields(self):
        self.s['fields'].append(dict(name='voice',label='声音',type='select',dynamic=True,options=[]))
        first={'options':{'model':[{'value':'new','label':'新模型'}]}}
        second={'options':{'voice':[{'value':'speaker-a','label':'声音甲'}]}}
        body="printf '%s\\n' '"+json.dumps(first)+"' '"+json.dumps(second)+"'\n"
        self.write_script(body);self.assertEqual(self.action('models')['exit'],0)
        shown=json.loads(self.settings('show').stdout)
        self.assertEqual(set(shown['options']),{'model','voice'})
        second['options']['voice'][0]['value']='speaker-b'
        self.write_script("printf '%s\\n' '"+json.dumps(second)+"'\n")
        self.assertEqual(self.action('models')['exit'],0)
        self.assertEqual(self.request_ok('new'),1)
        shown=json.loads(self.settings('show').stdout)
        self.assertEqual(shown['options']['voice'][0]['value'],'speaker-b')
        self.assertEqual(shown['options']['model'][0]['value'],'new')

    def test_large_valid_catalogue_does_not_break_settings_readback(self):
        self.s['fields'].append(dict(name='prompt',label='提示',type='textarea',default='x'*2000))
        self.catalogue={'options':{'model':[{'value':'v'+str(i),'label':'L'*90} for i in range(64)]}}
        self.assertLess(len(json.dumps(self.catalogue,separators=(',',':'))),8192)
        self.write_script();self.assertEqual(self.action('models')['exit'],0)
        r=self.settings('show');self.assertEqual(r.returncode,0,r.stdout+r.stderr)
        shown=json.loads(r.stdout);self.assertEqual(len(shown['values']['prompt']),2000)
        self.assertNotIn('options',shown)
        self.assertEqual(len(self.state_api()['options']['model']),64)

    def test_old_saved_id_survives_new_catalogue_missing_it_and_cache_loss(self):
        self.action('models');self.action('save',{'model':'new'})
        self.catalogue={'options':{'model':[{'value':'fast','label':'另一个'}]}}
        self.write_script();self.action('models')
        self.assertEqual(self.request_ok('new'),1)
        self.assertEqual(json.loads(self.settings('show').stdout)['values']['model'],'new')
        (self.dir/'dynamic.json').unlink()
        self.assertEqual(self.settings('has-options').returncode,1)
        self.assertEqual(self.settings('save',{'model':'new'}).returncode,0)
        self.assertNotEqual(self.settings('save',{'model':'fast'}).returncode,0)
        self.action('load');self.assertEqual(self.request_ok('new'),1)

    def test_schema_change_and_untrusted_cache_never_supply_an_allowlist(self):
        self.action('models');self.assertEqual(self.request_ok('new'),1)
        self.s['fields'][0]['label']='新声明';self.write_script()
        self.assertEqual(self.settings('has-options').returncode,1)
        self.assertEqual(self.request_ok('new'),0)
        self.action('models');path=self.dir/'dynamic.json';path.chmod(0o644)
        self.assertEqual(self.settings('has-options').returncode,2)
        self.assertEqual(self.request_ok('new'),0)
        path.chmod(0o600);other=self.dir/'outside';path.rename(other);path.symlink_to(other)
        self.assertEqual(self.settings('has-options').returncode,2)
        self.assertEqual(self.request_ok('new'),0)

    def test_catalogue_shape_duplicates_limits_and_static_select_are_strict(self):
        s=json.dumps(self.s).encode()
        def check(e):return self.lib.check(s,json.dumps(e,ensure_ascii=False).encode())
        self.assertEqual(check(self.catalogue),1)
        for e in [{'options':{'missing':[]}}, {'options':{'model':[{'value':'x','label':'ok','html':'no'}]}},
                  {'options':{'model':[{'value':'x','label':'ok'},{'value':'x','label':'dup'}]}},
                  {'options':{'model':[{'value':'x'*129,'label':'ok'}]}},
                  {'options':{'model':[{'value':'x','label':'你'*54}]}},
                  {'options':{'model':[{'value':'x\nno','label':'ok'}]}},
                  {'options':{'model':[{'value':'x','label':'bad\tlabel'}]}},
                  {'options':{'model':[{'value':str(i),'label':'x'} for i in range(65)]}}]:
            self.assertEqual(check(e),0,e)
        self.assertEqual(self.lib.check(s,b'{"options":{"model":[],"model":[]}}'),0)
        static=declaration();static['fields'][0].pop('dynamic')
        self.assertEqual(self.lib.check(json.dumps(static).encode(),json.dumps(self.catalogue).encode()),0)
        self.assertEqual(self.lib.parse(json.dumps({**self.s,'actions':[dict(id='a'+str(i),label='按钮',fields=[]) for i in range(12)],'load':'a0'}).encode()),1)
        self.assertEqual(self.lib.parse(json.dumps({**self.s,'actions':[dict(id='a'+str(i),label='按钮',fields=[]) for i in range(13)],'load':'a0'}).encode()),-1)
        for value in ['true',1,None]:
            invalid=declaration();invalid['fields'][0]['dynamic']=value
            self.assertEqual(self.lib.parse(json.dumps(invalid).encode()),-1)
        invalid=declaration();invalid['fields'][0]['type']='text'
        self.assertEqual(self.lib.parse(json.dumps(invalid).encode()),-1)

    def test_global_merged_limit_rejects_whole_update_and_preserves_snapshot(self):
        self.s['fields'].append(dict(name='voice',label='声音',type='select',dynamic=True,options=[]))
        self.catalogue={'options':{'model':[{'value':'v'+str(i),'label':'model'} for i in range(64)]}}
        self.write_script();self.assertEqual(self.action('models')['exit'],0)
        before=(self.dir/'dynamic.json').read_bytes()
        self.write_script("printf '%s\\n' '{\"options\":{\"voice\":[{\"value\":\"speaker\",\"label\":\"voice\"}]}}'\n")
        self.assertEqual(self.action('models')['exit'],65)
        self.assertEqual((self.dir/'dynamic.json').read_bytes(),before)

    def test_declared_default_is_allowed_even_with_empty_seed_catalogue(self):
        self.s['fields'][0]['options']=[];self.write_script()
        self.assertEqual(self.request_ok('old'),1)
        self.assertEqual(self.request_ok('other'),0)

    def test_forget_options_invalidates_running_snapshot_without_touching_saved_values(self):
        self.action('models');self.action('save',{'model':'new'})
        saved=(self.p/'settings'/(self.script.name+'.json')).read_bytes()
        body=f'"{self.p}/settings-tool" show "$0";"{self.p}/settings-tool" forget-options "$0";printf \'%s\\n\' \'{{"message":"账户已切换"}}\'\n'
        self.write_script(body);state=self.action('models')
        self.assertEqual(state['exit'],0);self.assertFalse(state['values_updated'])
        self.assertFalse((self.dir/'dynamic.json').exists());self.assertFalse((self.dir/'dynamic.reset').exists())
        self.assertEqual(self.settings('has-options').returncode,1)
        self.assertEqual(json.loads(self.settings('show').stdout)['values']['model'],'new')
        self.assertEqual((self.p/'settings'/(self.script.name+'.json')).read_bytes(),saved)
        before=(self.dir/'state.json').read_bytes()
        for _ in range(2):self.assertEqual(self.settings('forget-options').returncode,0)
        self.assertEqual((self.dir/'state.json').read_bytes(),before)
        self.assertEqual((self.dir/'dynamic.reset').stat().st_mode&0o777,0o600)
        self.write_script();self.assertEqual(self.action('models')['exit'],0)
        self.assertEqual(self.settings('has-options').returncode,0)

    def test_account_switch_commits_the_new_catalogue_in_the_same_action(self):
        self.action('models')
        body=f'''"{self.p}/settings-tool" forget-options "$0"
printf '%s\n' '{{"options":{{"model":[{{"value":"fresh","label":"Fresh"}}]}}}}'
printf '%s\n' '{{"message":"new account"}}'
'''
        self.write_script(body)
        self.assertEqual(self.action('models')['exit'],0)
        self.assertEqual(self.request_ok('fresh'),1)
        self.assertEqual(self.request_ok('new'),0)

    def test_reassigned_nonroot_slot_receives_only_verified_catalogue(self):
        if os.getuid()!=0:self.skipTest('requires root to simulate keeper UIDs')
        self.action('models');old_uid,new_uid=61011,61017
        os.chown(self.dir/'dynamic.json',old_uid,old_uid);os.chown(self.dir,old_uid,old_uid)
        raw=(json.dumps(self.s,ensure_ascii=False,separators=(',',':'))+'\n').encode()
        self.assertEqual(self.lib.handoff(raw,str(self.dir).encode(),new_uid),0)
        self.assertEqual((self.dir/'dynamic.json').stat().st_uid,new_uid)
        body=json.dumps({'action':'save','values':{'model':'new'}}).encode()
        self.assertEqual(self.lib.request_uid(raw,str(self.dir).encode(),body,new_uid),1)
        outside=self.dir/'outside';outside.write_text('do not chown');os.chown(outside,old_uid,old_uid)
        (self.dir/'dynamic.json').unlink();(self.dir/'dynamic.json').symlink_to(outside)
        self.assertEqual(self.lib.handoff(raw,str(self.dir).encode(),new_uid),0)
        self.assertFalse((self.dir/'dynamic.json').exists())
        self.assertEqual(outside.stat().st_uid,old_uid)

    def test_forget_options_rejects_untrusted_directory_or_reset_without_side_effects(self):
        self.action('models');before=(self.dir/'dynamic.json').read_bytes()
        target=self.p/('reset-target-'+uuid.uuid4().hex);target.write_text('keep');target.chmod(0o600)
        (self.dir/'dynamic.reset').symlink_to(target)
        self.assertEqual(self.settings('forget-options').returncode,2)
        self.assertEqual((self.dir/'dynamic.json').read_bytes(),before)
        self.assertEqual(target.read_text(),'keep')
        outside=self.p/('outside-options-'+uuid.uuid4().hex);outside.mkdir(mode=0o700)
        protected=outside/'dynamic.json';protected.write_text('keep')
        r=subprocess.run([str(self.p/'settings-tool'),'forget-options',str(self.script)],capture_output=True,
            env={**os.environ,'LX06_EXTENSION_DIR':str(outside)})
        self.assertEqual(r.returncode,2);self.assertEqual(protected.read_text(),'keep')
        missing='/tmp/lx06-extensions/ext-'+uuid.uuid4().hex
        r=subprocess.run([str(self.p/'settings-tool'),'forget-options',str(self.script)],capture_output=True,
            env={**os.environ,'LX06_EXTENSION_DIR':missing})
        self.assertEqual(r.returncode,0);self.assertFalse(Path(missing).exists())


if __name__=='__main__':unittest.main()
