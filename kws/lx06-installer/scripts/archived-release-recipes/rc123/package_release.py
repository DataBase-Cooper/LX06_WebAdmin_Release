#!/usr/bin/env python3
"""Package the verified system image, Windows tools and versioned scripts."""
import hashlib
import json
import os
import re
import shutil
import subprocess
import zipfile
from pathlib import Path

VERSION = os.environ.get("LX06_VERSION", "V20261212-rc123")
PRIOR = os.environ.get("LX06_PRIOR", "V20261212-rc122")
BUILD_DATE = os.environ.get("LX06_BUILD_DATE", "2026-12-12")


def derive_script_version(system_version: str) -> str:
    m = re.fullmatch(r"(V\d{8})(?:\.\d+)?-(rc[1-9]\d*)", system_version)
    if not m:
        raise ValueError(f"Unsupported system version: {system_version}")
    sv = f"{m.group(1)}-{m.group(2)}"
    assert 13 <= len(sv) <= 20 and re.fullmatch(r"V\d{8}-rc[1-9]\d*", sv)
    return sv


SCRIPT_VERSION = derive_script_version(VERSION)
assert SCRIPT_VERSION == VERSION

ROOT = Path(os.environ.get("LX06_INSTALLER_ROOT", Path.cwd()))
STAGE = ROOT / "build/rc123-release"
BIN_DIR = STAGE / "antigravity-bin"
PRIOR_REL = Path(os.environ["LX06_DOWNLOADS"]) / PRIOR
OUT_REL = ROOT / "build/releases" / VERSION
DL_DST = Path(os.environ["LX06_DOWNLOADS"]) / VERSION

script_archive = STAGE / "scripts"
SCRIPTS = [(p.name, p) for p in sorted(script_archive.glob("*.sh"))]
assert len(SCRIPTS) == 12
MIRROR_COPIES = []
SCRIPTS_COUNT = len(SCRIPTS)
SCRIPTS_DIR_NAME = f"{SCRIPTS_COUNT}个配套脚本"
EXT_CAP_BYTES = 16384


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def sync_script_version(path: Path, script_version: str, system_version: str) -> bool:
    raw = path.read_bytes()
    assert b"\r" not in raw and b"\0" not in raw, f"Invalid binary/CRLF bytes in {path}"
    lines = raw.decode("utf-8").splitlines(keepends=True)
    found_sv = False
    changed = False
    for idx, line in enumerate(lines):
        if line.startswith("# LX06-SCRIPT-VERSION:"):
            new_line = f"# LX06-SCRIPT-VERSION: {script_version}\n"
            if line != new_line:
                lines[idx] = new_line
                changed = True
            found_sv = True
        elif line.startswith("# LX06-RELEASE:"):
            new_line = f"# LX06-RELEASE: {system_version}\n"
            if line != new_line:
                lines[idx] = new_line
                changed = True
        elif line.strip() and not line.lstrip().startswith("#"):
            break
    if not found_sv:
        insert_at = 1 if lines and lines[0].startswith("#!") else 0
        if insert_at < len(lines) and lines[insert_at].startswith("# LX06-LOG-NAME:"):
            insert_at += 1
        lines.insert(insert_at, f"# LX06-SCRIPT-VERSION: {script_version}\n")
        changed = True
    if changed:
        path.write_bytes("".join(lines).encode("utf-8"))
    return changed


def manifest_for_dir(base: Path, skip_names=("文件校验.json",)) -> dict:
    entries = []
    for p in sorted(base.rglob("*")):
        if not p.is_file():
            continue
        rel = p.relative_to(base).as_posix()
        if rel in skip_names:
            continue
        entries.append({"path": rel, "bytes": p.stat().st_size, "sha256": sha256_file(p)})
    return {
        "version": VERSION,
        "script_version": SCRIPT_VERSION,
        "generated_at": BUILD_DATE,
        "file_count": len(entries),
        "total_bytes": sum(e["bytes"] for e in entries),
        "files": entries,
    }


def make_zip(src_dir: Path, zip_path: Path, arc_root: str):
    if zip_path.exists():
        zip_path.unlink()
    with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as zf:
        for p in sorted(src_dir.rglob("*")):
            if not p.is_file():
                continue
            arcname = f"{arc_root}/{p.relative_to(src_dir).as_posix()}" if arc_root else p.relative_to(src_dir).as_posix()
            zf.write(p, arcname)
    with zipfile.ZipFile(zip_path, "r") as zf:
        bad = zf.testzip()
        assert bad is None, f"Corrupt zip member in {zip_path}: {bad}"
    print(f"  ZIP {zip_path.name}: {zip_path.stat().st_size:,} B, sha256={sha256_file(zip_path)[:16]}...", flush=True)


