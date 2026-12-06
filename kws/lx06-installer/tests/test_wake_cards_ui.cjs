// Runs the normal wake-page handlers with a local DOM and HTTP substitute.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const { test } = require("node:test");

const html = fs.readFileSync(path.join(__dirname, "../hooks/webd/index.html"), "utf8");
const start = html.indexOf('  const wwList = $("wwList")');
const end = html.indexOf("  /* P0.5 wake-crosstalk BEGIN */", start);
assert.ok(start >= 0 && end > start);

class Element {
  constructor() {
    this.dataset = {};
    this.events = new Map();
    this.attributes = new Map();
    this.children = new Map();
    this.nodes = [];
    this.classList = {toggle() {}};
    this.value = "";
    this.open = false;
    this.hidden = false;
  }
  addEventListener(type, fn) { this.events.set(type, fn); }
  setAttribute(key, value) { this.attributes.set(key, value); }
  querySelector(selector) {
    if (!this.children.has(selector)) this.children.set(selector, new Element());
    return this.children.get(selector);
  }
  querySelectorAll() { return []; }
  append(...nodes) { this.nodes.push(...nodes); }
  replaceChildren(...nodes) { this.nodes = [...nodes]; this.options = nodes; }
  pause() {}
  load() {}
  play() { return Promise.resolve(); }
  removeAttribute(key) { this.attributes.delete(key); }
  showModal() { this.open = true; }
  close() { this.open = false; }
  emit(type, target = this) { return this.events.get(type)({target}); }
}

test("every anti-noise word has its own near switch and disabled-first route", async () => {
  assert.match(html, /<span class="panel-kicker">本地唤醒词<\/span><h2 id="owwTitle">唤醒词管理<\/h2>/);
  const ids = new Map();
  const $ = id => {
    if (!ids.has(id)) ids.set(id, new Element());
    return ids.get(id);
  };
  const data = {
    ok: true, openwakeword: true, scripts: ["voice.sh"],
    words: [
      ["nihao_xiaozhi", "你好小智", "script:voice.sh"],
      ["nihao_guanjia", "你好管家", "disabled"],
      ["hey_jarvis", "Hey Jarvis", "official"],
      ["hey_mycroft", "Hey Mycroft", "disabled"],
      ["hey_grok", "Hey Grok", "disabled"],
    ].map(([id, label, target]) => ({id, label, target, threshold: 46, near: true})),
  };
  const updates = [], cancelled = [], feedback = [];
  let reject = false;
  const api = async (route, change) => {
    assert.equal(route, "/api/wakeword/openwakeword");
    updates.push({...change});
    if (reject) return {ok:false, error:"保存失败"};
    const word = data.words.find(word => word.id === change.word);
    if ("near" in change) word.near = Boolean(change.near);
    if ("target" in change) word.target = change.target;
    return data;
  };
  const Option = class { constructor(label, value) { this.label = label; this.value = value; } };
  const begin = html.indexOf('  const owwPanel = $("owwPanel")');
  const stop = html.indexOf('  const owwLogDialog = $("owwLog")', begin);
  assert.ok(stop > begin);
  const ctx = vm.createContext({$, Option, api, data,
    document:{createElement: () => new Element()},
    cancelRead: url => cancelled.push(url),
    wwFeedback: (...args) => feedback.push(args),
    wwLoadingPromise: {},
  });
  const renderStart = html.indexOf("  const owwRender = ", stop);
  const renderStop = html.indexOf("  const wwLoad = ", renderStart);
  assert.ok(renderStart > stop && renderStop > renderStart);
  vm.runInContext(html.slice(begin, stop) + html.slice(renderStart, renderStop) + "\nowwRender(data);", ctx);

  const rows = $("owwWords").nodes;
  const listLabel = row => rows[row].nodes[0].nodes[1].textContent;
  assert.equal(listLabel(0), "voice.sh");
  assert.equal(listLabel(1), "禁止唤醒");
  assert.equal(listLabel(2), "小米官方");
  for (const word of data.words) {
    $("owwConfig").open = false;
    vm.runInContext("owwOpenConfig(" + JSON.stringify(word.id) + ")", ctx);
    assert.deepEqual(Array.from($("owwTarget").options, option => [option.label, option.value]), [
      ["禁止唤醒", "disabled"], ["小米官方", "official"], ["voice.sh", "script:voice.sh"],
    ]);
    assert.equal($("owwTarget").value, word.target);
    assert.equal($("owwNearRow").hidden, false);
    assert.equal($("owwNear").attributes.get("aria-checked"), "true");
    assert.equal($("owwNearState").textContent, "已开启");
    for (const checked of [false, true]) {
      await $("owwNear").emit("click");
      assert.deepEqual(updates.at(-1), {word: word.id, near: Number(checked)});
      assert.equal(word.near, checked);
      assert.equal($("owwNear").attributes.get("aria-checked"), String(checked));
      assert.equal($("owwNearState").textContent, checked ? "已开启" : "已关闭");
      assert.ok(data.words.every(other => other === word || other.near));
    }
  }
  $("owwConfig").close();
  vm.runInContext('owwOpenConfig("nihao_guanjia")', ctx);
  const toggle = $("owwTarget");
  const configure = rows[1].nodes[1];
  for (const [target, label] of [["official", "小米官方"], ["script:voice.sh", "voice.sh"], ["disabled", "禁止唤醒"]]) {
    toggle.value = target;
    await toggle.emit("change");
    assert.equal(listLabel(1), label);
    assert.equal(listLabel(0), "voice.sh");
    assert.equal($("owwWords").nodes[1].nodes[1], configure);
    assert.equal(cancelled.at(-1), "/api/wakeword");
  }
  reject = true;
  toggle.value = "official";
  await toggle.emit("change");
  assert.equal(toggle.value, "disabled");
  assert.equal(listLabel(1), "禁止唤醒");
  assert.deepEqual(feedback.at(-1), ["owwConfigFeedback", "保存失败", true]);
  data.scripts = [];
  vm.runInContext("owwRender(data);", ctx);
  assert.equal(listLabel(0), "voice.sh（不可用）");
});

