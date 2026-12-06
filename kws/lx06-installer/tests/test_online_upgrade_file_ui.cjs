const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const vm = require("node:vm");

const page = fs.readFileSync(path.join(__dirname, "../hooks/webd/index.html"), "utf8");
const start = page.indexOf("  async function upload(install)");
const end = page.indexOf("  function sendUpload(", start);
assert.ok(start >= 0 && end > start);

function fixture(prefix) {
  const bytes = Buffer.alloc(8192);
  Buffer.from(prefix).copy(bytes);
  const events = [];
  const context = vm.createContext({
    TextDecoder, Uint8Array, input: {files: [new Blob([bytes])]}, status: {},
    wipeBox: {checked: false}, device: {},
    busy() {},
    logUpgradeError(...args) { events.push(["error", ...args]); },
    logUpgrade(...args) { events.push(["log", ...args]); },
    sendUpload(...args) { events.push(["send", ...args]); },
  });
  vm.runInContext("let active, fileCheck, statusTimer, versionTimer, lastSnapshot;\n" +
                  page.slice(start, end), context);
  return {context, events};
}

test("ZIP wrapper is rejected before any bytes are sent", async () => {
  const {context, events} = fixture("PK\x03\x04");
  await vm.runInContext("upload(true)", context);
  assert.equal(events.length, 1);
  assert.equal(events[0][2], "archive_selected");
  assert.equal(events[0][5].已上传字节, 0);
  assert.match(context.status.textContent, /解压 ZIP/);
});

test("invalid and incomplete package headers get a local error", async () => {
  for (const header of ["garbage", "LX06OTA1\nversion=V20261202.1-rc55\n"]) {
    const {context, events} = fixture(header);
    await vm.runInContext("upload(false)", context);
    assert.equal(events.length, 1);
    assert.equal(events[0][2], "invalid_package_header");
  }
});

test("valid package starts the requested upload and retains the version hint", async () => {
  const {context, events} = fixture("LX06OTA1\nmodel=LX06\nversion=V20261202.1-rc55\n\n");
  await vm.runInContext("upload(true)", context);
  assert.equal(events[0][2], "upload_started");
  assert.equal(events[0][3], "V20261202.1-rc55");
  assert.equal(events[1][0], "send");
  assert.equal(events[1][2], "prepare");
  assert.equal(events[1][5], "V20261202.1-rc55");
});

test("closing the upgrade dialog discards a pending header read", async () => {
  const {context, events} = fixture("LX06OTA1\nversion=V20261202.1-rc55\n\n");
  const blob = context.input.files[0];
  let unblock;
  context.input.files[0] = {
    size: blob.size,
    slice() {
      return {arrayBuffer: () => new Promise(resolve => { unblock = resolve; })};
    },
  };
  const pending = vm.runInContext("upload(false)", context);
  vm.runInContext("fileCheck = null", context);
  unblock(await blob.slice(0, 4096).arrayBuffer());
  await pending;
  assert.equal(events.length, 0);
});
