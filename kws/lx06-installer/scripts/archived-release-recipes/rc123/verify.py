"""Offline verification from the installer directory."""
from pathlib import Path
import subprocess, json, tempfile, zipfile, re, sys, hashlib

v = "V20261212-rc123"
base = Path(sys.argv[1])
meta = json.loads((base/"打包校验.json").read_text())
assert meta["version"] == meta["script_version"] == v
ota = base/"固件升级包和脚本"
scripts = ota/"12个配套脚本"
assert len(meta["scripts"]) == 12
assert not any((scripts/n).exists() for n in ("time_mcp.sh","weather_mcp.sh"))
for name, rec in meta["archives"].items():
    assert hashlib.sha256((base/name).read_bytes()).hexdigest() == rec["sha256"]
    with zipfile.ZipFile(base/name) as z:
        for member in z.namelist():
            folder = ota if name.startswith("LX06Scripts-") else base
            assert z.read(member) == (folder/member).read_bytes()
for f in base.rglob("文件校验.json"):
    for row in json.loads(f.read_text())["files"]:
        assert hashlib.sha256((f.parent/row["path"]).read_bytes()).hexdigest() == row["sha256"]
image = (ota/(v+".lx06ota")).read_bytes()
inst = base/("LX06Installer-"+v)
root = inst/"official-ssh/root.squashfs"
assert image[4096+meta["ota"]["kernel_size"]:] == root.read_bytes()
assert subprocess.check_output(["unsquashfs","-cat",root,"lx06-firmware-version"]).decode().strip() == v
for word in (v,"V20261212-rc122",hashlib.sha256(image).hexdigest()):
    assert word.encode() in (ota/"LX06-Upgrade.exe").read_bytes()
for f in (inst/"LX06Installer.exe",):
    assert v.encode() in f.read_bytes()
with tempfile.TemporaryDirectory() as td:
    exe = Path(td)/"parse"
    subprocess.run(["cc","-Ihooks/webd","-x","c","-","-o",exe],check=True,text=True,input="""
#include <stdio.h>
#include "app-script-version.h"
int main(void) {
 unsigned char buf[8192]; char value[LX06_SCRIPT_VERSION_MAX+1];
 app_script_version(buf,fread(buf,1,sizeof(buf),stdin),value);
 puts(value);
}
""")
    for row in meta["scripts"]:
        raw = (scripts/row["name"]).read_bytes()
        assert subprocess.check_output([exe],input=raw).decode().strip() == v
        subprocess.run(["sh","-n"],check=True,input=raw)
net = (scripts/"news_mcp.sh").read_text()
rules = re.search(r"^# LX06-MCP-CHANNEL-WORDS: (.+)$",net,re.M)[1]
match = net[net.index("mcp_channel_match() {"):].split("\n}")[0]+"\n}\n"
for phrase in ("明天的天气怎么样？","明天下雨吗？","今天农历几号","现在几点","帮我查一下今日比特币价格","帮我查查特朗普的新闻"):
    subprocess.run(["sh","-c",match+'mcp_channel_match "$1" "$2"',"_",rules,phrase],check=True)
for name in ("online_music_mcp.sh","kids_story_mcp.sh"):
    source = (scripts/name).read_text()
    terms = source[source.index("music_de_to_space() {"):source.index("music_append_unique_tokens() {")]
    for q, expected in (("左边的中文版","左边 中文版"),("李白的中文版","李白 中文版"),
                        ("十一月的萧邦\n11月的萧邦","十一月 11月 萧邦"),("小猫的故事","小猫 故事")):
        result = subprocess.check_output(["sh","-c",terms+'\nmusic_title_terms "$1"',"_",q],text=True)
        assert result.strip() == expected, result
print("PASS: archives, manifests, rootfs, Windows tools, Web88 versions, network routing and title tokens")