test("the wake log displays up to 20 entries and replays the matching recording", async () => {
  assert.match(html, /<button class="mini-btn" id="owwLogButton"[^>]*>唤醒日志<\/button>/);
  assert.match(html, /唤醒阈值 <input id="owwThreshold"/);
  assert.doesNotMatch(html, /id="owwService"/);
  const ids = new Map();
  const $ = id => {
    if (!ids.has(id)) ids.set(id, new Element());
    return ids.get(id);
  };
  const events = Array.from({length:22}, (_, index) => ({
    id:100-index, word:index === 0 ? "你好小智" : "小爱同学",
    time:"2026-12-02 19:00:00", recording:index === 0,
    ...(index === 0 ? {score:.82, threshold:.46, matched:true} :
      index === 1 ? {score:.428, threshold:.46, matched:false, reason:'below_threshold'} : {}),
  }));
  const played = [], revoked = [], cancelled = [];
  const context = vm.createContext({
    $, AbortController, wwFeedback() {},
    cancelRead: url => cancelled.push(url),
    document:{createElement: () => new Element()},
    api: async url => {
      assert.equal(url, "/api/wakeword/log");
      return {ok:true, events};
    },
    fetch: async url => {
      played.push(url);
      return {ok:true, blob: async () => ({size:44})};
    },
    URL:{createObjectURL: () => "blob:wake100", revokeObjectURL: url => revoked.push(url)},
  });
  const begin = html.indexOf('  const owwLogDialog = $("owwLog")');
  const end = html.indexOf("  const owwRender = ", begin);
  assert.ok(begin >= 0 && end > begin);
  vm.runInContext(html.slice(begin, end), context);
  $("owwLogButton").emit("click");
  await $("owwLogRefresh").emit("click");
  const rows = $("owwLogList").nodes;
  assert.equal(rows.length, 20);
  assert.equal(rows[0].nodes[0].nodes[0].textContent, "你好小智");
  assert.equal(rows[0].nodes[0].nodes[2].textContent, "已触发 · 得分 0.820 · 当时阈值 0.46");
  assert.equal(rows[1].nodes[0].nodes[2].textContent, "未唤醒 · 得分 0.428 · 当时阈值 0.46 · 低于阈值");
  assert.equal(rows[1].nodes[1].textContent, "暂无录音");
  assert.equal(rows[2].nodes[0].nodes[2].textContent, "得分和阈值未提供");
  await rows[0].nodes[1].emit("click");
  assert.deepEqual(played, ["/api/wakeword/log/audio?id=100"]);
  assert.equal($("owwLogAudio").src, "blob:wake100");
  assert.equal($("owwLogAudio").hidden, false);
  $("owwLog").close();
  $("owwLog").emit("close");
  assert.equal($("owwLogAudio").hidden, true);
  assert.deepEqual(revoked, ["blob:wake100"]);
  assert.deepEqual(cancelled, ["/api/wakeword/log"]);
});

