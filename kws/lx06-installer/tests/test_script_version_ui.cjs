
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const {test} = require("node:test");
const vm = require("node:vm");

const source = process.argv[2] || path.join(__dirname, "../hooks/webd/index.html");
const html = fs.readFileSync(source, "utf8");
const begin = html.indexOf("  const refreshAppsFromStatus =");
const end = html.indexOf("\n  };", begin);
assert.ok(begin >= 0 && end > begin);

class Element {
  children = [];
  append(...nodes) { this.children.push(...nodes); }
  appendChild(node) { this.append(node); }
  addEventListener() {}
}

test("script maintenance renders current rc, legacy sh, and missing versions", () => {
  const appsList = new Element();
  const payload = {apps: [
    {name: "music.sh", version: "V20261205-rc189"},
    {name: "legacy.sh", version: "V20261204-sh101"},
    {name: "untagged.sh"},
    {name: "invalid.sh", version: "V20261205-invalid"}
  ]};
  vm.runInNewContext(html.slice(begin, end + "\n  };".length) + "\nrefreshAppsFromStatus(payload);", {
    appsList, payload, appsCount: new Element(), refreshAutostart() {},
    document: {createElement: () => new Element()},
    formatDeployDate: () => "昨天", formatBytes: () => "1 KB"
  });
  const metadata = appsList.children.map(row => row.children[0].children[1].children);
  assert.deepEqual(metadata.map(nodes => nodes[0].textContent), [
    "版本号 V20261205-rc189", "版本号 V20261204-sh101", "版本号 未标注", "版本号 未标注"
  ]);
  assert.ok(metadata.every(nodes => nodes[1].textContent === "部署于 昨天"));
});
