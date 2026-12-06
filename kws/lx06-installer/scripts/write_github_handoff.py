"""Write the release-root GitHub handoff before indexing a new package.

--sidecar is only for an already-published local directory. It leaves the
historical manifest and ZIP untouched; future builds include this file in both.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path


def digest(path: Path) -> str:
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def render(release: Path, sidecar: bool = False) -> str:
    metadata = json.loads((release/'official-ssh/firmware.json').read_text('utf-8'))
    version = metadata['version']
    assert release.name == 'LX06Installer-'+version, 'release/version mismatch'
    required = ('LX06Installer.exe', 'elevhelper.exe',
                'flash-tool/bin/update.exe', 'flash-tool/drivers/WorldCup_Device.inf',
                'official/root.squashfs', 'official-ssh/root.squashfs')
    missing = [name for name in required if not (release/name).is_file()]
    if missing:
        raise ValueError('incomplete installer: '+', '.join(missing))
    note = ('**本文件是 rc14 发布后的本地侧车说明，不在已发布 ZIP 或旧 `文件校验.json` 中；旧资产和标签保持不变。**\n\n'
            if sidecar else
            '**本文件在本版发布清单与完整安装器 ZIP 中；发布前必须核对其哈希。**\n\n')
    return f'''# GitHub 提交与发布交接 - {version}

{note}本地目录是**个人完整版**，可能含豆包 Key、小智连接、门控密码和录音。**不要把整个目录上传到 GitHub。** GitHub 使用单独生成的无个人脚本完整版 ZIP。仓库：`DataBase-Cooper/LX06_XiaoAI_WebAdmin`；当前分支 `main`。仓库保持现有可见性，不自行改公开权限。

## 本版必须提交什么

1. **源码进 Git**：从开发目录 `kws/lx06-installer/` 的安装器 Go、`web/`、`hooks/`、`runtime/`、`scripts/`、`tools/`、`tests/`、`patches/`、通用资源和必要说明；小智源码 `kws/scratch/xz-client-rewrite/`；历史 Embedding `kws/lwake-c/`；通用部署生成器 `kws/webdeploy166/`。每版脱敏脚本源码也提交到 `kws/lx06-installer/scripts/examples/user-scripts/{version}/`；API Key、小智私人地址/令牌和门控资料只能是占位符。不要把真实脚本目录复制进 GitHub，使用 `scripts/export_github.py` 白名单和脱敏检查。
2. **文档进 Git**：中英文 README、`AGENTS.md`、`CHANGELOG.md`、`docs/`、`source-manifest.json`、`releases/release-{version}.json`。先写清本版改动、官方包改了什么和原因、测试结果及未验项。检查 `git status --short` 和 `git diff --check`；不要遗漏改动源码或对应的清单哈希。
3. **成品进 GitHub Release**：`LX06Installer-{version}-GitHub.zip`（可直接解压使用的完整安装器）、`LX06Firmware-{version}-GitHub.zip`（独立固件）、`SHA256SUMS.txt` 和本版 Release notes。不能只上传 EXE 或固件 ZIP。现有标签和资产不可覆盖；新功能应使用新版本号。

公开安装器必须有 `LX06Installer.exe`、`elevhelper.exe`、`flash-tool/` 全部驱动和刷机工具、`official/` 与 `official-ssh/` 镜像及元数据、`tools/`、说明和 `文件校验.json`。以下是当前本地输入的 SHA256，供比对，**不是公开 ZIP 的 SHA**：

| 本地输入 | SHA256 |
| --- | --- |
| `LX06Installer.exe` | `{digest(release/'LX06Installer.exe')}` |
| `elevhelper.exe` | `{digest(release/'elevhelper.exe')}` |
| `official/root.squashfs` | `{digest(release/'official/root.squashfs')}` |
| `official-ssh/root.squashfs` | `{digest(release/'official-ssh/root.squashfs')}` |

## 绝不能提交

真实 `用户脚本/` 及其模板、豆包 API Key、小智私人连接/令牌、门控手机号/密码/设备标识、`data/` 日志和 WebView 缓存、录音/模型、设备身份与备份、`keys/`、`devlib/`、测试私有证据。Git 仅跟踪逐版脱敏的脚本副本；不得从个人目录复制真实值。公开固件本身保留必要的厂商系统文件，但不要额外上传原厂 dump。个人上传脚本不随 GitHub ZIP 发布。

## 下一位 AI 的执行顺序

1. 读仓库 `AGENTS.md`、`docs/AI_HANDOFF.md`、`docs/DEVELOPMENT.md`、`docs/TESTING.md`；再读本版 `人工验收.md`、`image-audit.json` 和 `文件校验.json`。区分已通过、待人工验收与历史记录。
2. 在原开发项目改源码，跑相关回归。构建新版本并验证本地完整 ZIP、全部镜像 SHA、ARM ABI 和每个清单成员；不要自动刷设备或清 DATA。
3. 用 `scripts/export_github.py --project <Git仓库路径> --artifacts <全新公开产物目录> --version {version}` 导出。这个脚本需要本地个人基线作敏感值拦截；干净克隆不能直接运行。确认本版脱敏脚本目录已导出，公开 ZIP 不含用户脚本和运行时 `data/`。
4. 对公开源码、两个 ZIP 每个成员及解包后的固件运行 `tools/audit_public_release.py`；核对 `source-manifest.json` 与 Git 暂存的源码字节，核对远端 Release 资产的完整 SHA256。
5. 提交并推送源码与文档，再建立对应新标签和 Release 上传**完整安装器 ZIP**、独立固件 ZIP、校验文件。发布说明列出具体修改、测试边界和未完成的真人/设备验收。不要挪动旧标签或覆盖旧包。

本版固件 `acceptance_complete={str(metadata.get('acceptance_complete', False)).lower()}`。当前设备是否实际刷入、是否清 DATA、真人声学及大 DID 故障机云端恢复，应以本版验收记录为准，不能从打包成功推断。
'''


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('release', type=Path)
    parser.add_argument('--sidecar', action='store_true')
    args = parser.parse_args()
    release = args.release.resolve()
    target = release/'GITHUB提交说明.md'
    if target.exists():
        raise SystemExit('handoff already exists; preserve release: '+str(target))
    target.write_text(render(release, args.sidecar), encoding='utf-8', newline='\n')
    print(target)


if __name__ == '__main__':
    main()