test("wake cards, bindings, recording limits, cloud consent and deletion use the normal handlers", async () => {
  const ids = new Map(), requests = [];
  const $ = id => {
    assert.ok(html.includes('id="' + id + '"'), "missing page element " + id);
    if (!ids.has(id)) ids.set(id, new Element());
    return ids.get(id);
  };
  const ready = {name:"小智小智", reccount:3, th:.23, model:1, ready:1, enabled:1, link:"",
    samples:[1,2,3].map(n => ({n, status:"ok"}))};
  const fresh = {name:"豆包豆包", reccount:0, model:0, ready:0, enabled:0, link:"", samples:[]};
  const wake = {ok:true, words:[ready, fresh], linked_apps:["demo.sh"], bindable:["demo.sh"],
    service:1, dispatch_ready:false, state:{status:"idle"}, official:1, cloud_verify:0};
  let accept = true, recordingPoll, result = {status:"done", test:true, word:ready.name, detail:"score=0.20"};
  const api = async (url, body) => {
    requests.push({url, body:body ? JSON.parse(JSON.stringify(body)) : null});
    if (url === "/api/wakeword") return structuredClone(wake);
    if (url === "/api/wakeword/pinyin-check") return {ok:true,warn:false};
    if (url === "/api/wakeword/add") {
      assert.ok(!wake.words.some(word => word.name === body.name));
      wake.words.push({name:body.name, reccount:0, model:0, ready:0, enabled:0, samples:[]});
      return {ok:true};
    }
    if (url === "/api/wakeword/state") return result;
    if (url === "/api/wakeword/del") wake.words = wake.words.filter(word => word.name !== body.name);
    if (url === "/api/wakeword/rec-del") {
      const word = wake.words.find(word => word.name === body.name);
      word.samples = word.samples.filter(sample => String(sample.n) !== body.n);
      word.reccount = word.samples.length;
      result = {status:"done", word:word.name, detail:"模型重训完成"};
      return {ok:true,pending:1};
    }
    if (url === "/api/wakeword/retrain") {
      result = {status:"error", word:body.name, detail:"第 3 条录音不合格，请重录"};
      return {ok:true,pending:1};
    }
    if (url === "/api/wakeword/update" && body.link) ready.link = body.link;
    if (url === "/api/wakeword/official-bind") wake.official_bind = body.script;
    return {ok:true};
  };
  const ctx = vm.createContext({
    $, api, confirm:() => accept, document:{hidden:false}, adminPage:{hidden:false}, appendLog() {},
    poller:{every(fn) { recordingPoll = fn; return 1; }, after(){ return 2; }, cancel(){}},
    Option:class { constructor(text, value) { this.text = text; this.value = value; } },
    cancelRead() {}, p05Stop() {},
    p05Start() { requests.push({url:"advanced"}); }, p05JointLoad:async () => {}
  });
  vm.runInContext(html.slice(start,end) + "\nglobalThis.loadWake = wwLoad;", ctx);
  await ctx.loadWake();
  assert.equal(requests.some(r => r.url === "/api/wakeword/history"), false);
  const list = $("wwList"), dialog = $("wwWordDialog");
  assert.match(list.innerHTML, /小智小智/);
  assert.match(list.innerHTML, /豆包豆包/);
  assert.match(list.innerHTML, /已训练/);
  assert.doesNotMatch(list.innerHTML, /已启用/);
  assert.equal($("wwServiceState").textContent, "本地唤醒暂不可用");
  assert.doesNotMatch(list.innerHTML, /data-act="rec"|独立采集/);
  assert.equal(dialog.open, false);
  assert.equal($("p05Cloud").checked, false);
  assert.equal(requests.some(r => r.url === "advanced"), false);
  $("wwNameInput").value = "蓝天蓝天";
  const onEnter = $("wwNameInput").events.get("keydown");
  let enterClicks = 0;
  $("wwAddBtn").click = () => { enterClicks++; };
  onEnter({key:"Enter", isComposing:true});
  onEnter({key:"Enter", keyCode:229});
  onEnter({key:"Enter", repeat:true});
  assert.equal(enterClicks, 0, "choosing an IME candidate must not submit the word");
  onEnter({key:"Enter", preventDefault() {}});
  assert.equal(enterClicks, 1);
  await Promise.all([$("wwAddBtn").emit("click"), $("wwAddBtn").emit("click")]);
  assert.equal(requests.filter(r => r.url === "/api/wakeword/add").length, 1);
  assert.match(list.innerHTML, /蓝天蓝天/);
  assert.equal($("wwNameInput").value, "");

  const rowAction = (act, name) => list.emit("click", {
    closest() { return {dataset:{act}, closest() { return {dataset:{word:name}}; }}; }
  });
  const dialogAction = (act, n) => dialog.emit("click", {closest() { return {dataset:{act,n}}; }});
  await rowAction("open", ready.name);
  assert.equal(dialog.open, true);
  assert.equal($("wwRecordCount").textContent, "已录 3 条");
  assert.doesNotMatch($("wwRecordList").innerHTML, /delete-recording/);
  assert.equal(dialog.querySelector('[data-act="rec"]').disabled, false);
  $("wwWordLink").value = "demo.sh";
  await $("wwWordLink").emit("change");
  assert.deepEqual(requests.findLast(r => r.url === "/api/wakeword/update").body, {name:ready.name, link:"demo.sh"});
  await dialogAction("test");
  await new Promise(resolve => setImmediate(resolve));
  assert.deepEqual(requests.findLast(r => r.url === "/api/wakeword/record").body, {name:ready.name, test:"1"});
  await recordingPoll();
  assert.equal($("wwWordFeedback").textContent, "录音匹配通过");
  ready.reccount = 6;
  ready.samples = [1, 2, 3, 4, 5, 6].map(n => ({n,status:"ok"}));
  await ctx.loadWake();
  assert.equal(dialog.querySelector('[data-act="rec"]').disabled, true);
  assert.match($("wwRecordList").innerHTML, /data-act="delete-recording" data-n="6"/);
  await dialogAction("delete-recording", "6");
  assert.deepEqual(requests.findLast(r => r.url === "/api/wakeword/rec-del").body, {name:ready.name,n:"6"});
  await recordingPoll();
  assert.equal($("wwRecordCount").textContent, "已录 5 条");
  assert.equal($("wwWordFeedback").textContent, "模型重训完成");
  dialog.close();
  await rowAction("enable", fresh.name);
  assert.match($("wwFeedback").textContent, /至少 3 条/);
  fresh.reccount = 4;
  await ctx.loadWake();
  await rowAction("open", fresh.name);
  assert.equal(dialog.querySelector('[data-act="retrain"]').hidden, false);
  await dialogAction("retrain");
  assert.deepEqual(requests.findLast(r => r.url === "/api/wakeword/retrain").body, {name:fresh.name});
  await recordingPoll();
  assert.equal($("wwWordFeedback").textContent, "第 3 条录音不合格，请重录");
  dialog.close();
  fresh.model = 1;
  fresh.conflict = 1;
  wake.state = {status:"idle"};
  await ctx.loadWake();
  assert.match(list.innerHTML, /校准未通过/);
  await rowAction("open", fresh.name);
  assert.equal($("wwWordFeedback").textContent, "请用平时的语速重录，再测试。");
  dialog.close();
  await rowAction("del", fresh.name);
  assert.deepEqual(requests.findLast(r => r.url === "/api/wakeword/del").body, {name:fresh.name});

  $("wwOfficialBindButton").emit("click");
  assert.equal($("wwOfficialBindRow").open, true);
  $("wwOfficialBindSel").value = "demo.sh";
  await $("wwOfficialBindSel").emit("change");
  assert.deepEqual(requests.findLast(r => r.url === "/api/wakeword/official-bind").body,
    {script:"demo.sh", confirm:"1"});
  accept = false;
  $("p05Cloud").checked = true;
  $("p05Cloud").emit("change");
  assert.equal($("p05Cloud").checked, false);
  assert.equal(requests.some(r => r.url === "/api/wakeword/cloud-verify"), false);
  accept = true;
  $("p05Cloud").checked = true;
  await $("p05Cloud").emit("change");
  assert.deepEqual(requests.findLast(r => r.url === "/api/wakeword/cloud-verify").body,
    {on:"1", confirm:"1"});
  await $("wwAdvancedBtn").emit("click");
  assert.equal($("wakeP05").open, true);
  assert.equal(requests.some(r => r.url === "advanced"), true);
  assert.equal(requests.some(r => r.url === "/api/wakeword/history"), false);
  assert.equal($("wwServiceBtn").hidden, true);
  wake.service = 0;
  await ctx.loadWake();
  assert.equal($("wwServiceBtn").hidden, false);
  await $("wwServiceBtn").emit("click");
  assert.deepEqual(requests.findLast(r => r.url === "/api/wakeword/service").body, {action:"start"});
});

