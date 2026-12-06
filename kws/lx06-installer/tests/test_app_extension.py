"""Host boundary tests for script metadata and typed action requests.

No uploaded script is executed to discover controls; these tests intentionally
include malformed, duplicate and hostile browser inputs.
"""
import ctypes
import json
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]

def schema():
    return dict(version=1, title='账户登录', fields=[
        dict(name='model', label='模型', type='select', options=['auto', 'fast'], default='auto'),
        dict(name='prompt', label='内容', type='textarea'),
        dict(name='secret', label='口令', type='password'),
        dict(name='count', label='次数', type='number'),
        dict(name='enabled', label='启用', type='checkbox', default='true'),
    ], actions=[dict(id='login', label='登录', fields=[]),
                dict(id='save', label='保存', fields=['model', 'prompt', 'secret', 'count', 'enabled'])])

class ExtensionTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        p = Path(cls.tmp.name)
        (p/'test.c').write_text('''#define _GNU_SOURCE
#include "app-extension.h"
int schema_ok(const char *s) { struct ext_schema a; snprintf(a.json,sizeof(a.json),"%s",s); return ext_parse(&a); }
int request_ok(const char *s,const char *r) { struct ext_schema a; char action[33]; snprintf(a.json,sizeof(a.json),"%s",s); if(ext_parse(&a)!=1)return 0;return ext_request(&a,r,action); }
int declaration(int fd) { struct ext_schema a; return ext_read(fd,&a); }
int output_ok(const char *s) { return ext_public(s); }
int values_ok(const char *s,const char *e) { struct ext_schema a; snprintf(a.json,sizeof(a.json),"%s",s);if(ext_parse(&a)!=1)return 0;return ext_public_schema(e,&a); }
''')
        subprocess.run(['gcc','-shared','-fPIC','-O2','-I'+str(ROOT/'hooks/webd'),str(p/'test.c'),'-o',str(p/'test.so')],check=True)
        cls.lib=ctypes.CDLL(str(p/'test.so'))
        cls.lib.schema_ok.argtypes=[ctypes.c_char_p]
        cls.lib.request_ok.argtypes=[ctypes.c_char_p,ctypes.c_char_p]
        cls.lib.output_ok.argtypes=[ctypes.c_char_p]
        cls.lib.values_ok.argtypes=[ctypes.c_char_p,ctypes.c_char_p]
        cls.lib.declaration.argtypes=[ctypes.c_int]

    @classmethod
    def tearDownClass(cls): cls.tmp.cleanup()

    def check(self, s): return self.lib.schema_ok(json.dumps(s,ensure_ascii=False).encode())

    def test_word_list_total_utf8_bytes_against_shared_request_validator(self):
        for fmt in ('words', 'aliases'):
            s=schema();s['fields']=[dict(name='words',label='词',type='text',format=fmt)]
            s['actions']=[dict(id='save',label='保存',fields=['words'])]
            raw=json.dumps(s,ensure_ascii=False).encode()
            for length,expected in ((511,1),(512,1),(768,1),(769,0)):
                pieces=['a'*100]* (length//101)
                remainder=length-(len(pieces)*101)
                value=','.join(pieces+['a'*remainder])
                self.assertEqual(len(value.encode()),length)
                req=json.dumps(dict(action='save',values=dict(words=value))).encode()
                self.assertEqual(self.lib.request_ok(raw,req),expected,(fmt,length))
            unicode='，'.join(['汉'*36]*7)
            self.assertEqual(len(unicode.encode()),774)
            req=json.dumps(dict(action='save',values=dict(words=unicode)),ensure_ascii=False).encode()
            self.assertEqual(self.lib.request_ok(raw,req),0)

    def test_schema_controls_and_no_password_default(self):
        s=schema(); self.assertEqual(self.check(s),1)
        for typ in ['text','textarea','password','number','checkbox']:
            s=schema();s['fields'][1]['type']=typ
            self.assertEqual(self.check(s),1)
        s=schema();s['fields'][2]['default']='secret'
        self.assertEqual(self.check(s),-1)

    def test_decimal_slider_bounds_and_step_are_enforced_by_server(self):
        s=schema();s['fields'][3].update(widget='slider',min=-12,max=12,step=.01,precision=2,center=0,unit='dB',default='0.00')
        s['actions'][1]['fields']=['count']
        self.assertEqual(self.check(s),1)
        raw=json.dumps(s).encode()
        for value,expected in [('0.00',1),('-12.00',1),('12.00',1),('-3.25',1),('2.34',1),
                               ('12.01',0),('-12.01',0),('1.001',0),('nan',0),('',0),('1;id',0)]:
            req=json.dumps(dict(name='test.sh',action='save',values=dict(count=value))).encode()
            self.assertEqual(self.lib.request_ok(raw,req),expected,value)
        import copy
        for change in [dict(step=0),dict(step=-1),dict(precision=5),dict(center=13),dict(min=13),dict(min=float('nan')),dict(widget='execute')]:
            bad=copy.deepcopy(s);bad['fields'][3].update(change);self.assertEqual(self.check(bad),-1,change)

    def test_switches_and_segments_have_bounded_labels_and_values(self):
        s=schema();s['fields'][0].update(widget='segments',optionLabels=['自动','快速'])
        s['fields'][4].update(widget='switch');self.assertEqual(self.check(s),1)
        s['fields'][0]['optionLabels']=['错误长度'];self.assertEqual(self.check(s),-1)
        s=schema();s['fields'][0].update(widget='switch');self.assertEqual(self.check(s),-1)
        s['fields'][0].update(options=['0','1'],default='0');self.assertEqual(self.check(s),1)

    def test_script_workflow_references_are_bounded_and_typed(self):
        s=schema()
        s['flow']=dict(initial='login',steps=[dict(id='login',title='登录',fields=['secret'],actions=['login'],watch='login',interval=8),
                                            dict(id='configure',title='设置',fields=['model'],actions=['save'],back='login')])
        self.assertEqual(self.check(s),1)
        import copy
        for change in [lambda x:x['flow'].update(initial='missing'),
                       lambda x:x['flow']['steps'][0].update(watch='save'),
                       lambda x:x['flow']['steps'][0].update(interval=1),
                       lambda x:x['flow']['steps'][1].update(back='missing'),
                       lambda x:x['flow']['steps'][0].update(fields=['unknown']),
                       lambda x:x['flow']['steps'].append(x['flow']['steps'][0]),
                       lambda x:x['flow']['steps'][0].update(html='unsafe')]:
            bad=copy.deepcopy(s);change(bad);self.assertEqual(self.check(bad),-1)
        good=json.dumps(s).encode()
        self.assertEqual(self.lib.values_ok(good,b'{"step":"configure","message":"ready"}'),1)
        self.assertEqual(self.lib.values_ok(good,b'{"step":"missing"}'),0)

    def test_schema_rejects_unknown_duplicate_and_unbounded(self):
        for mutate in [lambda s:s.update(version='1'),lambda s:s.update(html='<script>'),
                       lambda s:s['fields'].append(s['fields'][0]),
                       lambda s:s['fields'][0].update(type='file'),
                       lambda s:s['actions'][0].update(fields=['missing']),
                       lambda s:s['actions'][0].update(id='$(id)'),
                       lambda s:s['actions'][1].update(fields=['model','model']),
                       lambda s:s.update(actions=s['actions']*5)]:
            s=schema();mutate(s);self.assertEqual(self.check(s),-1)
        raw=json.dumps(schema()).replace('"version": 1','"version": 1,"version": 1')
        self.assertEqual(self.lib.schema_ok(raw.encode()),-1)

    def test_request_types_and_action_allowlist(self):
        s=json.dumps(schema()).encode()
        values=dict(model='auto',prompt='正常文本 $(touch /tmp/NEVER) `echo no`',secret='abc',count='1.25',enabled='false')
        def run(v,action='save'):
            return self.lib.request_ok(s,json.dumps(dict(name='demo.sh',action=action,values=v)).encode())
        self.assertEqual(run(values),1)
        self.assertEqual(run({},'login'),1)
        self.assertEqual(run(values,'unknown'),0)
        for key,val in [('model','other'),('count','NaN'),('count',5),('enabled',True),('enabled','1'),('prompt','x'*2049),('prompt','a\x00b')]:
            bad=values.copy();bad[key]=val;self.assertEqual(run(bad),0,(key,val))
        bad=values.copy();bad['extra']='x';self.assertEqual(run(bad),0)
        self.assertEqual(run({}),0)
        r=json.dumps(dict(name='demo.sh',action='login',values={})).replace('"values": {}','"values": {}, "values": {}')
        self.assertEqual(self.lib.request_ok(s,r.encode()),0)

    def test_leading_comments_only_and_incomplete_block(self):
        block='# LX06-EXTENSION-BEGIN\n# '+json.dumps(schema())+'\n# LX06-EXTENSION-END\n'
        for text,result in [('#!/bin/sh\n'+block+'echo ok\n',1),('echo hi\n'+block,0),
                            ('#!/bin/sh\necho old\n',0),(block.replace('# LX06-EXTENSION-END\n',''),-1),
                            ('# LX06-EXTENSION-BEGIN\n'+('x'*20000),-1)]:
            with tempfile.TemporaryFile() as f:
                f.write(text.encode());f.flush();self.assertEqual(self.lib.declaration(f.fileno()),result)

    def test_public_output_excludes_tokens_and_unsafe_links(self):
        for event in [dict(message='成功'),dict(link='https://auth.example.com/login',code='ABC-123'),{}]:
            self.assertEqual(self.lib.output_ok(json.dumps(event).encode()),1)
        for event in [dict(access_token='private'),dict(link='javascript:alert(1)'),dict(link='http://example.com'),
                      dict(message={'html':'x'}),dict(code='x'*129),dict(message='x\x00y')]:
            self.assertEqual(self.lib.output_ok(json.dumps(event).encode()),0)

    def test_dynamic_values_cannot_return_password_unknown_or_wrong_type(self):
        s=json.dumps(schema()).encode()
        for values,expected in [({'model':'fast'},1),({'secret':'private'},0),({'unknown':'x'},0),
                                ({'enabled':'1'},0),({'model':'invalid'},0),({'prompt':'a\x00b'},0)]:
            self.assertEqual(self.lib.values_ok(s,json.dumps(dict(values=values)).encode()),expected)
        self.assertEqual(self.lib.values_ok(s,b'{"values":{"model":"fast","model":"auto"}}'),0)

if __name__=='__main__': unittest.main()
