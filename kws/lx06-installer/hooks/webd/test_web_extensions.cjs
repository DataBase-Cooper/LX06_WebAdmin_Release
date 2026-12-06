const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const html = fs.readFileSync(process.env.LX06_EXTENSION_TEST_PAGE || __dirname + '/index.html', 'utf8');
class Element {
  set textContent(v) {this._text=v;this.children=[];}
  get textContent() {return this._text||'';}
  set innerHTML(_) {throw new Error('Extension content must use inert DOM text');}
  set value(v) {
    this._value=String(v);
    if(this.tagName==='select')for(const option of this.children)option.selected=option.value===this._value;
  }
  get value() {return this.tagName==='select'?(this.children.find(o=>o.selected)?.value||''):this._value;}
  constructor(tag='div') { this.tagName=tag;this.children=[];this.hidden=false;this._value='';this.events={};this.type='';this.style={};this.dataset={};this.isConnected=true; }
  selectDefault() {
    if(this.tagName==='select'&&!this.children.some(o=>o.selected)) {
      const first=this.children.find(o=>!o.disabled);if(first)first.selected=true;
    }
  }
  append(...nodes) {this.children.push(...nodes);this.selectDefault();}
  replaceChildren(...nodes) {this.children=nodes;this.selectDefault();}
  addEventListener(k,f) {this.events[k]=f;}
  removeAttribute(k) {delete this[k];}
  setAttribute(k,v) {this[k]=String(v);}
  get firstElementChild() {return this.children[0] || null;}
  get lastElementChild() {return this.children.at(-1) || null;}
  get classList() {return {add:name=>{this.className=(this.className || '')+' '+name;}};}
  focus() {this.focused=true;}
  after(node) { this.nextElementSibling=node; }
  play() { this.played=true;return Promise.resolve(); }
  pause() { this.played=false; }
  remove() { this.isConnected=false; }
  reportValidity() {return true;}
  querySelector(selector) {return this.querySelectorAll(selector)[0] || null;}
  querySelectorAll(selector) {
    const choices=selector.split(',');
    return this.children.flatMap(c=>[c,...c.querySelectorAll(selector)]).filter(c=>
      choices.some(item=>item[0]==='.' ? (c.className || '').split(/\s+/).includes(item.slice(1)) : item===c.tagName));
  }
}
function fixture() {
  const nodes=new Map(), urls=[], tasks=new Map(); let seq=0;
  const schema={version:1,title:'测试',description:'配置',fields:[
    {name:'model',type:'select',label:'模型',options:['auto','fast'],default:'fast'},
    {name:'key',type:'password',label:'口令'},
    {name:'on',type:'checkbox',label:'启用',default:'true'}
  ],actions:[{id:'login',label:'登录',fields:[]},{id:'save',label:'保存',fields:['model','key','on']}]};
  const ctx={codeCopyButton:()=>new Element('button'),cancelRead:()=>{},URL,Map,Promise,TextEncoder,AbortController,console,schema,urls,tasks,
    document:{createElement:t=>new Element(t),addEventListener(){}},
    $:id=>{if(!nodes.has(id))nodes.set(id,new Element());return nodes.get(id);},
    poller:{every(f){tasks.set(++seq,f);return seq;},cancel(id){tasks.delete(id);}},
    reply:{ok:true,running:false,exit:0,event:{message:'就绪'}},
  };
  ctx.api=async (url,body,timeout,headers)=>{urls.push({url,body,headers});if(body)return ctx.actionReply || {ok:true};return url.includes('/state?')?ctx.reply:{ok:true,schema};};
  vm.createContext(ctx);
  const code=html.slice(html.indexOf('  let tokenEntry ='),html.indexOf('  /* ---------- End script extension modal'));
  vm.runInContext(code+'\nglobalThis.ext={openExtension,closeExtension,extensionTick,extensionExecute,extensionRenderResult,inputs:extensionInputs};',ctx);
  return ctx;
}
const settle=()=>new Promise(setImmediate);

test('Xiaozhi greeting repeat rows preview saved text and expose regeneration',async()=>{
  const h=fixture(), name='XZ_WAKE_GREETINGS';
  const saved=[{id:'row_1',fields:{text:'我在'}},{id:'row_2',fields:{text:'你说'}}];
  h.schema.fields=[{name,type:'textarea',label:'唤醒后问候语',default:JSON.stringify(saved)}];
  h.schema.row_types=[{id:'xz_greeting',fields:[{name:'text',label:'问候语',type:'text',required:true,maxBytes:120}]}];
  h.schema.repeat_inputs=[{id:name,row_type:'xz_greeting',display_field:'text',maxRows:5}];
  h.schema.actions=[{id:'save',label:'保存',fields:[name]},
    {id:'xz-greeting-refresh',label:'重新生成问候',fields:[]},{id:'xz-greeting-preview',label:'试听',fields:[name]}];
  h.schema.load='load';
  h.schema.actions.push({id:'load',label:'读取',fields:[]});
  h.reply={ok:true,running:false,exit:0,event:{values:{[name]:JSON.stringify(saved)}}};
  await h.ext.openExtension('xz_watch.sh');
  h.ext.extensionRenderResult(h.reply);
  h.fetch=async (url,options)=>{
    h.urls.push({url,options});
    return {ok:true,blob:async()=>new Blob([new Uint8Array(80)],{type:'audio/wav'})};
  };
  const list=h.ext.inputs.get(name).extensionLabel.children.find(n=>n.className==='extension-repeat-list');
  assert.equal(list.children.length,2);
  const row=list.children[1];
  const preview=row.querySelectorAll('button').find(b=>b.textContent==='试听');
  assert.equal(preview.disabled,false);
  assert.equal(h.$('extensionActions').children.filter(b=>b.textContent==='试听').length,0);
  const refresh=h.$('extensionActions').children.find(b=>b.textContent==='重新生成问候');
  assert.ok(refresh);
  preview.events.click();
  await settle();
  const requested=h.urls.find(e=>e.url==='/api/apps/xz-greeting/audio').options;
  assert.equal(requested.headers['X-LX06-Greeting-Preview'],'1');
  assert.deepEqual(JSON.parse(JSON.parse(requested.body).row),[saved[1]]);
  assert.equal(h.$('extensionMessage').nextElementSibling.played,true);
  assert.ok(!h.urls.some(e=>e.body?.action==='xz-greeting-preview'));
  h.ext.closeExtension();
});