test("mobile wake cards and record dialog fit and work in Edge", {skip:!process.env.LX06_TEST_EDGE}, async () => {
  const {chromium} = require("playwright");
  const browser = await chromium.launch({executablePath:process.env.LX06_TEST_EDGE});
  try {
    for (const width of [320, 390]) {
      const page = await browser.newPage({viewport:{width, height:740}});
      const word = {name:"小智小智", link:"a".repeat(32) + ".sh", model:0, reccount:6,
        enabled:0, samples:[1,2,3,4,5,6].map(n => ({n,status:"ok"}))};
      const wake = {ok:true, words:[word], service:0, state:{status:"idle"},
        linked_apps:[word.link], bindable:[], official:1, dispatch_ready:false};
      const calls = [];
      await page.route("**/*", route => {
        const url = new URL(route.request().url());
        if (url.origin !== "http://wake.test") return route.abort();
        if (url.pathname === "/") return route.fulfill({contentType:"text/html; charset=utf-8",body:html});
        calls.push(url.pathname);
        if (url.pathname === "/api/wakeword/add") {
          wake.words.push({name:route.request().postDataJSON().name, reccount:0, samples:[]});
        }
        return route.fulfill({json:url.pathname === "/api/wakeword" ? wake : {ok:true}});
      });
      await page.goto("http://wake.test/");
      const row = page.locator('[data-word="小智小智"]');
      await row.waitFor();
      await row.getByRole("button",{name:"配置"}).click();
      const dialog = page.locator("#wwWordDialog");
      assert.equal(await dialog.locator(".ww-rec-line").count(), 6);
      assert.ok(await dialog.getByRole("button",{name:"录音"}).isDisabled());
      await dialog.getByRole("button",{name:"训练",exact:true}).waitFor();
      for (const el of [row,dialog]) {
        const size = await el.evaluate(node => ({name:node.id || node.className, content:node.scrollWidth, width:node.clientWidth,
          overflow:[...node.querySelectorAll("*")].filter(child => child.getBoundingClientRect().right > node.getBoundingClientRect().right)
            .map(child => child.id || child.className || child.tagName)}));
        assert.ok(size.content <= size.width + 1, "horizontal overflow at " + width + ": " + JSON.stringify(size));
      }
      await dialog.getByRole("button",{name:"关闭唤醒词设置"}).click();
      const input = page.locator("#wwNameInput");
      await input.fill("豆包豆包");
      await input.dispatchEvent("keydown", {key:"Enter", isComposing:true});
      await input.press("Enter");
      await page.getByRole("dialog", {name:"豆包豆包"}).waitFor();
      assert.equal(calls.filter(url => url === "/api/wakeword/add").length, 1);
      await dialog.getByRole("button",{name:"关闭唤醒词设置"}).click();
      await page.getByRole("button",{name:"高级功能",exact:true}).click();
      const advanced = page.getByRole("dialog",{name:"唤醒高级功能"});
      await advanced.waitFor();
      await advanced.getByRole("button",{name:"刷新",exact:true}).waitFor();
      assert.equal(await advanced.locator("#wwDiagnostics").evaluate(node=>node.open),true);
      assert.ok(await advanced.evaluate(node => node.scrollWidth <= node.clientWidth + 1));
      await advanced.getByRole("button",{name:"启动监听"}).click();
      await page.waitForFunction(() => document.getElementById("wwFeedback").textContent.includes("正在启动监听"));
      assert.ok(calls.includes("/api/wakeword/service"));
      await page.close();
    }
  } finally {
    await browser.close();
  }
});

