"""Package the V20261208.1-rc105 release (one-click installer + combined OTA & scripts folder + zips + manifests)."""
from pathlib import Path, PurePosixPath
import hashlib, json, re, shutil, sys, tempfile, zipfile

stage = Path(__file__).resolve().parent
build = stage.parent
version = "V20261208.1-rc105"
prior = "V20261208.1-rc97"
base_ota_version = "V20261208.1-rc104"
title = "文件校验.json"
scripts_dir_name = "九个配套脚本"
ota_scripts_dir_name = "固件升级包和脚本"
release = build / "releases"
base_release_dir = release / prior
base = base_release_dir / ("LX06Installer-" + prior)
destination = release / version
assert not destination.exists(), f"Destination already exists: {destination}"

sys.path.insert(0, str(build.parent / "scripts"))
from online_upgrade_package import verify


def read(path):
    return json.loads(path.read_bytes())


def file_record(path):
    with path.open("rb") as stream:
        return {"sha256": hashlib.file_digest(stream, "sha256").hexdigest(), "bytes": path.stat().st_size}


def put(path, value):
    if not isinstance(value, str):
        value = json.dumps(value, ensure_ascii=False, indent=2) + "\n"
    path.write_text(value, encoding="utf-8", newline="\n")


def paths(folder):
    return {
        p.relative_to(folder).as_posix(): p
        for p in folder.rglob("*")
        if p.is_file() and p.relative_to(folder).as_posix() != title
    }


def records(mapping):
    return {name: file_record(path) for name, path in sorted(mapping.items())}


def manifest(folder, files, **metadata):
    guide = folder / title
    put(guide, dict(version=version, files=records(files), **metadata))
    return {**files, title: guide}


def archive(path, files, expected):
    with zipfile.ZipFile(path, "x", compression=zipfile.ZIP_DEFLATED, compresslevel=4) as out:
        for key, source in sorted(files.items()):
            out.write(source, key)
    with zipfile.ZipFile(path) as out:
        assert out.testzip() is None, f"CRC failure in {path}"
        entries = out.infolist()
        names = [e.filename for e in entries]
        assert len(names) == len(set(n.casefold() for n in names))
        assert all(
            not PurePosixPath(n).is_absolute() and ".." not in PurePosixPath(n).parts and "\\" not in n
            for n in names
        )
        assert set(names) == files.keys()
        actual = {}
        for member in entries:
            with out.open(member) as stream:
                actual[member.filename] = {
                    "sha256": hashlib.file_digest(stream, "sha256").hexdigest(),
                    "bytes": member.file_size,
                }
        assert actual.pop(title) == file_record(files[title])
        assert actual == expected == json.loads(out.read(title))["files"]
    return dict(file_record(path), members_verified=len(entries))


# 1. Verify rc105 OTA and rootfs
checks = read(stage / "assembly.json")
ota_name = version + ".lx06ota"
ota_file = stage / ota_name
ota = verify(ota_file)
assert ota["version"] == version
assert file_record(ota_file)["sha256"] == checks["sha256"]
assert file_record(stage / "root.squashfs") == {
    "sha256": ota["rootfs_sha256"],
    "bytes": int(ota["rootfs_size"]),
}
assert int(ota["rootfs_size"]) <= 41943040 and int(ota["kernel_size"]) == 6 * 1024 * 1024

wake_report_sha = file_record(stage / "wake-report.sh")["sha256"]
checks_enriched = dict(
    checks,
    dev_console="5,1",
    boot_diag_delay_seconds=75,
    boot_diag_blocks_startup=False,
    wake_report_sha256=wake_report_sha,
    system_slot_budget=41943040,
    flavor="official-ssh",
    hardware_flashed=True,
)

# 2. Verify base rc97 installer integrity
before = read(base / title)["files"]
assert records(paths(base)) == before, "Base rc97 installer checksum mismatch"

# 3. Verify freshly compiled Windows binaries for rc105
win = stage / "installer-windows"
assert (win / "version-check.txt").read_text(encoding="utf-8").strip() == version
extras = stage / "windows"
migration = extras / "LX06-Upgrade.exe"
bridge = (extras / "rc54-bridge-webd").read_bytes()
bridge_sha = hashlib.sha256(bridge).hexdigest()
assert bridge_sha == "c02685fb6d6346c4929eeb2d1887105d86fdb1547fa26953453c3b70b767bfaa"
binary = migration.read_bytes()
assert binary[:2] == b"MZ" and bridge in binary
assert all(x.encode() in binary for x in (version, checks["sha256"], bridge_sha))