def audit_script(name: str, path: Path, expected_script_version: str) -> dict:
    raw = path.read_bytes()
    assert b"\r" not in raw and b"\0" not in raw, f"CR or NUL found in {name}"
    text = raw.decode("utf-8")
    subprocess.run(["sh", "-n", str(path)], check=True)
    m_ver = re.search(r"^# LX06-SCRIPT-VERSION:\s*(\S+)", text, re.M)
    m_log = re.search(r"^# LX06-LOG-NAME:\s*(\S+)", text, re.M)
    assert m_ver and m_log
    sv = m_ver.group(1)
    assert sv == expected_script_version, f"{name} version {sv} != {expected_script_version}"
    ext_bytes = 0
    m_ext = re.search(r"^# LX06-EXTENSION-BEGIN\n(.*?)^# LX06-EXTENSION-END$", text, re.M | re.S)
    if m_ext:
        json_lines = [re.sub(r"^# ?", "", ln) for ln in m_ext.group(1).splitlines()]
        ext_json = "\n".join(json_lines)
        ext_bytes = len(ext_json.encode("utf-8"))
        json.loads(ext_json)
        assert ext_bytes < EXT_CAP_BYTES, f"{name} ext JSON {ext_bytes} >= {EXT_CAP_BYTES}"
    if name == "doubao_watch.sh":
        assert re.search(r"^export DB_API_KEY=''$", text, re.M)
    for line in text.splitlines():
        if re.search(r"(SESSDATA|sessionid)=[A-Za-z0-9%_-]{20,}", line):
            raise AssertionError(f"Possible cookie secret in {name}")
        if re.search(r"Bearer sk-[A-Za-z0-9_-]{16,}|sk-ant-[A-Za-z0-9_-]{16,}", line):
            raise AssertionError(f"Possible API key in {name}")
    return {
        "name": name,
        "script_version": sv,
        "log_name": m_log.group(1),
        "ext_json_bytes": ext_bytes,
        "bytes": len(raw),
        "sha256": hashlib.sha256(raw).hexdigest(),
    }


def verify_release_tree(base: Path):
    sha_file = base / "SHA256SUMS.txt"
    lines = [ln.strip() for ln in sha_file.read_text("utf-8").splitlines() if ln.strip()]
    assert len(lines) == 9
    for ln in lines:
        expected_hash, rel = ln.split("  ", 1)
        assert sha256_file(base / rel) == expected_hash, f"SHA256 mismatch: {rel}"
    scripts_dir = base / "固件升级包和脚本" / SCRIPTS_DIR_NAME
    sh_files = sorted(scripts_dir.glob("*.sh"))
    assert len(sh_files) == SCRIPTS_COUNT
    for sf in sh_files:
        m = re.search(r"^# LX06-SCRIPT-VERSION:\s*(\S+)", sf.read_text("utf-8"), re.M)
        assert m and m.group(1) == SCRIPT_VERSION
    for zname, pref in [
        (f"LX06Installer-{VERSION}.zip", None),
        (f"LX06OTA-and-Scripts-{VERSION}.zip", f"固件升级包和脚本/{SCRIPTS_DIR_NAME}/"),
        (f"LX06Scripts-{VERSION}.zip", f"{SCRIPTS_DIR_NAME}/"),
    ]:
        with zipfile.ZipFile(base / zname, "r") as zf:
            assert zf.testzip() is None
            if pref:
                z_sh = [n for n in zf.namelist() if n.startswith(pref) and n.endswith(".sh")]
                assert len(z_sh) == SCRIPTS_COUNT
                for zn in z_sh:
                    m = re.search(r"^# LX06-SCRIPT-VERSION:\s*(\S+)", zf.read(zn).decode("utf-8"), re.M)
                    assert m and m.group(1) == SCRIPT_VERSION
    print(f"  Verified release tree {base}: 9/9 SHA256SUMS + {SCRIPTS_COUNT}/{SCRIPTS_COUNT} scripts ({SCRIPT_VERSION}) + 3/3 ZIPs PASS", flush=True)


