
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const {test} = require("node:test");
const vm = require("node:vm");

const file = process.argv[2] || path.join(__dirname, "../hooks/webd/index.html");
const html = fs.readFileSync(file, "utf8");
function slice(start,end) {
  const first = html.indexOf("  const " + start);
  const last = html.indexOf("  const " + end, first + 1);
  assert.ok(first !== -1 && last > first, start);
  return html.slice(first,last);
}
const optionStart = html.indexOf("  const wwOptions");
const optionEnd = html.indexOf("\n  };", optionStart);
assert.ok(optionStart >= 0 && optionEnd > optionStart);
const source = html.slice(optionStart, optionEnd + "\n  };".length) + "\n" + slice("wwPaintBinding","wwSchedule") +
  slice("wwLoad",html.includes("  const wwAdvancedVisible") ? "wwAdvancedVisible" : "showAdminPage");

function fixture() {
  const reads = [], writes = [], messages = [];
  const meta = {}, selector = {disabled:false, dataset:{}, values:[], value:"",
    replaceChildren(...options) {this.values=options.map(option=>option.value);},
    addEventListener(event,callback) {assert.equal(event,"change"); this.choose=callback;}
  };
  const button = {dataset:{}, addEventListener(event,callback) {assert.equal(event,"click"); this.open=callback;}};
  const dialog = {showModal() {this.open=true;}};
  const wake = (bind = "")=>({ok:true,openwakeword:true,official:1,official_bind:bind,ready:true,
    bindable:["xz_watch.sh","doubao_watch.sh"],scripts:["xz_watch.sh","doubao_watch.sh","local_only.sh"]});
  const ctx=vm.createContext({
    wwBindButton:button,wwBindSel:selector,wwBindDialog:dialog,wwData:null,wwLoadingPromise:null,
    document:{hidden:false},adminPage:{hidden:false},owwSaving:false,
    wwPaintOfficial(){},wwSchedule(){},wwStopPoll(){},owwRender(){},cancelRead(){},
    $:()=>meta,Option:class {constructor(label,value) {this.label=label;this.value=value;}},
    confirm:()=>true,wwFeedback:(id,text)=>messages.push(text),
    api:(route,body)=>new Promise(resolve=>{
      if (route==="/api/wakeword") reads.push(resolve);
      else {
        assert.equal(route,"/api/wakeword/official-bind");
        writes.push({body,resolve});
      }
    })
  });
  vm.runInContext(source,ctx);
  return {meta,selector,button,dialog,reads,writes,messages,wake,
    load:()=>vm.runInContext("wwLoad()",ctx)};
}

test("the official dialog consumes the loaded bindable list and displays saved routes", async()=>{
  const h=fixture();
  h.button.open();
  assert.equal(h.dialog.open,true);
  assert.equal(h.reads.length,1);
  h.reads[0](h.wake());
  await h.load();
  assert.deepEqual(h.selector.values,["","xz_watch.sh","doubao_watch.sh"]);
  assert.equal(h.meta.textContent,"连接官方");
  h.selector.value="xz_watch.sh";
  const change=h.selector.choose();
  assert.equal(h.writes[0].body.script,"xz_watch.sh");
  assert.equal(h.writes[0].body.confirm,"1");
  h.writes[0].resolve({ok:true});
  await change;
  assert.equal(h.meta.textContent,"xz_watch.sh");
  h.reads[1](h.wake("xz_watch.sh"));
  await h.load();
  assert.equal(h.selector.value,"xz_watch.sh");
  h.selector.value="";
  const remove=h.selector.choose();
  assert.equal(h.writes[1].body.script,"");
  h.writes[1].resolve({ok:true});
  await remove;
  h.reads[2](h.wake());
  await h.load();
  assert.equal(h.meta.textContent,"连接官方");
});

test("a delayed poll cannot overwrite a completed binding save", async()=>{
  const h=fixture();
  const first=h.load();
  h.reads[0](h.wake());
  await first;
  const stale=h.load();
  h.selector.value="doubao_watch.sh";
  const change=h.selector.choose();
  h.writes[0].resolve({ok:true});
  await change;
  h.reads[1](h.wake());
  await stale;
  assert.equal(h.meta.textContent,"doubao_watch.sh");
  h.reads[2](h.wake("doubao_watch.sh"));
  await h.load();
  assert.equal(h.selector.value,"doubao_watch.sh");
});