# 4. Collect and verify latest 9 scripts (8 from rc97 + latest online_music_mcp.sh V20261208-rc104)
rc97_scripts = base_release_dir / scripts_dir_name
latest_music = build / "rc104-uniform-duck" / "online_music_mcp.sh"
script_names = [
    "chatgpt_account.sh",
    "deepseek_account.sh",
    "doubao_watch.sh",
    "grok_account.sh",
    "mcp_task_watch.sh",
    "mijia_mcp.sh",
    "online_music_mcp.sh",
    "open-door.sh",
    "xz_watch.sh",
]
script_sources = {}
versions = {}
for name in script_names:
    src = latest_music if name == "online_music_mcp.sh" else (rc97_scripts / name)
    raw = src.read_bytes()
    assert b"\r" not in raw, f"CRLF detected in {name}"
    m = re.search(rb"^#\s*LX06-SCRIPT-VERSION:\s*([A-Za-z0-9._-]+)\s*$", raw, re.MULTILINE)
    assert m, f"Missing LX06-SCRIPT-VERSION in {name}"
    ver = m.group(1).decode("ascii")
    assert re.fullmatch(r"V\d{8}-rc\d+", ver), f"Web88 incompatible version {ver} in {name}"
    script_sources[name] = src
    versions[name] = ver

assert versions["online_music_mcp.sh"] == "V20261208-rc104"

howto = f"""# LX06 {version} 发布包

## 目录说明

- `LX06Installer-{version}/` 及 `LX06Installer-{version}.zip`：Windows 一键线刷包（已集成最新 `{version}` 增强版固件）。请先完整解压再运行 `LX06Installer.exe`，选择「官方-SSH 增强版」。
- `{ota_scripts_dir_name}/` 及 `LX06OTA-and-Scripts-{version}.zip`：**固件升级包与最新 9 个配套脚本合目录**，包含：
  - `{ota_name}`：Web88 在线升级固件包（保留配网、账号和设置时，请保持「清空 DATA」未勾选）。
  - `{scripts_dir_name}/`：最新 9 个配套脚本（在 Web88「脚本维护」中上传更新）。
  - `LX06-Upgrade.exe`、`开始升级.cmd`、`检查连接.cmd`、`兼容升级说明.md`：rc54 保留 DATA 兼容升级工具。
- `LX06Scripts-{version}.zip`：最新 9 个配套脚本单独压缩包。

## 本版更新要点（{version}，真机实测通过）

1. **唤醒词管理与误唤上报治理（rc105）**：
   - 删除 Web88「唤醒词管理」中的「训练」按钮与弹窗。
   - Web88「唤醒日志」仅对「你好小智」「你好管家」提供「误唤」提交按钮，不再允许对「小爱同学」误唤提交。
   - 固件 `/usr/lib/lx06/wake-report.sh` 同步限制仅允许提交 `nihao_xiaozhi` / `nihao_guanjia` 负样本，并修复旧版 `sed`/`curl` 鉴权头格式问题。
   - 服务端按唤醒词分目录保存样本，并按 Cloudflare 真实源 IP 实施每日 20 条限流。
2. **全助手统一柔和静音压低音乐（rc104）**：
   - 播放音乐期间唤醒小爱同学、豆包、小智、ChatGPT、Grok、DeepSeek 任一助手时，`bilibili-pcm` 统一采用约 13 ms 柔和斜坡静音压低（退出对话后柔和恢复音量与呼吸灯），全 6 助手对话流畅不卡顿、不串音。
3. **纯哔哩哔哩音乐引擎与缓存/内存优化（rc102–rc104）**：
   - `online_music_mcp.sh` 升级至 `{versions["online_music_mcp.sh"]}`：去除洛雪与抖音线路，专注哔哩哔哩音源；支持中文/阿拉伯/大写数字歌名并发多变体搜歌与流式预检，起播或切歌时立即终止未完成搜歌/预检/下一首预载并回收资源。
   - 修复随机播放和歌单自然播完自动连播；安装/启动时自动初始化 `/data/lx06/online-music`（0700）与内嵌 108 首种子缓存 `bili-track-ids-v1.tsv`（0600），日志明确记录缓存命中/未命中/写入。
   - 恢复全部 5 个切歌/停止/循环「命令后结束小智对话」开关与官方点歌开关，修复 Web88 版本号识别。
   - `lx06-zram` 优化为 48 MiB / `mem_limit=16 MiB` / `vm.swappiness=30`，释放更多可用物理内存。
   - 全部 9 个脚本已核查均以 `root` 运行且无只读目录写入。

## 配套脚本版本一览

| 文件 | 版本 | 用途 |
| --- | --- | --- |
| online_music_mcp.sh | {versions["online_music_mcp.sh"]} | 纯哔哩哔哩点歌、数字多变体搜歌、TSV 缓存、切歌与歌单 |
| xz_watch.sh | {versions["xz_watch.sh"]} | 小智对话、问候语和 MCP |
| doubao_watch.sh | {versions["doubao_watch.sh"]} | 豆包语音对话 |
| deepseek_account.sh | {versions["deepseek_account.sh"]} | DeepSeek 账号和语音对话 |
| chatgpt_account.sh | {versions["chatgpt_account.sh"]} | ChatGPT 账号和语音对话 |
| grok_account.sh | {versions["grok_account.sh"]} | Grok 账号和语音对话 |
| mijia_mcp.sh | {versions["mijia_mcp.sh"]} | 米家设备控制及状态查询 |
| mcp_task_watch.sh | {versions["mcp_task_watch.sh"]} | MCP 定时任务 |
| open-door.sh | {versions["open-door.sh"]} | 用户配置专用门控设备后调用 |
"""

