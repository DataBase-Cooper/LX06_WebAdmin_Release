// Execute the shipped action handler with synthetic DOM and transport only.
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const html = fs.readFileSync(path.join(__dirname, '../hooks/webd/index.html'), 'utf8');
const handler = html.slice(html.indexOf('  const extensionExecute = async'), html.indexOf('  const openExtension = async'));
assert.ok(handler.includes('extensionExecute'));
async function submit(value, format, maxBytes) {
  const input = {value, type:'text', reportValidity:()=>true, focus(){this.focused=true;}};
  const nodes = {extensionMessage:{},extensionLink:{},extensionCode:{},extensionResult:{}};
  const calls = [];
  const context = {TextEncoder, input, nodes, calls, value, format, maxBytes};
  vm.createContext(context);
  await vm.runInContext(`
    let extensionName='synthetic.sh', extensionSubmitting=false, extensionRequest=null;
    let extensionGeneration=0, extensionAction, extensionLoadFailed=false, extensionExpectValues=false;
    const extensionDirty=new Set(), extensionInputs=new Map([['words', input]]);
    const extensionSchema={fields:[{name:'words',label:'测试词',type:'text',format,maxBytes}]};
    const $=name=>nodes[name], extensionUnverifiedMode=()=>false;
    const extensionStopPoll=()=>{}, extensionBusy=()=>{}, extensionStatus=()=>{}, extensionTick=()=>{};
    const api=async (url,body)=>{calls.push({url,body});return {ok:true}};
    ${handler}
    extensionExecute({id:'save',fields:['words']});`, context);
  return {calls, message:nodes.extensionMessage.textContent, focused:input.focused, input};
}
const ascii = n => { const count=Math.ceil((n+1)/110), chars=n-count+1, base=Math.floor(chars/count), extra=chars%count; return Array.from({length:count},(_,i)=>'a'.repeat(base+(i<extra?1:0))).join(','); };

test('word lists over the server total byte limit are explained before submission', async()=>{
  const result=await submit(ascii(769),'words');
  assert.equal(result.calls.length,0);
  assert.match(result.message,/测试词.*768.*字节/);
  assert.equal(result.focused,true);
  assert.equal(result.input.value,ascii(769));
});
test('boundary and multibyte counts follow UTF-8 bytes, including separators', async()=>{
  const legacy=ascii(512);
  const retained=await submit(legacy,'words');
  assert.equal(retained.calls.length,1);
  assert.equal(retained.calls[0].body.values.words,legacy);
  assert.equal((await submit(ascii(768),'words')).calls.length,1);
  const unicodeBoundary=[...Array(6).fill('汉'.repeat(36)), '汉'.repeat(34)].join('，');
  assert.equal(Buffer.byteLength(unicodeBoundary),768);
  assert.equal((await submit(unicodeBoundary,'aliases')).calls.length,1);
  const unicode=Array(7).fill('汉'.repeat(36)).join('，'); // 774 bytes
  assert.ok(Buffer.byteLength(unicode)>768);
  assert.equal((await submit(unicode,'aliases')).calls.length,0);
  assert.equal((await submit(ascii(769),'text')).calls.length,1);
  assert.match((await submit('x'.repeat(101),'words',100)).message,/100/);
});
