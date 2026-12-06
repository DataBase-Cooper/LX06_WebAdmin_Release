const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const html = fs.readFileSync(process.argv[2] || path.join(__dirname, 'index.html'), 'utf8');
function element() {
  return {children: [], append(...items) { this.children.push(...items); },
    appendChild(item) { this.append(item); }, addEventListener() {}};
}
const appsList = element();
const context = {document: {createElement: element}, appsList, appsCount: element(), refreshAutostart() {}};
const code = html.slice(html.indexOf('  const formatBytes ='), html.indexOf('  /* ---------- Copyable codes:'));
vm.runInNewContext(code + '\nrefreshAppsFromStatus({apps:[{name:"versioned.sh",version:"V20261202-sh66",extension:1},'+
  '{name:"old.sh"},{name:"malformed.sh",version:"<img>"}]});', context);
const details = index => appsList.children[index].children[0].children[1].children;
assert.equal(details(0)[1].className, 'app-deployed');
assert.equal(details(0)[0].textContent, '版本号 V20261202-sh66');
assert.equal(details(1)[0].textContent, '版本号 未标注');
assert.equal(details(2)[0].textContent, '版本号 未标注');
assert.deepEqual(appsList.children[0].children[1].children[0].children.map(button => button.textContent),
  ['配置','日志','卸载']);
assert.match(html, /\.script-row \.app-version \{ flex-basis: 100%;/);
console.log('PASS script version above deployment time, legacy fallback and existing actions');