bridge_note = f"""# rc54 保留 DATA 兼容升级到 {version}

适用于 Windows 10/11 x64、官方-SSH 增强版 V20261201.1-rc54、实际运行槽 boot0。现有管理员密码需可登录 root SSH89 和 Web88，设备需支持 SSH 本地转发。

- 常见分区为 boot0 6 MiB、boot1 6 MiB 或 6.25 MiB、system0 40.25 MiB、system1 40 MiB，擦除块 128 KiB。工具识别 board_id 3、5、6 和 10。
- board_id=1 要求 boot1 6 MiB、设备树 xiaomi_lx06_v01、DATA 0x013c0000 字节，并核对原启动槽内容。工具会检查实际布局。
- 完整解压合包或直接进入「{ota_scripts_dir_name}」目录，双击「开始升级.cmd」，输入局域网 IP，核对 SSH 指纹和源版本。保持供电和网络，直到工具确认 {version}、boot1 和 Web88 恢复访问。该流程保留 DATA。
- 出现异常时，可运行「检查连接.cmd」并保留同目录「升级日志-*.txt」。
"""

names = {
    "installer": "LX06Installer-" + version + ".zip",
    "scripts": "LX06Scripts-" + version + ".zip",
    "combined": "LX06OTA-and-Scripts-" + version + ".zip",
}