function musicFixture() {
  const h=fixture();
  const script=fs.readFileSync(__dirname+'/../../runtime/model-adapter/online_music_mcp.sh','utf8');
  Object.assign(h.schema,JSON.parse(script.match(/# LX06-EXTENSION-BEGIN\r?\n# ([^\r\n]+)/)[1]));
  return h;
}

test('music sources submit all draft URLs from one header button and show both searches per catalogue', async()=>{
  const h=musicFixture(), name='lx_source_urls';
  const first={id:'row_1',fields:{url:'https://example.test/first.js'}};
  const second={id:'row_2',fields:{url:'https://example.test/second.js'}};
  h.reply={ok:true,running:false,exit:0,event:{values:{[name]:JSON.stringify([first,second]),
    lx_source_checked:JSON.stringify({rows:[{url:first.fields.url,checked:1796556034}]})}}};
  await h.ext.openExtension('online_music_mcp.sh'); await settle();
  const field=h.ext.inputs.get(name).extensionLabel;
  const list=field.children.find(n=>n.className==='extension-repeat-list');
  const row=list.children[1];
  assert.match(list.children[0].querySelector('.extension-source-updated').textContent,/^上次更新时间 /);
  assert.equal(row.querySelector('.extension-source-updated').textContent,'尚未更新');
  assert.deepEqual(row.querySelectorAll('button').map(b=>b.textContent),['移除']);
  const head=field.children.find(n=>n.className==='extension-repeat-head');
  const buttons=head.querySelectorAll('button');
  assert.deepEqual(buttons.map(b=>b.textContent),['测试','＋ 添加']);
  assert.ok(!h.$('extensionActions').children.some(b=>b.textContent==='测试'));
  const input=row.querySelector('input');
  second.fields.url='https://example.test/edited.js';
  input.value=second.fields.url; input.events.input();
  h.reply={ok:true,running:false,exit:0,event:{message:'LX06-CATALOG-1|/qs:A:3000:5000/tx:P:5001:T6010|/wy:S:230:F470/kw:U:U:U'}};
  await buttons[0].events.click(); await settle();
  const request=h.urls.find(call=>call.body?.action==='lx-source-test');
  assert.deepEqual(JSON.parse(request.body.values[name]),[first,second]);
  const result=field.children.find(n=>n.className==='extension-source-times');
  assert.equal(result.children.length,2);
  assert.deepEqual(result.children[0].querySelectorAll('th').map(n=>n.textContent),['曲库','周杰伦','枫']);
  const samples=result.querySelectorAll('td').filter(n=>n.dataset.level!==undefined);
  assert.deepEqual(samples.map(n=>n.dataset.level),['good','slow','bad','bad','good','bad','','']);
  assert.deepEqual(samples.map(n=>n.textContent),['3.000 秒','5.000 秒','5.001 秒','超时 · 6.010 秒','0.230 秒','查询失败 · 0.470 秒','暂无测试接口','暂无测试接口']);
  h.ext.closeExtension();
});

test('music account status clears loading with committed fields before and after sign-in',async()=>{
  for (const message of ['哔哩哔哩未登录','哔哩哔哩已保存登录']) {
    const h=musicFixture();
    h.reply={ok:true,running:false,exit:0,values:{lx_source_urls:'[]'},event:{message}};
    const open=h.ext.openExtension('online_music_mcp.sh');
    assert.equal(h.$('extensionLoading').hidden,false);
    await open; await settle();
    assert.equal(h.$('extensionLoading').hidden,true);
    assert.equal(h.$('extensionRetry').hidden,true);
    assert.equal(h.$('extensionMessage').textContent,message);
    assert.equal(h.$('extensionActions').children[1].disabled,false);
    assert.equal(h.tasks.size,0);
  }
});

test('failed probe skips submission and retry reads fresh account status',async()=>{
  const h=musicFixture();
  h.reply={ok:false,error:'网络异常'};
  await h.ext.openExtension('music.sh');
  assert.equal(h.urls.filter(r=>r.body).length,0);
  assert.equal(h.$('extensionLoading').hidden,true);
  assert.equal(h.$('extensionRetry').hidden,false);
  h.reply={ok:true,running:false,exit:124,event:{message:'读取超时'}};
  await h.$('extensionRetry').events.click(); await settle();
  assert.match(h.$('extensionMessage').textContent,/124/);
  assert.equal(h.$('extensionRetry').hidden,false);
  h.reply={ok:true,running:false,exit:0,values:{lx_source_urls:'[]'},event:{message:'已保存登录'}};
  await h.$('extensionRetry').events.click(); await settle();
  assert.equal(h.$('extensionMessage').textContent,'已保存登录');
  assert.equal(h.$('extensionRetry').hidden,true);
});

test('a successful load without declared form values cannot enable saving',async()=>{
  const h=fixture();
  h.schema.load='load'; h.schema.actions[0].id='load';
  h.reply={ok:true,running:false,exit:0,values:{unrelated:'value'}};
  await h.ext.openExtension('form.sh'); await settle();
  assert.equal(h.$('extensionLoading').hidden,true);
  assert.equal(h.$('extensionRetry').hidden,false);
  assert.match(h.$('extensionMessage').textContent,/没有返回当前配置/);
  await h.ext.extensionExecute(h.schema.actions[1]);
  assert.deepEqual(h.urls.filter(r=>r.body).map(r=>r.body.action),['load']);
  h.reply={ok:true,running:false,exit:0,values:{model:'auto'}};
  await h.$('extensionRetry').events.click(); await settle();
  assert.equal(h.ext.inputs.get('model').value,'auto');
  assert.equal(h.$('extensionRetry').hidden,true);
});

test('timed out initial load exposes retry without duplicating a running action',async()=>{
  const h=musicFixture(); let now=100000;
  h.Date={now:()=>now};
  const api=h.api;
  h.api=(url,body)=>{
    if(body?.action==='load') h.reply={ok:true,running:true};
    return api(url,body);
  };
  await h.ext.openExtension('music.sh'); await settle();
  assert.equal(h.$('extensionLoading').hidden,false);
  now+=45001;
  await h.ext.extensionTick();
  assert.equal(h.$('extensionLoading').hidden,true);
  assert.match(h.$('extensionMessage').textContent,/读取配置超时/);
  assert.equal(h.tasks.size,0);
  await h.$('extensionRetry').events.click(); await settle();
  assert.deepEqual(h.urls.filter(r=>r.body).map(r=>r.body.action),['load']);
});

test('reopened authorization finishes before a fresh account read',async()=>{
  const h=musicFixture();
  h.reply={ok:true,running:true,event:{link:'https://auth.example.com/scan'}};
  await h.ext.openExtension('music.sh');
  assert.equal(h.$('extensionLoading').hidden,true);
  assert.equal(h.$('extensionLink').hidden,false);
  assert.equal(h.urls.filter(r=>r.body).length,0);
  h.reply={ok:true,running:false,exit:0,values:{lx_source_urls:'[]'},event:{message:'已保存登录'}};
  await h.ext.extensionTick(); await settle();
  assert.deepEqual(h.urls.filter(r=>r.body).map(r=>r.body.action),['load']);
  assert.equal(h.$('extensionMessage').textContent,'已保存登录');
  assert.equal(h.$('extensionActions').children[1].disabled,false);
});

test('reopening cancels an old read and ignores its late response',async()=>{
  const h=musicFixture(), cancelled=[];
  h.cancelRead=path=>cancelled.push(path);
  const api=h.api;
  let first;
  h.api=(url,body)=> !first && url.includes('/state?')
    ? new Promise(resolve=>{first=resolve;}) : api(url,body);
  const stale=h.ext.openExtension('music.sh'); await settle();
  h.reply={ok:true,running:false,exit:0,values:{lx_source_urls:'[]'},event:{message:'当前状态'}};
  await h.ext.openExtension('music.sh'); await settle();
  first({ok:true,running:true,event:{message:'旧状态'}});
  await stale;
  assert.equal(cancelled.some(path=>path.includes('/state?')),true);
  assert.equal(h.$('extensionMessage').textContent,'当前状态');
  assert.equal(h.$('extensionLoading').hidden,true);
});

test('declared automatic selections and read-only catalogue paging use normal extension requests', async()=>{
  const h=fixture();
  h.schema.fields=[
    {name:'family',label:'家庭',type:'select',dynamic:true,options:[],onChange:'choose'},
    {name:'inventory',label:'清单',type:'select',dynamic:true,options:[],widget:'cards'},
    {name:'page',label:'翻页',type:'select',dynamic:true,options:[],widget:'pager',onChange:'browse'}
  ];
  h.schema.actions=[{id:'choose',label:'选择家庭',fields:['family']},{id:'browse',label:'清单翻页',fields:['page']}];
  await h.ext.openExtension('example.sh');
  const fields=h.$('extensionFields').children;
  assert.equal(fields[0],h.ext.inputs.get('family').extensionLabel);
  assert.equal(h.$('extensionActions').children.length,0);
  const before=h.urls.filter(x=>x.body).length;
  h.ext.extensionRenderResult({running:false,exit:0,options:{
    family:[{value:'a',label:'家庭 A'},{value:'b',label:'家庭 B'}],
    inventory:[{value:'d1',label:'<灯> · 在线'}],page:[{value:'2',label:'下一页'}]
  },event:{}});
  assert.equal(h.urls.filter(x=>x.body).length,before);
  assert.equal(h.ext.inputs.get('inventory').hidden,true);
  assert.equal(fields[1].lastElementChild.firstElementChild.textContent,'<灯> · 在线');
  const family=h.ext.inputs.get('family');
  family.value='b'; await family.events.change(); await settle();
  assert.equal(h.urls.filter(x=>x.body).at(-1).body.action,'choose');
  assert.equal(h.urls.filter(x=>x.body).at(-1).body.values.family,'b');
  await fields[2].lastElementChild.firstElementChild.events.click(); await settle();
  assert.equal(h.urls.filter(x=>x.body).at(-1).body.action,'browse');
  assert.equal(h.urls.filter(x=>x.body).at(-1).body.values.page,'2');
});

test('reopening a saved repeat list keeps rows when the last event only reports account fields',async()=>{
  const h=fixture();
  h.schema.load='load';
  h.schema.fields=[
    {name:'entries',type:'textarea',label:'手动添加设备',default:'[]'},
    {name:'family',label:'家庭',type:'select',dynamic:true,options:[]}
  ];
  h.schema.actions=[{id:'load',label:'读取',fields:[]},{id:'save',label:'保存',fields:['entries']}];
  h.schema.repeat_inputs=[{id:'entries',row_type:'device',display_field:'name',maxRows:8}];
  h.schema.row_types=[{id:'device',fields:[{name:'name',type:'text',label:'设备',required:true}]}];
  const entries=JSON.stringify([{id:'door',fields:{name:'玻璃门'}}]);
  const family=[{value:'a',label:'家庭 A'}];
  h.reply={ok:true,running:false,exit:0,options:{family},values:{entries,family:'a'},event:{values:{family:'a'}}};
  for(let i=0;i<2;i++) {
    await h.ext.openExtension('example.sh'); await settle();
    const list=h.ext.inputs.get('entries');
    assert.equal(list.value,entries);
    assert.equal(list.extensionLabel.children.find(e=>e.className==='extension-repeat-list').children.length,1);
    h.ext.closeExtension();
  }
});

test('repeat pagination keeps edits and submits every row',async()=>{
  const h=fixture();
  h.schema.fields=[{name:'entries',type:'textarea',label:'手动设备',default:'[]'}];
  h.schema.actions=[{id:'save',label:'保存',fields:['entries']}];
  h.schema.repeat_inputs=[{id:'entries',row_type:'device',display_field:'name',maxRows:16}];
  h.schema.row_types=[{id:'device',fields:[{name:'name',type:'text',label:'操作词',required:true}]}];
  await h.ext.openExtension('example.sh');
  const input=h.ext.inputs.get('entries');
  const rows=Array.from({length:11},(_,i)=>({id:'row_'+i,fields:{name:'操作'+i}}));
  input.value=JSON.stringify(rows); input.extensionSync();
  const list=input.extensionLabel.children[3], pager=input.extensionLabel.lastElementChild;
  assert.equal(list.children.length,10);
  const edit=list.children[0].querySelector('input');
  edit.value='新操作'; edit.events.input();
  pager.lastElementChild.events.click();
  assert.equal(list.children.length,1);
  assert.equal(list.firstElementChild.querySelector('input').value,'操作10');
  await h.ext.extensionExecute(h.schema.actions[0]);
  const sent=JSON.parse(h.urls.find(r=>r.body).body.values.entries);
  assert.equal(sent.length,11);
  assert.equal(sent[0].fields.name,'新操作');
  assert.equal(sent[10].fields.name,'操作10');
});

test('login QR is an inert PNG and is discarded when the action ends', async()=>{
  const h=fixture();
  const qr='iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAACklEQVR4nGMAAQAABQABDQottAAAAABJRU5ErkJggg==';
  await h.ext.openExtension('example.sh');
  h.ext.extensionRenderResult({running:true,event:{qr}});
  assert.equal(h.$('extensionQr').src,'data:image/png;base64,'+qr);
  assert.equal(h.$('extensionQr').hidden,false);
  assert.equal(h.$('extensionPhase').textContent,'等待扫码');
  h.ext.extensionRenderResult({running:true,event:{message:'已扫码，请在手机上确认。'}});
  assert.equal(h.$('extensionQr').hidden,true);
  assert.equal(h.$('extensionPhase').textContent,'处理中');
  assert.equal(h.$('extensionMessage').textContent,'已扫码，请在手机上确认。');
  h.ext.extensionRenderResult({running:true,event:{qr:'data:image/svg+xml,<svg onload=alert(1)>'}});
  assert.equal(h.$('extensionQr').src,undefined);
  h.ext.extensionRenderResult({running:false,exit:128,event:{qr}});
  assert.equal(h.$('extensionQr').hidden,true);
  assert.match(h.$('extensionMessage').textContent,/扫码授权已中断/);
  h.ext.extensionRenderResult({running:true,event:{qr}});
  h.ext.closeExtension();
  assert.equal(h.$('extensionQr').src,undefined);
});

test('Bilibili login keeps a usable authorization link if the browser cannot display the QR', async()=>{
  const h=fixture();
  const qr='iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAACklEQVR4nGMAAQAABQABDQottAAAAABJRU5ErkJggg==';
  const link='https://account.bilibili.com/h5/account-h5/auth/scan-web?qrcode_key=fixture';
  const revoked=[];
  h.URL=class extends URL {
    static createObjectURL(){return 'blob:qr-fixture';}
    static revokeObjectURL(url){revoked.push(url);}
  };
  h.Blob=Blob;h.atob=atob;
  await h.ext.openExtension('music.sh');
  h.ext.extensionRenderResult({running:true,event:{qr,link}});
  h.$('extensionQr').onerror();
  assert.equal(h.$('extensionQr').src,'blob:qr-fixture');
  h.$('extensionQr').onerror();
  h.ext.extensionRenderResult({running:true,event:{qr,link}});
  assert.equal(h.$('extensionQr').hidden,true);
  assert.equal(h.$('extensionLink').href,link);
  assert.equal(h.$('extensionPhase').textContent,'等待授权');
  h.ext.closeExtension();
  assert.deepEqual(revoked,['blob:qr-fixture']);
});

test('Bilibili QR polling bypasses stale status and reports when a QR never arrives',async()=>{
  const h=fixture();let now=100000;
  h.Date={now:()=>now};
  h.schema.actions[0].id='bilibili-login';
  await h.ext.openExtension('music.sh');
  h.reply={ok:true,running:true,event:{message:'处理中…'}};
  await h.ext.extensionExecute(h.schema.actions[0]);await settle();
  now+=31000;
  await h.ext.extensionTick();
  assert.equal(h.$('extensionPhase').textContent,'获取二维码超时');
  assert.ok(h.urls.at(-1).url.endsWith('/state?name=music.sh'));
  assert.equal(h.urls.at(-1).headers['Cache-Control'],'no-cache');
  h.reply={ok:true,running:false,exit:0,event:{message:'哔哩哔哩登录成功。'}};
  await h.ext.extensionTick();
  assert.equal(h.$('extensionPhase').textContent,'已就绪');
});

test('repeat selectors release choices on edit or removal and reject legacy duplicates',async()=>{
  const h=fixture();
  h.schema.fields=[
    {name:'entries',type:'textarea',label:'MCP 扩展',default:'[]'},
    {name:'catalog',type:'select',label:'目录',dynamic:true,options:[]}
  ];
  h.schema.actions=[{id:'save',label:'保存',fields:['entries']}];
  h.schema.repeat_inputs=[{id:'entries',row_type:'skill',display_field:'script',maxRows:8}];
  h.schema.row_types=[{id:'skill',fields:[{name:'script',type:'text',label:'脚本',options_source:'catalog',required:true}]}];
  await h.ext.openExtension('example.sh');
  const input=h.ext.inputs.get('entries'), label=input.extensionLabel;
  const add=label.children[2].querySelector('button'), list=label.children[3];
  const selector=i=>list.children[i].querySelector('select');
  const options=i=>selector(i).children.map(option=>option.value);
  const refresh=(...values)=>h.ext.extensionRenderResult({running:false,exit:0,
    options:{catalog:values.map(value=>({value,label:value}))},event:{}});
  const choose=(i,value)=>{selector(i).value=value;selector(i).events.change();};
  const music='music.sh', home='home.sh', other='other.sh';
  refresh(music,home,other);
  add.events.click(); add.events.click();
  choose(0,music);
  assert.deepEqual(options(1),['',home,other]);
  choose(1,home);
  assert.deepEqual(options(0),[music,other]);
  choose(0,other);
  assert.deepEqual(options(1),[music,home]);
  refresh(home,other,music);
  assert.deepEqual(options(0),[other,music]);
  assert.equal(selector(0).value,other);
  list.children[0].querySelector('button').events.click();
  assert.deepEqual(options(0),[home,other,music]);
  input.value=JSON.stringify(['row_1','row_2'].map(id=>({id,fields:{script:home}})));
  input.extensionSync();
  assert.equal(selector(1).value,home);
  await h.ext.extensionExecute(h.schema.actions[0]);
  assert.equal(h.urls.filter(item=>item.body).length,0);
  assert.match(h.$('extensionMessage').textContent,/只能选择一次/);
  choose(1,music);
  assert.equal(input.extensionValidate(),true);
  await h.ext.extensionExecute(h.schema.actions[0]);
  const posted=h.urls.find(item=>item.body);
  assert.deepEqual(JSON.parse(posted.body.values.entries).map(row=>row.fields.script),[home,music]);
});

test('synthetic upload schedules greeting audio and the renderer exposes regeneration',async()=>{
  const {execFileSync}=require('node:child_process');
  const path=require('node:path');
  const root=path.resolve(__dirname,'../../runtime/model-adapter');
  const source="import sys,tempfile; from pathlib import Path; sys.path.insert(0,sys.argv[1]); import build_accounts; d=tempfile.TemporaryDirectory(); p=Path(d.name); build_accounts.build(p); sys.stdout.buffer.write((p/(sys.argv[2]+'_account.sh')).read_bytes())";
  for (const provider of ['chatgpt','grok']) {
    const script=execFileSync(process.env.PYTHON || 'python',['-c',source,root,provider],{encoding:'utf8'});
    let installed;
    const logs=[], scriptFile=new Element(), uploadButton=new Element();
    scriptFile.files=[{name:provider+'.sh',size:Buffer.byteLength(script),content:script}];
    const ctx={scriptFile,uploadButton,fileName:new Element(),uploadButtonText:new Element(),
      FormData:class {append(key,file){assert.equal(key,'file');this.file=file;}}, fetch:async(url,request)=>{assert.equal(url,'/api/apps?run=1');installed=request.body.file.content; return {status:200,json:async()=>({ok:true,name:provider+'.sh',size:500,data_free_kb:100,running:1,greeting_job:1})};},
      appendLog:s=>logs.push(s),formatBytes:String,formatSize:String,refreshStorage(){},consoleTick(){},setLogText(){},consoleOutput:new Element()};
    vm.createContext(ctx);
    vm.runInContext(html.slice(html.indexOf('  let pickedFile = null;'),html.indexOf('  /* ---------- 页面切换')),ctx);
    scriptFile.events.change(); await settle(); await settle();
    assert.equal(uploadButton.disabled,false);
    assert.ok(logs.some(s=>s.includes('部署成功')));
    assert.ok(logs.some(s=>s.includes('正在生成问候音频')));
    assert.equal(installed,script);
    const schema=JSON.parse(installed.split('# LX06-EXTENSION-BEGIN\n# ',2)[1].split('\n# LX06-EXTENSION-END',1)[0]);
    const h=fixture(); Object.assign(h.schema,schema);
    const greeting=schema.fields.find(f=>f.env==='MODEL_GREETING');
    assert.ok(greeting);
    h.reply={ok:true,running:false,exit:0,event:{values:{[greeting.name]:'你好，我准备好了。'},step:'configure'}};
    await h.ext.openExtension(provider+'.sh'); await settle(); await h.ext.extensionTick();
    const button=h.$('extensionActions').children.find(b=>b.extensionAction==='regenerate-greeting');
    assert.equal(button.textContent,'重新生成问候');
    assert.equal(button.hidden,false);
    await button.events.click();
    assert.equal(h.urls.filter(item=>item.body).at(-1).body.action,'regenerate-greeting');
  }
});

test('script sliders, segmented choices and switches share saved values and preserve drafts',async()=>{
  const h=fixture();h.schema.load='load';h.schema.actions[0].id='load';
  h.schema.fields.push({name:'gain',type:'number',label:'声音增益',widget:'slider',min:-12,max:12,step:.01,precision:2,center:0,unit:'dB',default:'0.00'});
  h.schema.fields[0].widget='segments';h.schema.fields[0].optionLabels=['自动','快速'];
  h.schema.fields[2].widget='switch';
  h.schema.conditions=[
    {id:'automatic',source:'settings.model',equals:'auto'},
    {id:'fast',source:'settings.model',equals:'fast'}
  ];
  h.schema.visibility=[
    {target:'fields.gain',conditions:['fast']},
    {target:'fields.on',conditions:['automatic']}
  ];
  h.reply={ok:true,running:false,exit:0,event:{values:{gain:'-2.75',model:'fast',on:'false'}}};
  await h.ext.openExtension('demo.sh');await settle();
  const gain=h.ext.inputs.get('gain'),mode=h.ext.inputs.get('model'),on=h.ext.inputs.get('on');
  const requests=h.urls.length;
  assert.equal(gain.extensionLabel.hidden,false);
  assert.equal(on.extensionLabel.hidden,true);
  assert.equal(gain.extensionRange.value,'-2.75');assert.equal(gain.step,'0.01');
  gain.extensionRange.value='3.25';gain.extensionRange.events.input();assert.equal(gain.value,'3.25');
  const preventDefault=()=>{};
  mode.extensionSegments[0].events.click({preventDefault});assert.equal(mode.value,'auto');
  assert.equal(gain.extensionLabel.hidden,true);
  assert.equal(on.extensionLabel.hidden,false);
  assert.equal(mode.extensionSegments[0]['aria-pressed'],'true');
  assert.equal(on.extensionToggle['aria-checked'],'false');on.extensionToggle.events.click({preventDefault});
  assert.equal(on.checked,true);assert.equal(on.extensionToggle['aria-checked'],'true');
  h.ext.extensionRenderResult({running:false,exit:0,event:{values:{gain:'-8.00',model:'fast',on:'false'}}});
  assert.equal(gain.value,'3.25');assert.equal(mode.value,'auto');assert.equal(on.checked,true);
  assert.equal(gain.extensionLabel.hidden,true);
  mode.extensionSegments[1].events.click({preventDefault});
  assert.equal(gain.extensionLabel.hidden,false);
  assert.equal(on.extensionLabel.hidden,true);
  assert.equal(h.urls.length,requests);
});
test('extension is before log, only declared scripts get a button',()=>{
  const block=html.slice(html.indexOf('if (a.extension === 1)'),html.indexOf('row.append(id, acts)'));
  assert.ok(block.indexOf('acts.append(xb)')<block.indexOf('acts.append(lb, b)'));
  assert.match(html,/id="extensionModal"[\s\S]*?class="password-dialog"/);
});
test('Xiaozhi end word is visible only when a pause is selected',async()=>{
  const h=fixture();
  h.schema.fields=[
    {name:'XZ_LISTEN_PAUSE_MS',type:'select',label:'预留换气时间',options:['0','1000','3000'],default:'0'},
    {name:'XZ_LISTEN_END_WORD',type:'text',label:'换气结束词',default:'发送'}
  ];
  h.schema.actions=[{id:'save',label:'保存',fields:['XZ_LISTEN_PAUSE_MS','XZ_LISTEN_END_WORD']}];
  h.schema.conditions=[{id:'pause-enabled',source:'settings.XZ_LISTEN_PAUSE_MS',notEquals:'0'}];
  h.schema.visibility=[{target:'fields.XZ_LISTEN_END_WORD',conditions:['pause-enabled']}];
  await h.ext.openExtension('xz_watch.sh');await settle();
  const pause=h.ext.inputs.get('XZ_LISTEN_PAUSE_MS'),word=h.ext.inputs.get('XZ_LISTEN_END_WORD');
  assert.equal(word.extensionLabel.hidden,true);
  assert.equal(word.value,'发送');
  for(const value of ['1000','3000','0']){
    pause.value=value;
    pause.events.change();
    assert.equal(word.extensionLabel.hidden,value==='0');
  }
  assert.equal(word.value,'发送');
});
test('generic settings conditions drive visibility without saving',async()=>{
  const h=fixture();
  h.schema.fields=[
    {name:'delivery',type:'select',label:'回执方式',options:['none','voice','text'],default:'none'},
    {name:'message',type:'text',label:'回执内容',default:''}
  ];
  h.schema.actions=[{id:'save',label:'保存',fields:['delivery','message']}];
  h.schema.conditions=[{id:'send-result',source:'settings.delivery',notEquals:'none'}];
  h.schema.visibility=[{target:'fields.message',conditions:['send-result']}];
  await h.ext.openExtension('work_order.sh');await settle();
  const delivery=h.ext.inputs.get('delivery'),message=h.ext.inputs.get('message');
  const requests=h.urls.length;
  for(const value of ['none','voice','text','none']){
    delivery.value=value;
    delivery.events.change();
    assert.equal(message.extensionLabel.hidden,value==='none');
  }
  assert.equal(h.urls.length,requests);
});
test('generic mode switches display only the declared branch settings',async()=>{
  const h=fixture();
  h.schema.fields=[
    {name:'interrupt_mode',type:'select',label:'打断方式',widget:'segments',options:['word','speech'],default:'word'},
    {name:'interrupt_phrase',type:'text',label:'打断词',default:'等等'},
    {name:'voice_threshold',type:'number',label:'音量门槛',default:'1000',min:0,max:8000},
    {name:'echo_control',type:'select',label:'回声保护',options:['0','1'],default:'0'}
  ];
  h.schema.actions=[{id:'save',label:'保存',fields:h.schema.fields.map(({name})=>name)}];
  h.schema.conditions=[
    {id:'word-only',source:'settings.interrupt_mode',equals:'word'},
    {id:'speech-only',source:'settings.interrupt_mode',equals:'speech'}
  ];
  h.schema.visibility=[
    {target:'fields.interrupt_phrase',conditions:['word-only']},
    {target:'fields.voice_threshold',conditions:['speech-only']},
    {target:'fields.echo_control',conditions:['speech-only']}
  ];
  await h.ext.openExtension('custom_voice.sh');await settle();
  const mode=h.ext.inputs.get('interrupt_mode');
  const word=h.ext.inputs.get('interrupt_phrase'), volume=h.ext.inputs.get('voice_threshold');
  const echo=h.ext.inputs.get('echo_control'), requests=h.urls.length;
  const preventDefault=()=>{};
  for(const index of [0,1,0]){
    mode.extensionSegments[index].events.click({preventDefault});
    assert.equal(word.extensionLabel.hidden,index===1);
    assert.equal(volume.extensionLabel.hidden,index===0);
    assert.equal(echo.extensionLabel.hidden,index===0);
  }
  assert.equal(h.urls.length,requests);
});
test('modal builds controls and sends only fields declared for selected action',async()=>{
  const h=fixture();await h.ext.openExtension('demo.sh',new Element());await settle();
  assert.equal(h.ext.inputs.get('model').value,'fast');
  h.ext.inputs.get('key').value='private';
  await h.ext.extensionExecute(h.schema.actions[1]);await settle();
  const body=h.urls.find(x=>x.body).body;
  assert.deepEqual(JSON.parse(JSON.stringify(body)),{name:'demo.sh',action:'save',values:{model:'fast',key:'private',on:'true'}});
  assert.equal(h.ext.inputs.get('key').value,'');
  await h.ext.extensionExecute(h.schema.actions[0]);await settle();
  assert.equal(Object.keys(h.urls.filter(x=>x.body).at(-1).body.values).length,0);
});
test('script-owned steps hide unrelated controls, wait for full load, and transition after login',async()=>{
  const h=fixture();
  h.schema.load='load';h.schema.actions.push({id:'load',label:'读取',fields:[]});
  h.schema.flow={initial:'login',steps:[
    {id:'login',title:'登录',fields:['key'],actions:['login']},
    {id:'configure',title:'设置',fields:['model','on'],actions:['save']}]};
  h.reply={ok:true,running:false,exit:0,event:{}};
  await h.ext.openExtension('flow.sh');await settle();
  assert.equal(h.$('extensionForm').hidden,true);
  h.reply={ok:true,running:false,exit:0,event:{step:'login',values:{model:'fast',on:'true'}}};
  await h.ext.extensionTick();
  assert.equal(h.$('extensionForm').hidden,false);
  assert.equal(h.ext.inputs.get('model').extensionLabel.hidden,true);
  assert.equal(h.ext.inputs.get('key').extensionLabel.hidden,false);
  h.ext.extensionRenderResult({running:false,exit:0,event:{step:'configure',message:'已登录'}});
  assert.equal(h.ext.inputs.get('model').extensionLabel.hidden,false);
  assert.equal(h.ext.inputs.get('key').extensionLabel.hidden,true);
  assert.equal(h.$('extensionActions').children.find(b=>b.extensionAction==='login').hidden,true);
});
test('failed workflow load exposes retry, and closing cancels step watches',async()=>{
  const h=fixture();h.schema.load='login';
  h.schema.flow={initial:'wait',steps:[{id:'wait',title:'配对',fields:[],actions:['login'],watch:'login',interval:8}]};
  h.reply={ok:true,running:false,exit:1,event:{message:'network'}};
  await h.ext.openExtension('flow.sh');await settle();await h.ext.extensionTick();
  assert.equal(h.$('extensionRetry').hidden,false);
  assert.equal(h.$('extensionLoading').hidden,true);
  h.reply={ok:true,running:false,exit:0,event:{step:'wait',values:{model:'fast',on:'true'}}};
  await h.ext.extensionTick();assert.ok(h.tasks.size);
  h.ext.closeExtension();assert.equal(h.tasks.size,0);
});
test('outputs are inert text; links reject javascript and credentials',()=>{
  const h=fixture();
  for(const link of ['javascript:alert(1)','https://name:secret@example.com','http://example.com']) {
    h.ext.extensionRenderResult({event:{message:'<img onerror=x>',link,code:'ABC'},running:true});
    assert.equal(h.$('extensionLink').hidden,true);
    assert.equal(h.$('extensionMessage').textContent,'<img onerror=x>');
  }
  h.ext.extensionRenderResult({running:true,event:{link:'https://auth.example.com/'}});
  assert.equal(h.$('extensionLink').hidden,false);
});
test('authorization link is prominent and usable while other actions are locked',async()=>{
  const h=fixture();h.reply={ok:true,running:true,event:{message:'等待授权',link:'https://auth.example.com/login'}};
  await h.ext.openExtension('demo.sh');await settle();
  assert.ok(h.$('extensionActions').children.every(b=>b.disabled));
  assert.equal(h.$('extensionLink').hidden,false);assert.equal(h.$('extensionLink').href,'https://auth.example.com/login');
  assert.equal(h.$('extensionPhase').textContent,'等待授权');
  assert.ok(html.indexOf('id="extensionLink"')<html.indexOf('id="extensionFields"'));
  h.reply={ok:true,running:false,exit:124,event:{link:'https://auth.example.com/expired'}};
  await h.ext.extensionTick();assert.equal(h.$('extensionLink').hidden,true);
  assert.ok(h.$('extensionActions').children.every(b=>!b.disabled));
});
test('failed status fetch unlocks actions and manual refresh recovers',async()=>{
  const h=fixture();h.reply={ok:false,error:'network'};
  await h.ext.openExtension('demo.sh');await settle();
  assert.ok(h.$('extensionActions').children.every(b=>!b.disabled));
  h.reply={ok:true,running:true,event:{link:'https://auth.example.com/login'}};
  await h.ext.extensionTick();assert.equal(h.$('extensionLink').hidden,false);
  assert.equal(h.tasks.size,1);
});
test('active scan recovers from a failed status fetch and can be dismissed immediately',async()=>{
  const h=fixture();
  h.reply={ok:true,running:true,event:{message:'等待扫码'}};
  await h.ext.openExtension('music.sh'); await settle();
  h.reply={ok:false,error:'network'};
  await h.ext.extensionTick();
  assert.equal(h.tasks.size,1);
  assert.ok(h.$('extensionActions').children.every(b=>b.disabled));
  h.reply={ok:true,running:true,event:{message:'手机已确认'}};
  await h.ext.extensionTick();
  assert.equal(h.$('extensionMessage').textContent,'手机已确认');
  h.$('extensionClose').events.click();
  assert.equal(h.$('extensionModal').hidden,true);
  assert.equal(h.tasks.size,0);
});
test('authorization codes have copy while waiting; live script policy refreshes and completion clears code',async()=>{
  const h=fixture();
  h.reply={ok:true,copy_codes:1,running:true,event:{link:'https://auth.example.com',code:'001234'}};
  await h.ext.openExtension('grok_account.sh');await settle();
  assert.equal(h.$('extensionCode').textContent,'验证码：001234');
  assert.equal(h.$('extensionCode').children.length,1);
  const copy = h.$('extensionCode').children[0];
  copy.textContent='已复制';
  await h.ext.extensionTick();
  assert.equal(h.$('extensionCode').children[0],copy);
  assert.equal(copy.textContent,'已复制');
  assert.ok(!h.$('extensionCode').children[0].disabled);
  assert.ok(h.$('extensionActions').children.every(b=>b.disabled));
  h.reply.copy_codes=0;await h.ext.extensionTick();
  assert.equal(h.$('extensionCode').children.length,0);
  h.reply={ok:true,copy_codes:1,running:false,exit:0,event:{message:'已绑定'}};
  await h.ext.extensionTick();assert.equal(h.$('extensionCode').hidden,true);
  assert.equal(h.$('extensionCode').children.length,0);
});
test('polling only while running and closing clears secrets',async()=>{
  const h=fixture();h.reply={ok:true,running:true,event:{message:'等待登录'}};
  await h.ext.openExtension('demo.sh');await settle();assert.equal(h.tasks.size,1);
  h.ext.inputs.get('key').value='private';h.ext.closeExtension();
  assert.equal(h.tasks.size,0);assert.equal(h.ext.inputs.size,0);
  assert.equal(h.$('extensionFields').children.length,0);
});
test('late schema and status cannot repopulate a closed modal',async()=>{
  const h=fixture();let resolve;
  h.api=()=>new Promise(r=>resolve=r);
  const pending=h.ext.openExtension('old.sh');h.ext.closeExtension();
  resolve({ok:true,schema:h.schema});await pending;
  assert.equal(h.ext.inputs.size,0);assert.equal(h.$('extensionModal').hidden,true);
});

test('settings auto-load, neutral buttons, no stale or password readback and draft preservation',async()=>{
  const h=fixture();h.schema.load='load';h.schema.actions[0].id='load';
  h.reply={ok:true,running:false,exit:0,event:{values:{model:'auto',key:'never-render'}}};
  await h.ext.openExtension('settings.sh');await settle();
  assert.equal(h.urls.find(x=>x.body).body.action,'load');
  assert.equal(h.ext.inputs.get('model').value,'auto');
  assert.equal(h.ext.inputs.get('key').value,'');
  assert.ok(h.$('extensionActions').children.every(b=>{
    const classes=b.className.split(/\s+/);
    return classes.includes('dialog-button') && classes.includes('dialog-button-secondary') &&
      !classes.includes('dialog-button-primary');
  }));
  h.ext.inputs.get('model').value='fast';h.ext.inputs.get('model').events.input();
  await h.ext.extensionTick();assert.equal(h.ext.inputs.get('model').value,'fast');
  h.reply={ok:true,running:true,event:{message:'loading'}};
  await h.ext.extensionExecute(h.schema.actions[0]);await settle();
  h.ext.inputs.get('model').value='fast';h.ext.inputs.get('model').events.input();
  h.reply={ok:true,running:false,exit:0,event:{values:{model:'auto'}}};
  await h.ext.extensionTick();assert.equal(h.ext.inputs.get('model').value,'fast');
});

test('failed initial read cannot save defaults over existing settings',async()=>{
  const h=fixture();h.schema.load='load';h.schema.actions[0].id='load';
  h.reply={ok:true,running:false,exit:2,event:{message:'read failed'}};
  await h.ext.openExtension('settings.sh');await settle();
  assert.equal(h.$('extensionActions').children[0].disabled,false);
  assert.equal(h.$('extensionActions').children[1].disabled,true);
});

test('UTF-8 field bounds stop an oversized request before submission',async()=>{
  const h=fixture();h.schema.fields[1].maxBytes=5;
  await h.ext.openExtension('limits.sh');await settle();
  h.ext.inputs.get('key').value='汉字';
  await h.ext.extensionExecute(h.schema.actions[1]);
  assert.equal(h.urls.filter(x=>x.body).length,0);
  assert.match(h.$('extensionMessage').textContent,/最多 5 字节/);
});

function dynamicFixture() {
  const h=fixture();
  h.schema.fields[0]={name:'model',type:'select',dynamic:true,label:'模型',options:['seed'],default:'old-model'};
  return h;
}
const modelOptions=h=>h.ext.inputs.get('model').children;

test('unverified account interruption is read-only and mode-bearing actions cannot submit',async()=>{
  const h=fixture();
  h.schema.fields[0]={name:'MODEL_BARGE_ANY',type:'select',label:'打断方式',options:['0','1'],widget:'segments',optionLabels:['打断词','人声']};
  h.schema.actions[1].fields=['MODEL_BARGE_ANY','key','on'];
  h.reply={ok:true,running:false,exit:0,event:{values:{MODEL_BARGE_ANY:'1'}}};
  await h.ext.openExtension('static.sh');await settle();
  const field=h.ext.inputs.get('MODEL_BARGE_ANY');
  assert.equal(field.extensionLabel.textContent,'打断方式：未验证');
  assert.equal(field.extensionSegments,undefined);
  assert.equal(h.$('extensionActions').children[1].disabled,true);
  await h.ext.extensionExecute(h.schema.actions[1]);
  assert.equal(h.urls.filter(x=>x.body).length,0);
});

test('declared mode env alias is read-only and cannot submit',async()=>{
  const h=fixture();
  h.schema.fields[0]={name:'mode_alias',env:'MODEL_BARGE_ANY',type:'select',label:'打断方式',options:['0','1']};
  h.schema.actions[1].fields=['mode_alias','key','on'];
  await h.ext.openExtension('static.sh');await settle();
  assert.equal(h.ext.inputs.get('mode_alias').extensionLabel.textContent,'打断方式：未验证');
  assert.equal(h.$('extensionActions').children[1].disabled,true);
  await h.ext.extensionExecute(h.schema.actions[1]);
  assert.equal(h.urls.filter(x=>x.body).length,0);
});

test('loaded unverified mode stays unknown while independent actions remain usable',async()=>{
  const h=fixture(); h.schema.load='load'; h.schema.actions[0].id='load';
  h.schema.fields[0]={name:'MODEL_BARGE_ANY',type:'select',label:'打断方式',options:['0','1'],default:'1'};
  h.schema.actions[1].fields=['MODEL_BARGE_ANY','key'];
  h.schema.actions.push({id:'independent',label:'独立操作',fields:[]});
  h.reply={ok:true,running:false,exit:0,event:{values:{MODEL_BARGE_ANY:'0'}}};
  await h.ext.openExtension('synthetic.sh');await settle();
  assert.equal(h.ext.inputs.get('MODEL_BARGE_ANY').extensionLabel.textContent,'打断方式：未验证');
  assert.equal(h.$('extensionActions').children[1].disabled,true);
  assert.equal(h.$('extensionActions').children[2].disabled,false);
  await h.ext.extensionExecute(h.schema.actions[2]);await settle();
  assert.equal(h.urls.filter(x=>x.body).at(-1).body.action,'independent');
});

test('dynamic model catalogue supports 64 labels and 12 neutral actions without replacing a saved old ID',async()=>{
  const h=dynamicFixture();h.schema.load='load';h.schema.actions[0].id='load';
  for(let i=2;i<12;i++)h.schema.actions.push({id:'action'+i,label:'操作'+i,fields:[]});
  const options=Array.from({length:64},(_,i)=>({value:'model-'+i,label:'模型 '+i}));
  h.reply={ok:true,running:false,exit:0,options:{model:options},values:{model:'retired-user-model'},event:{message:'模型目录已加载'}};
  await h.ext.openExtension('models.sh');await settle();
  const select=h.ext.inputs.get('model');assert.equal(select.tagName,'select');
  assert.equal(select.value,'retired-user-model');
  assert.equal(modelOptions(h).filter(o=>o.value.startsWith('model-')).length,64);
  assert.equal(modelOptions(h).find(o=>o.value==='model-63').textContent,'模型 63');
  assert.ok(modelOptions(h).some(o=>o.value==='seed'));
  assert.ok(modelOptions(h).some(o=>o.value==='retired-user-model'));
  assert.equal(h.$('extensionActions').children.length,12);
  assert.ok(h.$('extensionActions').children.every(b=>b.className.includes('dialog-button-secondary')));
  await h.ext.extensionExecute(h.schema.actions[1]);await settle();
  assert.equal(h.urls.filter(x=>x.body).at(-1).body.values.model,'retired-user-model');
});

test('dynamic options never select the first model or permit a hand-entered ID',async()=>{
  const h=dynamicFixture();delete h.schema.fields[0].default;h.schema.fields[0].options=[];
  h.reply={ok:true,running:false,exit:0,options:{model:[{value:'available',label:'可用模型'}]},event:{}};
  await h.ext.openExtension('models.sh');await settle();
  const select=h.ext.inputs.get('model');assert.equal(select.value,'');
  assert.equal(modelOptions(h)[0].textContent,'请选择模型');
  await h.ext.extensionExecute(h.schema.actions[1]);assert.equal(h.urls.filter(x=>x.body).length,0);
  assert.match(h.$('extensionMessage').textContent,/请先选择模型/);
  select.value='invented';assert.equal(select.value,'');
  await h.ext.extensionExecute(h.schema.actions[1]);assert.equal(h.urls.filter(x=>x.body).length,0);
  select.value='available';select.events.change();
  await h.ext.extensionExecute(h.schema.actions[1]);await settle();
  assert.equal(h.urls.find(x=>x.body).body.values.model,'available');
});

test('multi-line load uses committed values when its final event contains only model options',async()=>{
  const h=dynamicFixture();h.schema.load='load';h.schema.actions[0].id='load';
  h.reply={ok:true,running:false,exit:0,values:{model:'saved-id',key:'secret-never-readback'},
    options:{model:[{value:'new-id',label:'新模型'}]},event:{message:'模型已获取',options:{model:[{value:'new-id',label:'新模型'}]}}};
  await h.ext.openExtension('models.sh');await settle();
  assert.equal(h.ext.inputs.get('model').value,'saved-id');
  assert.equal(h.ext.inputs.get('key').value,'');
  assert.equal(h.$('extensionActions').children[1].disabled,false);
  assert.ok(modelOptions(h).some(o=>o.value==='new-id'));
});

test('in-flight catalogue updates preserve drafts and ignore unfinished event options',async()=>{
  const h=dynamicFixture();h.schema.load='load';h.schema.actions[0].id='load';
  const old=[{value:'draft-id',label:'草稿模型'}];
  h.reply={ok:true,running:false,exit:0,options:{model:old},event:{values:{model:'old-model'}}};
  await h.ext.openExtension('models.sh');await settle();
  h.reply={ok:true,running:true,options:{model:old},event:{options:{model:[{value:'not-committed',label:'尚未完成'}]}}};
  await h.ext.extensionExecute(h.schema.actions[0]);await settle();
  const select=h.ext.inputs.get('model');select.value='draft-id';select.events.input();
  assert.ok(!modelOptions(h).some(o=>o.value==='not-committed'));
  const retained=modelOptions(h).find(o=>o.value==='draft-id');
  await h.ext.extensionTick();assert.equal(modelOptions(h).find(o=>o.value==='draft-id'),retained);
  h.reply={ok:true,running:false,exit:0,options:{model:[{value:'new-first',label:'新目录首项'}]},
    values:{model:'old-model'},event:{message:'目录已更新'}};
  await h.ext.extensionTick();
  assert.equal(select.value,'draft-id');
  assert.ok(modelOptions(h).some(o=>o.value==='new-first'));
  assert.ok(modelOptions(h).some(o=>o.value==='draft-id'));
  assert.equal(h.$('extensionActions').children[1].disabled,false);
});

test('empty catalogue keeps seeds and current model while failed refresh changes neither',async()=>{
  const h=dynamicFixture();h.reply={ok:true,running:false,exit:0,event:{options:{model:[{value:'old-model',label:'旧模型'}]}}};
  await h.ext.openExtension('models.sh');await settle();
  h.reply={ok:true,running:false,exit:1,values:{model:'bad'},event:{options:{model:[{value:'bad',label:'失败结果'}]}}};
  await h.ext.extensionTick();assert.equal(h.ext.inputs.get('model').value,'old-model');
  assert.ok(!modelOptions(h).some(o=>o.value==='bad'));
  const before=modelOptions(h);
  h.reply={ok:false,error:'连接失败',options:{model:[{value:'bad',label:'错误目录'}]}};
  await h.ext.extensionTick();assert.equal(modelOptions(h),before);
  h.reply={ok:true,running:false,exit:0,event:{options:{model:[]}}};
  await h.ext.extensionTick();
  assert.equal(h.ext.inputs.get('model').value,'old-model');
  assert.deepEqual(modelOptions(h).map(o=>o.value),['seed','old-model']);
});

test('malformed catalogues are rejected atomically and model labels remain inert text',async()=>{
  const h=dynamicFixture();
  h.reply={ok:true,running:false,exit:0,options:{model:[{value:'literal-id',label:'<img src=x onerror=alert(1)>'}]},event:{}};
  await h.ext.openExtension('models.sh');await settle();
  assert.equal(modelOptions(h).find(o=>o.value==='literal-id').textContent,'<img src=x onerror=alert(1)>');
  const before=modelOptions(h);
  const good={value:'other',label:'另一个模型'};
  const invalid=[
    {model:Array.from({length:65},(_,i)=>({value:String(i),label:String(i)}))},
    {model:[good,good]}, {model:[{value:'x',label:'汉'.repeat(54)}]},
    {model:[{value:'x\nheader',label:'错误'}]}, {model:[{...good,html:'<b>'}]},
    {model:[good],on:[]}, {model:['legacy-string']},
  ];
  for(const options of invalid) {
    h.reply={ok:true,running:false,exit:0,options,event:{}};await h.ext.extensionTick();
    assert.equal(modelOptions(h),before);
    assert.equal(h.ext.inputs.get('model').value,'old-model');
  }
});

test('partial catalogues enforce each field byte limit and the merged 64-model bound',async()=>{
  const h=dynamicFixture();h.schema.fields[0].maxBytes=5;
  h.schema.fields.push({name:'other',type:'select',dynamic:true,label:'另一模型',options:[]});
  const full=Array.from({length:64},(_,i)=>({value:String(i),label:'模型 '+i}));
  h.reply={ok:true,running:false,exit:0,options:{model:full},event:{}};
  await h.ext.openExtension('partial.sh');await settle();
  const before=modelOptions(h);
  h.reply={ok:true,running:false,exit:0,event:{options:{model:[{value:'汉字',label:'超出字段限制'}]}}};
  await h.ext.extensionTick();assert.equal(modelOptions(h),before);
  h.reply={ok:true,running:false,exit:0,event:{options:{other:[{value:'new',label:'第65项'}]}}};
  await h.ext.extensionTick();assert.equal(h.ext.inputs.get('other').children.length,1);
  assert.equal(h.ext.inputs.get('other').value,'');
  h.reply={ok:true,running:false,exit:0,event:{options:{model:[],other:[{value:'new',label:'现在可添加'}]}}};
  await h.ext.extensionTick();
  assert.equal(h.ext.inputs.get('other').children.find(o=>o.value==='new').textContent,'现在可添加');
});

test('closing a model dialog clears its catalogue and late state cannot leak into another script',async()=>{
  const h=dynamicFixture();h.reply={ok:true,running:false,exit:0,options:{model:[{value:'account-a',label:'账户 A'}]},event:{}};
  await h.ext.openExtension('a.sh');await settle();
  const api=h.api;let resolve;
  h.api=()=>new Promise(r=>resolve=r);
  const pending=h.ext.extensionTick();h.ext.closeExtension();
  resolve({ok:true,running:false,exit:0,options:{model:[{value:'late-a',label:'晚到的 A'}]},event:{}});await pending;
  h.api=api;h.schema.fields[0].default='account-b';h.reply={ok:true,running:false,exit:0,options:{},event:{}};
  await h.ext.openExtension('b.sh');await settle();
  assert.equal(h.ext.inputs.get('model').value,'account-b');
  assert.ok(!modelOptions(h).some(o=>['account-a','late-a'].includes(o.value)));
});
function uninstallFixture() {
  const pending=[],logs=[],tasks=[];
  const ctx={Map,Date,Promise,pending,logs,tasks,window:{confirm:()=>true},consoleTarget:{textContent:'demo.sh'},
    wwLoad:()=>logs.push('wake-refresh'),appendLog:t=>logs.push(t),stopConsolePoll:()=>logs.push('stop-log'),refreshStorage:()=>logs.push('refresh'),
    poller:{after:f=>{tasks.push(f);return tasks.length;}},api:()=>new Promise(r=>pending.push(r))};
  vm.createContext(ctx);
  const code=html.slice(html.indexOf('  const uninstallJobs ='),html.indexOf('  /* ---------- init 开机'));
  vm.runInContext(code+'\nglobalThis.remove={uninstallScript,uninstallStep,jobs:uninstallJobs};',ctx);
  return ctx;
}
test('pending uninstall uses shared scheduler and suppresses duplicate clicks',async()=>{
  const h=uninstallFixture();h.remove.uninstallScript('demo.sh');h.remove.uninstallScript('demo.sh');
  assert.equal(h.pending.length,1);h.pending.shift()({ok:true,pending:true});await settle();
  assert.equal(h.tasks.length,1);assert.equal(h.remove.jobs.size,1);assert.ok(!h.logs.includes('refresh'));
  h.tasks.shift()();h.pending.shift()({ok:true});await settle();
  assert.equal(h.remove.jobs.size,0);assert.ok(h.logs.includes('refresh'));
  assert.ok(!h.logs.includes('stop-log')); // Keep following the other scripts.
});
test('uninstall stops at deadline and ignores an in-flight result after logout',async()=>{
  const h=uninstallFixture();h.remove.jobs.set('demo.sh',null);h.remove.uninstallStep('demo.sh',Date.now()-61000);
  h.pending.shift()({ok:true,pending:true});await settle();assert.equal(h.tasks.length,0);assert.equal(h.remove.jobs.size,0);
  h.remove.uninstallScript('demo.sh');h.remove.jobs.clear();h.pending.shift()({ok:true,pending:true});await settle();
  assert.equal(h.tasks.length,0);
});

test('music control words and their own dialog switch share one outline',async()=>{
  const h=fixture();
  const keys=['next','previous','stop','single','cancel_single'];
  const words=['next_words','previous_words','stop_words','single_words','cancel_single_words'];
  const labels=['下一首歌切换词','上一首歌切换词','结束播放音乐词','单曲循环词','结束单曲循环词'];
  h.schema.fields=[{name:'official_music',label:'小爱点歌',type:'checkbox',widget:'switch',default:'true'},
    ...keys.flatMap((key,i)=>[
      {name:words[i],label:labels[i],type:'text',default:'^测试'+i+'$'},
      {name:'end_dialog_'+key,label:'命令后结束小智对话',type:'checkbox',widget:'switch',default:String(key!=='stop')}
    ])];
  h.schema.actions=[{id:'save',label:'保存',fields:h.schema.fields.map(f=>f.name)}];
  const saved=Object.fromEntries(h.schema.fields.map(f=>[f.name,f.default]));
  h.reply={ok:true,running:false,exit:0,event:{values:saved}};
  await h.ext.openExtension('online_music_mcp.sh'); await settle();
  const pairs=h.$('extensionFields').querySelectorAll('.extension-music-command');
  assert.equal(pairs.length,5);
  for(const [i,key] of keys.entries()){
    const field='end_dialog_'+key;
    const input=h.ext.inputs.get(field), rule=h.ext.inputs.get(words[i]);
    assert.equal(pairs[i].tagName,'fieldset');
    assert.equal(pairs[i]['aria-label'],rule.extensionLabel.children[0].textContent);
    assert.deepEqual(pairs[i].children,[rule.extensionLabel,input.extensionLabel]);
    assert.equal(pairs[i].hidden,false);
    assert.match(input.extensionLabel.className,/extension-switch-only/);
    assert.deepEqual(input.extensionToggle.children.map(n=>n.className),['extension-switch-track']);
    assert.equal(input.extensionLabel.children[0].textContent,'命令后结束小智对话');
    assert.equal(input.extensionToggle['aria-checked'],saved[field]);
    input.extensionToggle.events.click({preventDefault(){}});
    assert.equal(input.extensionToggle['aria-checked'],String(saved[field]!=='true'));
  }
  assert.match(h.ext.inputs.get('official_music').extensionLabel.className,/extension-switch-only/);
  const save=h.schema.actions.find(action=>action.id==='save');
  await h.ext.extensionExecute(save);
  const values=h.urls.find(call=>call.body?.action==='save').body.values;
  for(const [i,key] of keys.entries()){
    assert.equal(values['end_dialog_'+key],String(saved['end_dialog_'+key]!=='true'));
    assert.equal(values[words[i]],saved[words[i]]);
  }
  h.ext.closeExtension();
});