test("advanced diagnostics open expanded, preserve audio on refresh, and clear both lists", {skip:!process.env.LX06_TEST_EDGE}, async () => {
  const {chromium} = require("playwright");
  const browser = await chromium.launch({executablePath:process.env.LX06_TEST_EDGE});
  try {
    const page = await browser.newPage({viewport:{width:390, height:850}});
    const calls = {forensics:0, history:0, joint:0, diagnostics:0};
    const first = {id:"100-1", result:"dispatch", dispatched:"小智小智", wall:100, audio:1,
      cloud:{sent:true, verdict:"match"}};
    const second = {id:"101-2", result:"reassign", dispatched:"豆包豆包", wall:101,
      cloud:{sent:true, verdict:"reassign"}};
    const unsent = {id:"102-3", result:"near_miss", wall:102, cloud:{sent:false, verdict:"match"}};
    let events = [first], diagnostics = null;
    await page.route("**/*", route => {
      const url = new URL(route.request().url());
      if (url.origin !== "http://wake.test") return route.abort();
      if (url.pathname === "/") return route.fulfill({contentType:"text/html; charset=utf-8",body:html});
      if (url.pathname === "/api/wakeword") return route.fulfill({json:{ok:true, words:[], state:{status:"idle"}}});
      if (url.pathname === "/api/wakeword/history") {
        ++calls.history;
        return route.fulfill({json:{ok:true, events:[]}});
      }
      if (url.pathname === "/api/wakeword/joint-report") {
        ++calls.joint;
        return route.fulfill({json:{ok:true, status:"empty"}});
      }
      if (url.pathname === "/api/wakeword/forensics") {
        ++calls.forensics;
        return route.fulfill({json:{ok:true, enabled:1, keep:20, count:events.length, events}});
      }
      if (url.pathname === "/api/wakeword/forensics/clear") {
        assert.equal(route.request().method(), "POST");
        events = []; diagnostics = [];
        return route.fulfill({json:{ok:true}});
      }
      if (url.pathname === "/api/wakeword/diagnostics") {
        ++calls.diagnostics;
        if (!diagnostics) return route.fulfill({status:404,json:{ok:false,error:"未找到"}});
        return route.fulfill({json:{ok:true, events:diagnostics}});
      }
      return route.fulfill({json:{ok:true}});
    });
    await page.goto("http://wake.test/");
    await page.getByRole("button", {name:"高级功能", exact:true}).click();
    assert.equal(await page.getByRole("heading", {name:"唤醒记录", exact:true}).count(), 0);
    assert.equal(await page.locator("#wwDiagnostics").evaluate(el => el.open), true);
    const entry = page.locator('[data-id="100-1"]');
    await entry.getByText("检测命中 · 候选词 小智小智", {exact:true}).waitFor();
    assert.equal(await entry.getByText("云端核对通过", {exact:true}).getAttribute("data-confirmed"), "true");
    assert.equal(await page.locator("#wwRecentDetections").isVisible(),false,"old backend hides the added block");
    await entry.getByText("评分与录音", {exact:true}).click();
    await entry.locator("audio").evaluate(audio => { window.initialWakeAudio = audio; });
    events = [first, second, unsent];
    diagnostics = [{time:"2026-11-21 15:25:01", word:"小智小智", outcome:"blocked", reason:"capture", cloud_confirmed:true},
      {time:"2026-11-21 15:25:00", word:"豆包豆包", outcome:"queued", reason:""},
      {time:"2026-11-21 15:24:59", word:"小智小智", outcome:"detected", reason:"", cloud_confirmed:"true"}];
    const reassigned = page.locator('[data-id="101-2"]');
    await reassigned.getByText("改判记录 · 候选词 豆包豆包", {exact:true}).waitFor({timeout:10000});
    assert.equal(await reassigned.getByText("云端核对通过 · 改判", {exact:true}).getAttribute("data-confirmed"), "true");
    assert.equal(await page.locator('[data-id="102-3"] .ww-diagnostic-cloud').isVisible(), false);
    await page.locator('[data-id="102-3"]').getByText("声学候选 · 未唤醒", {exact:true}).waitFor();
    const recent = page.locator("#wwRecentDetections");
    await recent.waitFor();
    const decisionText = await recent.locator("#wwRecentDetectionList").textContent();
    assert.match(decisionText, /小智小智 · 已拦截 · 采集未确认 · 云端核对通过/);
    assert.match(decisionText, /豆包豆包 · 已提交唤醒/);
    assert.match(decisionText, /小智小智 · 检测命中/);
    assert.equal((decisionText.match(/云端核对通过/g) || []).length, 1);
    assert.doesNotMatch(decisionText, /唤醒成功/);
    assert.equal(calls.history, 0);
    assert.equal(await entry.locator("details").evaluate(el => el.open), true);
    assert.equal(await entry.locator("audio").evaluate(audio => audio === window.initialWakeAudio), true);
    assert.deepEqual(await page.locator("#p05List .ww-diagnostic-entry").evaluateAll(rows => rows.map(row => row.dataset.id)), ["102-3", "101-2", "100-1"]);
    assert.equal(calls.joint, 0, "joint calibration is outside the diagnostic tools");
    page.once("dialog", dialog => dialog.accept());
    await page.locator("#p05Clear").click();
    await page.getByText("诊断记录已清空", {exact:true}).waitFor();
    await page.getByText("暂无检测记录", {exact:true}).waitFor();
    await page.getByText("暂无取证记录。", {exact:true}).waitFor();
    await page.getByRole("button", {name:"关闭唤醒高级功能"}).click();
    const requestsAfterClose = {...calls};
    await page.waitForTimeout(4200);
    assert.deepEqual(calls, requestsAfterClose);
  } finally {
    await browser.close();
  }
});