with tempfile.TemporaryDirectory(dir=release, prefix=".packing-rc105-") as tmp:
    work = Path(tmp)
    out = work / version
    out.mkdir()

    # A. One-click installer directory
    installer = out / ("LX06Installer-" + version)
    shutil.copytree(base, installer, ignore=shutil.ignore_patterns(title))
    for name in ("LX06Installer.exe", "elevhelper.exe"):
        assert (win / name).read_bytes()[:2] == b"MZ"
        shutil.copyfile(win / name, installer / name)

    enhanced = installer / "official-ssh"
    shutil.copyfile(stage / "root.squashfs", enhanced / "root.squashfs")
    root = file_record(enhanced / "root.squashfs")
    metadata = read(enhanced / "firmware.json")
    metadata.update(
        version=version,
        base_release=base_ota_version,
        sha256=root["sha256"],
        acceptance_complete=True,
        flashed=True,
        user_scripts_included=False,
    )
    put(enhanced / "firmware.json", metadata)
    put(enhanced / "version.txt", version + "\n")
    put(enhanced / "SOURCE.txt", f"Vendor LX06 1.94.13; enhanced {base_ota_version} base.\n")
    put(enhanced / "SHA256SUMS.txt", f"{root['sha256']}  {root['bytes']}  root.squashfs\n")
    put(enhanced / "image-audit.json", checks_enriched)

    rel_meta = read(installer / "installer-release.json")
    rel_meta.update(
        installer_version=version,
        firmware_version=version,
        enhanced_firmware_baseline=base_ota_version,
        hardware_install_verified=True,
    )
    rel_meta["firmware_images"]["official-ssh/root.squashfs"] = root
    put(installer / "installer-release.json", rel_meta)
    put(installer / "README.txt", howto)
    put(installer / "人工验收.md", howto)
    put(
        installer / "GITHUB提交说明.md",
        f"""# {version} 提交说明

完整安装器包含 Windows 刷机程序、提权组件、USB 驱动和三个镜像目录。配套脚本独立提供。

- 增强版根文件系统 SHA-256 为 `{root['sha256']}`。
- OTA SHA-256 为 `{checks['sha256']}`。
- 系统镜像以 {base_ota_version} 为基线，删除唤醒词训练按钮并将误唤提交限定为「你好小智」「你好管家」；同步包含 rc102–rc104 全部音频静音压低、zram 内存优化及纯哔哩哔哩音乐脚本支持。
- 已在真机 LX06（boot1）实测通过。
""",
    )

    install_files = paths(installer)
    install_records = records(install_files)
    assert install_records.keys() == before.keys()
    replaceable = {
        "LX06Installer.exe",
        "elevhelper.exe",
        "README.txt",
        "人工验收.md",
        "GITHUB提交说明.md",
        "installer-release.json",
    }
    assert all(
        install_records[name] == record
        for name, record in before.items()
        if name not in replaceable and not name.startswith("official-ssh/")
    )
    assert {
        "official/root.squashfs",
        "official-hooked/root.squashfs",
        "official-ssh/root.squashfs",
    } <= install_files.keys()
    installer_mapping = manifest(
        installer, install_files, user_scripts_included=False, acceptance_complete=True
    )

    # B. Combined folder: 固件升级包和脚本/ (OTA + upgrade tools + 九个配套脚本/)
    ota_and_scripts = out / ota_scripts_dir_name
    ota_and_scripts.mkdir()
    shutil.copyfile(ota_file, ota_and_scripts / ota_name)
    shutil.copyfile(migration, ota_and_scripts / migration.name)
    put(ota_and_scripts / "使用说明.md", howto)
    put(ota_and_scripts / "兼容升级说明.md", bridge_note)
    for name, option in (("开始升级.cmd", ""), ("检查连接.cmd", " --diagnose")):
        (ota_and_scripts / name).write_bytes(
            f'@echo off\r\ncd /d "%~dp0"\r\n"%~dp0LX06-Upgrade.exe"{option}\r\npause\r\n'.encode("ascii")
        )

    scripts_folder = ota_and_scripts / scripts_dir_name
    scripts_folder.mkdir()
    for name in sorted(script_sources):
        shutil.copyfile(script_sources[name], scripts_folder / name)
    scripts_source = paths(scripts_folder)
    scripts_mapping = manifest(
        scripts_folder, scripts_source, script_versions=versions, account_state_included=False
    )

    # Generate combined manifest inside 固件升级包和脚本/
    combined_files = paths(ota_and_scripts)
    combined_records = records(combined_files)
    combined_mapping = manifest(
        ota_and_scripts, combined_files, script_versions=versions, account_state_included=False
    )

    # Root README
    put(out / "使用说明.md", howto)

    # C. Build & verify all 3 zip archives
    artifacts = {
        names["installer"]: archive(out / names["installer"], installer_mapping, install_records),
        f"{ota_scripts_dir_name}/{ota_name}": file_record(ota_and_scripts / ota_name),
        names["scripts"]: archive(out / names["scripts"], scripts_mapping, records(scripts_source)),
        names["combined"]: archive(out / names["combined"], combined_mapping, combined_records),
    }
    assert artifacts[f"{ota_scripts_dir_name}/{ota_name}"] == file_record(ota_file)

    put(
        out / "SHA256SUMS.txt",
        "".join(f"{data['sha256']}  {name}\n" for name, data in artifacts.items()),
    )
    put(
        out / "打包校验.json",
        dict(
            firmware_version=version,
            script_versions=versions,
            artifacts=artifacts,
            assembly=checks_enriched,
            hardware_verified=True,
        ),
    )

    out.rename(destination)

print(json.dumps({"folder": str(destination), "artifacts": artifacts}, ensure_ascii=False, indent=2))
