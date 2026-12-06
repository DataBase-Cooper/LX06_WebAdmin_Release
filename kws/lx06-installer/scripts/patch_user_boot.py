"""离线消除旧镜像内的 root 用户自启旁路；不执行设备上的任何命令。

只替换已知的独立启动命令与已知复合形式为 shell 空操作，保留 if/函数结构和所有厂商启动项。
发现无法可靠识别的内联启动语句即拒绝构建，绝不猜测或静默遗留 root 旁路。
"""
import argparse
from pathlib import Path
import re

BARE_TARGET = r"(?:/data/init\.sh|/usr/lib/lx06/init-launch\.sh)"
TARGET = r'(?:"' + BARE_TARGET + r'"|\'' + BARE_TARGET + r'\'|' + BARE_TARGET + r')'
# shell 命令必须按完整 token 匹配；不能把 cp 的源文件 init.sh 尾部“sh ”
# 误当成 shell 命令，否则正常播种语句会被错删或导致构建误拒绝。
REFERENCE = re.compile(
    r"(?:(?:^|[;&|(]|\bthen\b|\bdo\b)\s*(?:exec\s+)?"
    r"|(?<![\w/.-])(?:exec\s+)?(?:(?:/bin/)?sh|source|\.)\s+)"
    + TARGET + r"(?=\s|[;&|)]|$)"
)
STANDALONE = re.compile(r"^(\s*)(?:\(\s*)?(?:exec\s+)?(?:(?:/bin/)?sh\s+)?" + TARGET + r"(?:\s+(?:</dev/null|>/dev/null|2>&1|&))*\s*\)?\s*$")
# rc.local 的已知复合形式（04-start.patch 播种的旧入口）：守卫 + root 启动。
# 该行是独立复合命令，整行空操作；不影响其余 if/函数结构。
COMPOUND = re.compile(
    r"^(\s*)\[\s*-f\s+\"" + BARE_TARGET + r"\"\s*\]\s*&&\s*(?:(?:/bin/)?sh\s+)?"
    + BARE_TARGET + r"\s*(?:</dev/null\s*)?(?:>\s*/dev/null\s*)?(?:2>&1\s*)?&?\s*$"
)


def disable_user_launches(text):
    result = []
    for line in text.splitlines(keepends=True):
        if line.lstrip().startswith("#"):
            result.append(line)
            continue
        # 不能只认裸路径；变量间接执行无法在这里证明安全，拒绝而非漏掉。
        if re.search(r"(?:^|\s)[A-Za-z_][A-Za-z_0-9]*=[^\n]*" + BARE_TARGET, line):
            raise ValueError("indirect user-start assignment requires explicit boot-chain review")
        compound = COMPOUND.match(line.rstrip("\r\n"))
        if compound:
            result.append(compound.group(1) + ": # User code runs only through S60 lx06-user + keeper.\n")
            continue
        if not REFERENCE.search(line):
            result.append(line)
            continue
        match = STANDALONE.fullmatch(line.rstrip("\r\n"))
        if not match:
            raise ValueError("unsupported inline user-start command; refuse unsafe boot chain")
        result.append(match.group(1) + ": # User code runs only through S60 lx06-user + keeper.\n")
    return "".join(result)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("staging_root", type=Path)
    args = parser.parse_args()
    boot = args.staging_root / "etc/init.d/boot"
    if not boot.is_file():
        parser.error("not an extracted LX06 root: etc/init.d/boot missing")
    targets = (boot, args.staging_root / "etc/rc.local")
    # 先验证全部文件，再写入，避免只改一半便遇到未识别的旧启动形式。
    edits = [(p, disable_user_launches(p.read_text())) for p in targets if p.is_file()]
    for path, text in edits:
        path.write_text(text)


if __name__ == "__main__":
    main()