def main():
    print(f"=== Packaging {VERSION} (script_version={SCRIPT_VERSION}, prior={PRIOR}) ===", flush=True)
    ota_info = json.loads((STAGE / "assembly.json").read_text(encoding="utf-8"))
    ota_src = STAGE / f"{VERSION}.lx06ota"
    sqfs_src = STAGE / "root.squashfs"
    assert sha256_file(ota_src) == ota_info["sha256"]
    assert sha256_file(sqfs_src) == ota_info["rootfs_sha256"]

    print(f"=== 0. Syncing all {SCRIPTS_COUNT} companion scripts -> {SCRIPT_VERSION} ===", flush=True)
    for sname, ssrc in SCRIPTS:
        assert ssrc.is_file(), f"Missing canonical script: {ssrc}"
        changed = sync_script_version(ssrc, SCRIPT_VERSION, VERSION)
        print(f"  STAMP {sname:24s} -> {SCRIPT_VERSION} ({'updated' if changed else 'already synced'})", flush=True)
    for src, dst in MIRROR_COPIES:
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dst)
        assert sha256_file(src) == sha256_file(dst)

    if OUT_REL.exists():
        raise FileExistsError(OUT_REL)
    OUT_REL.mkdir(parents=True, exist_ok=True)

    # 1. One-click Installer
    print("=== 1. Building LX06Installer package ===", flush=True)
    inst_src = PRIOR_REL / f"LX06Installer-{PRIOR}"
    inst_dst = OUT_REL / f"LX06Installer-{VERSION}"

    def ignore_runtime(_dir, names):
        return [n for n in names if n in ("data","LX06-DouyinLogin.exe","go-qrcode-LICENSE.txt")] if Path(_dir).relative_to(inst_src) == Path(".") else []

    shutil.copytree(inst_src, inst_dst, ignore=ignore_runtime, dirs_exist_ok=True)
    assert not (inst_dst / "data").exists()

    shutil.copy2(BIN_DIR / "LX06Installer.exe", inst_dst / "LX06Installer.exe")
    shutil.copy2(BIN_DIR / "elevhelper.exe", inst_dst / "elevhelper.exe")
    shutil.copy2(sqfs_src, inst_dst / "official-ssh/root.squashfs")

    (inst_dst / "official-ssh/version.txt").write_text(f"{VERSION}\n", encoding="utf-8", newline="\n")
    (inst_dst / "official-ssh/SHA256SUMS.txt").write_text(f"{ota_info['rootfs_sha256']}  root.squashfs\n", encoding="utf-8", newline="\n")
    fw_json = json.loads((inst_dst / "official-ssh/firmware.json").read_text(encoding="utf-8"))
    fw_json["version"] = VERSION
    fw_json["sha256"] = ota_info["rootfs_sha256"]
    fw_json["base_release"] = PRIOR
    fw_json["default_wake_threshold"] = 0.60
    fw_json["rootfs_size"] = ota_info["rootfs_size"]
    fw_json["false_wake_filters"] = ["openwakeword", "official"]
    fw_json["flashed"] = False
    fw_json["acceptance_complete"] = False
    fw_json["keeper_concurrent_jobs"] = 12
    fw_json["wake_model"] = "V5.1-Dual-2000h"
    (inst_dst / "official-ssh/firmware.json").write_text(json.dumps(fw_json, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")

    rel_json = json.loads((inst_dst / "installer-release.json").read_text(encoding="utf-8"))
    rel_json["installer_version"] = VERSION
    rel_json["hardware_install_verified"] = False
    rel_json["firmware_version"] = VERSION
    rel_json["script_version"] = SCRIPT_VERSION
    rel_json["enhanced_firmware_baseline"] = PRIOR
    rel_json["firmware_images"]["official-ssh/root.squashfs"] = {
        "sha256": ota_info["rootfs_sha256"],
        "bytes": ota_info["rootfs_size"],
    }
    (inst_dst / "installer-release.json").write_text(json.dumps(rel_json, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")

    image_audit = dict(ota_info, model="LX06", flavor="official-ssh", hardware_flashed=False)
    (inst_dst / "official-ssh/image-audit.json").write_text(json.dumps(image_audit, indent=2) + "\n", encoding="utf-8")
    (inst_dst / "official-ssh/SOURCE.txt").write_text(f"LX06 1.94.13; {VERSION} enhanced system based on {PRIOR}.\n", encoding="utf-8")
    notes = '请完整解压一键刷机包后运行 LX06Installer.exe。关闭窗口时，尚未识别设备会取消等待，已经开始的刷写在后台继续，结束前请保持 USB 和电源连接。\n小爱-抖音登录工具在「固件升级包和脚本」目录中。解压后运行 LX06-DouyinLogin.exe，无需刷机。工具与 LX06-Upgrade.exe、开始升级.cmd 放在同一层。仅在可信局域网中使用，请核对音箱 IP，并注意保护登录凭据。\n音乐和故事脚本的提示已统一。已安装的脚本需通过 Web88 的脚本维护单独更新。'
    (inst_dst / "README.txt").write_text(
        f"LX06 一键刷机包 {VERSION}\n完整解压后运行 LX06Installer.exe。选择「官方-SSH 增强版」即可使用本版增强固件。\n"
        f"配套脚本共 {SCRIPTS_COUNT} 个，版本为 {SCRIPT_VERSION}。通过 Web88 的脚本维护页上传所需脚本。\n"+notes+"\n", encoding="utf-8")
    (inst_dst / "人工验收.md").write_text(
        f"# {VERSION} 验收状态\n\n已核对增强镜像、设备节点、音频组件清单和 OTA 内容。"
        "已用真机分项验证新版语音模块及配套脚本。尚未在线刷写或执行整机 OTA。\n", encoding="utf-8")
    inherited_note = inst_dst / "GITHUB提交说明.md"
    inherited_note.write_text(
        f"# {VERSION} 构建记录\n\n基于 {PRIOR} 构建，本机合成语音优先按标点停顿，较长的无标点句子会尝试在连接词前断开。数字中的小数点会读作“点”。直接由云端合成的语音仍由对应服务控制。抖音点歌支持搜索页返回的 MP3 整曲音轨，按歌名、歌手和时长筛选。官方小爱播放中重新点歌时，若前一个任务仍在退出，系统会短暂等待。同一轮只交付一次切歌许可，新唤醒会取消等待中的旧请求。小智查询新闻时会核对本轮结果，云端没有取回结果时再请求读取。新闻只使用小智原声。播报用的文本把小数和百分比写成中文，例如 3.05% 读作“百分之三点零五”。日志分行显示“新闻原文”，保留原始数字和来源。豆包能正确识别故事已起播，米家修复了亮度指令后紧接场景时漏执行的问题。"
        "请同步升级固件和所用脚本。校验文件记录每个交付文件的 SHA-256。\n", encoding="utf-8")

    inst_manifest = manifest_for_dir(inst_dst)
    (inst_dst / "文件校验.json").write_text(json.dumps(inst_manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")

    # 2. OTA + Tools + Scripts
    print(f"=== 2. Building OTA + Tools + {SCRIPTS_DIR_NAME} package ===", flush=True)
    ota_dir = OUT_REL / "固件升级包和脚本"
    scripts_dir = ota_dir / SCRIPTS_DIR_NAME
    scripts_dir.mkdir(parents=True, exist_ok=True)

    shutil.copy2(ota_src, ota_dir / f"{VERSION}.lx06ota")
    for exe_name in ("LX06-Upgrade.exe","LX06-DouyinLogin.exe"):
        shutil.copy2(BIN_DIR / exe_name, ota_dir / exe_name)
    for cmd_name in ("开始升级.cmd", "检查连接.cmd"):
        shutil.copy2(PRIOR_REL / "固件升级包和脚本" / cmd_name, ota_dir / cmd_name)
    compat_md = (
        f"# 保留 DATA 升级到 {VERSION}\n\n"
        f"V20261212-rc121 和 {PRIOR} 请通过 Web88「固件升级」上传 .lx06ota，或使用同目录的 Windows 兼容升级工具。"
        "升级写入备用槽，保持供电，等待重启后 Web88 恢复。\n\n"
        "Windows 工具也支持 V20261201.1-rc54 的 boot0 迁移。"
        "完整解压合包后运行「开始升级.cmd」，核对目标音箱、SSH 指纹和当前版本。"
        "可通过「检查连接.cmd」检查网络。\n\n"
        "升级完成后，通过脚本维护页更新所用助手及插件。网络搜索沿用 news_mcp.sh 文件名。先备份原配置，覆盖上传后在助手中选择网络搜索，确认生效后再移除旧天气、万年历脚本。\n"
    )
    (ota_dir / "兼容升级说明.md").write_text(compat_md, encoding="utf-8", newline="\n")

    script_reports = []
    for sname, ssrc in SCRIPTS:
        info = audit_script(sname, ssrc, SCRIPT_VERSION)
        shutil.copy2(ssrc, scripts_dir / sname)
        script_reports.append(info)
        print(f"  SCRIPT {sname:24s} ver={info['script_version']:16s} log={info['log_name']:6s} ext={info['ext_json_bytes']:5d}B", flush=True)

    (scripts_dir / "使用说明.md").write_text(
        f"# LX06 {VERSION} 配套脚本\n\n请先备份配置，在 Web88 脚本维护页上传所需脚本，更新后核对各助手启用的插件。\n\n"
        "抖音点歌支持搜索页返回的 MP3 整曲音轨，按歌名、歌手和时长筛选。官方小爱播放中重新点歌时，若前一个任务仍在退出，系统会短暂等待。同一轮只交付一次切歌许可，新唤醒会取消等待中的旧请求。小智查询新闻时会核对本轮结果，云端没有取回结果时再请求读取。新闻只使用小智原声。播报用的文本把小数和百分比写成中文，例如 3.05% 读作“百分之三点零五”。日志分行显示“新闻原文”，保留原始数字和来源。豆包能正确识别故事已起播，米家修复了亮度指令后紧接场景时漏执行的问题。网络搜索沿用 news_mcp.sh，合并天气、万年历、新闻和资料查询。先覆盖原新闻脚本，选择网络搜索并确认生效，再移除旧天气、万年历脚本。缓存最短 600 秒。\n\n"
        "脚本不含个人登录数据。请保留原有授权，按需在设备端配置。\n", encoding="utf-8")
    (scripts_dir / "文件校验.json").write_text(json.dumps(manifest_for_dir(scripts_dir), ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")

    ota_readme = f"""# LX06 固件升级包与配套脚本（{VERSION}）

## 本版更新

- 固件内置自定义唤醒词和官方小爱的误唤过滤，默认阈值仍为 0.60。请在常用位置复测唤醒效果。
- 音乐和故事优先从点播首页去重续播，再从缓存中选取。故事保留主动重听和已听过滤设置。
- 本机合成语音优先按标点停顿，较长的无标点句子会尝试在连接词前断开。数字中的小数点会读作“点”。直接由云端合成的语音仍由对应服务控制。
- 抖音点歌支持搜索页返回的 MP3 整曲音轨，按歌名、歌手和时长筛选。官方小爱播放中重新点歌时，若前一个任务仍在退出，系统会短暂等待。同一轮只交付一次切歌许可，新唤醒会取消等待中的旧请求。小智查询新闻时会核对本轮结果，云端没有取回结果时再请求读取。新闻只使用小智原声。播报用的文本把小数和百分比写成中文，例如 3.05% 读作“百分之三点零五”。日志分行显示“新闻原文”，保留原始数字和来源。豆包能正确识别故事已起播，米家修复了亮度指令后紧接场景时漏执行的问题。
- 升级前备份配置。OTA 不会替换已安装的用户脚本，升级后请在 Web88 脚本维护中更新所用脚本。
- 含全部 {SCRIPTS_COUNT} 个脚本，脚本版本为 {SCRIPT_VERSION}。

## 包含文件
- `{VERSION}.lx06ota`：在线升级固件包（Web88「固件升级」直接上传，或运行同目录 `开始升级.cmd`）。
- `LX06-DouyinLogin.exe` 为小爱-抖音登录工具。
- `LX06-Upgrade.exe` / `开始升级.cmd` / `检查连接.cmd`：Windows 兼容升级与诊断工具。
- `{SCRIPTS_DIR_NAME}/`：全部 {SCRIPTS_COUNT} 个配套脚本（统一版本 `{SCRIPT_VERSION}`）。
"""
    (ota_dir / "使用说明.md").write_text(ota_readme, encoding="utf-8", newline="\n")
    (ota_dir / "文件校验.json").write_text(json.dumps(manifest_for_dir(ota_dir), ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")

    # 3. ZIP archives
    print("=== 3. Creating & verifying ZIP archives ===", flush=True)
    zip_inst = OUT_REL / f"LX06Installer-{VERSION}.zip"
    zip_ota = OUT_REL / f"LX06OTA-and-Scripts-{VERSION}.zip"
    zip_scripts = OUT_REL / f"LX06Scripts-{VERSION}.zip"
    make_zip(inst_dst, zip_inst, f"LX06Installer-{VERSION}")
    make_zip(ota_dir, zip_ota, "固件升级包和脚本")
    make_zip(scripts_dir, zip_scripts, SCRIPTS_DIR_NAME)

    top_readme = f"""# LX06 完整发布包（{VERSION}）

构建日期：{BUILD_DATE}
基准版本：{PRIOR}
## 本版更新

本机合成语音优先按标点停顿，较长的无标点句子会尝试在连接词前断开。数字中的小数点会读作“点”。直接由云端合成的语音仍由对应服务控制。

抖音点歌支持搜索页返回的 MP3 整曲音轨，按歌名、歌手和时长筛选。官方小爱播放中重新点歌时，若前一个任务仍在退出，系统会短暂等待。同一轮只交付一次切歌许可，新唤醒会取消等待中的旧请求。小智查询新闻时会核对本轮结果，云端没有取回结果时再请求读取。新闻只使用小智原声。播报用的文本把小数和百分比写成中文，例如 3.05% 读作“百分之三点零五”。日志分行显示“新闻原文”，保留原始数字和来源。豆包能正确识别故事已起播，米家修复了亮度指令后紧接场景时漏执行的问题。

升级固件后，请在 Web88 单独更新配套脚本。

## 刷机与抖音登录

{notes}
唤醒模型：V5.1-Dual-2000h（你好小智 + 你好管家，双词默认阈值 0.60）
脚本统一版本：{SCRIPT_VERSION}（共 {SCRIPTS_COUNT} 个脚本，自动跟随系统版本）

## 三个发布文件说明
1. **一键刷机包**：`LX06Installer-{VERSION}.zip`（解压后运行 `LX06Installer.exe`，适用于首次刷机或线刷恢复，已内置最新 `official-ssh/root.squashfs`）
2. **固件升级包和脚本**：`LX06OTA-and-Scripts-{VERSION}.zip`（包含 `{VERSION}.lx06ota`、`LX06-Upgrade.exe`、`LX06-DouyinLogin.exe` 及 `{SCRIPTS_DIR_NAME}/`，适用于已刷机设备直接 OTA 升级）
3. **{SCRIPTS_DIR_NAME}单独包**：`LX06Scripts-{VERSION}.zip`（仅需更新脚本时下载）
"""
    (OUT_REL / "使用说明.md").write_text(top_readme, encoding="utf-8", newline="\n")

    top_files = [
        zip_inst, zip_ota, zip_scripts,
        ota_dir / f"{VERSION}.lx06ota",
        inst_dst / "official-ssh/root.squashfs",
        inst_dst / "LX06Installer.exe",
        inst_dst / "elevhelper.exe",
        ota_dir / "LX06-Upgrade.exe",
        ota_dir / "LX06-DouyinLogin.exe",
    ]
    (OUT_REL / "SHA256SUMS.txt").write_text(
        "\n".join(f"{sha256_file(p)}  {p.relative_to(OUT_REL).as_posix()}" for p in top_files) + "\n",
        encoding="utf-8", newline="\n",
    )

    summary = {
        "version": VERSION,
        "script_version": SCRIPT_VERSION,
        "base_version": PRIOR,
        "build_date": BUILD_DATE,
        "default_wake_threshold": 0.60,
        "wake_model": "V5.1-Dual-2000h",
        "scripts_count": SCRIPTS_COUNT,
        "scripts_dir_name": SCRIPTS_DIR_NAME,
        "ota": ota_info,
        "archives": {p.name: {"bytes": p.stat().st_size, "sha256": sha256_file(p)} for p in (zip_inst, zip_ota, zip_scripts)},
        "windows_tools": {
            p.name: {"bytes": p.stat().st_size, "sha256": sha256_file(p)}
            for p in (inst_dst / "LX06Installer.exe", inst_dst / "elevhelper.exe", ota_dir / "LX06-Upgrade.exe", ota_dir / "LX06-DouyinLogin.exe")
        },
        "scripts": script_reports,
    }
    (OUT_REL / "打包校验.json").write_text(json.dumps(summary, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")

    print("=== 4. Verifying & mirroring to fixed release directory ===", flush=True)
    verify_release_tree(OUT_REL)
    if DL_DST.exists():
        raise FileExistsError(DL_DST)
    shutil.copytree(OUT_REL, DL_DST)
    verify_release_tree(DL_DST)
    print(f"\nALL_RC123_RELEASE_PACKAGE_PASS -> {DL_DST}", flush=True)


if __name__ == "__main__":
    main()
