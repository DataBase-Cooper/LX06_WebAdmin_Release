const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const {test} = require("node:test");

const html = fs.readFileSync(process.argv[2] || path.join(__dirname, "../hooks/webd/index.html"), "utf8");
const begin = html.indexOf("  const wwPaintOfficial");
const handlerEnd = html.indexOf(html.includes('  wwCloudChk.addEventListener("change"') ?
  '  wwCloudChk.addEventListener("change"' : "  const wwPaintBinding", begin);
const loadStart = html.indexOf("  const wwLoad =");
const loadEnd = html.indexOf(html.includes("  const wwAdvancedVisible") ?
  "  const wwAdvancedVisible" : "  const showAdminPage", loadStart);
assert.ok(begin >= 0 && handlerEnd > begin && loadEnd > loadStart);
assert.equal((html.match(/id="wwOfficialToggleFeedback"/g) || []).length, 1);
const source = html.slice(begin, handlerEnd) + html.slice(loadStart, loadEnd);

function fixture() {
  const reads = [];
  const posts = [];
  const messages = [];
  let toggle;
  const input = {checked: true, disabled: false, addEventListener(type, fn) {
    assert.equal(type, "change");
    toggle = fn;
  }};
  const api = (route, body) => new Promise((resolve, reject) => {
    if (route === "/api/wakeword") reads.push({resolve, reject});
    else {
      assert.equal(route, "/api/wakeword/official");
      posts.push({on: body.on, resolve, reject});
    }
  });
  const ctx = vm.createContext({
    api, wwOfficialChk: input, wwLoadingPromise: null, wwData: null,
    wwStopPoll() {}, wwPaintBinding() {}, wwSchedule() {}, owwRender() {}, owwSaving: false,
    adminPage: {hidden: false}, document: {hidden: false},
    wwFeedback(id, message, bad = false) {
      assert.ok(html.includes('id="' + id + '"'));
      messages.push({message, bad});
    },
    cancelRead(route) { assert.equal(route, "/api/wakeword"); },
  });
  vm.runInContext(source, ctx);
  return {input, reads, posts, messages, toggle, load: () => vm.runInContext("wwLoad()", ctx)};
}
const status = official => ({ok: true, openwakeword: true, ready: true, official});

test("save toggles off and on immediately and ignores a late pre-save read", async () => {
  const {input, reads, posts, messages, toggle, load} = fixture();
  const oldRead = load();
  input.checked = false;
  const off = toggle();
  assert.equal(input.disabled, true);
  assert.equal(posts[0].on, 0);
  posts[0].resolve({ok: true, on: 0});
  await off;
  assert.equal(input.checked, false);
  assert.equal(input.disabled, false);
  assert.deepEqual(messages.at(-1), {message: "", bad: false});
  assert.equal(reads.length, 2);
  reads[0].resolve(status(1));
  await oldRead;
  assert.equal(input.checked, false);
  reads[1].resolve(status(0));
  await load();

  input.checked = true;
  const on = toggle();
  assert.equal(posts[1].on, 1);
  posts[1].resolve({ok: true, on: 1});
  await on;
  assert.equal(input.checked, true);
  assert.deepEqual(messages.at(-1), {message: "", bad: false});
  reads[2].resolve(status(1));
  await load();
});

test("a failed save restores the old value, then reconciles with the server", async () => {
  const {input, reads, posts, messages, toggle, load} = fixture();
  input.checked = false;
  const failure = toggle();
  posts[0].resolve({ok: false, error: "保存被拒绝"});
  await failure;
  assert.equal(input.checked, true);
  assert.equal(input.disabled, false);
  assert.deepEqual(messages.at(-1), {message: "保存被拒绝", bad: true});
  reads[0].resolve(status(1));
  await load();
});
