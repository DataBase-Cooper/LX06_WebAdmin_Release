# LX06 V20261208.1-rc105 源码与打包方式说明

本目录记录 `V20261208.1-rc105`（配套音乐脚本 `V20261208-rc104`）的源码对应关系、ARM/Windows 编译命令、SquashFS/OTA 镜像重打包流程以及完整发布包组装方式。

## 一、核心源码路径对照

| 模块 / 组件 | 仓库相对路径 | 说明 |
| --- | --- | --- |
| Windows 一键刷机工具与提权助手 | `kws/lx06-installer/*.go`、`elevhelper/`、`web/` | Go 1.25+ + WebView2，通过 `-X main.version=V20261208.1-rc105` 注入版本 |
| rc54 保留 DATA 兼容升级工具 | `kws/lx06-installer/scripts/archived-release-recipes/rc105/rc54-migration/` | Go 编译生成 `LX06-Upgrade.exe`，内嵌目标版本、OTA SHA-256 与桥接服务 |
| Web88 页面与后端 | `kws/lx06-installer/hooks/webd/index.html`、`webd.c`、`wake-log-api.inc`、`wake-report-api.inc` | rc105 删除唤醒词「训练」按钮与弹窗，唤醒日志「误唤」提交仅对「你好小智」「你好管家」开放 |
| 误唤上报脚本 | `kws/lx06-installer/hooks/wakeword/wake-report.sh` | 仅允许 `nihao_xiaozhi:negative` / `nihao_guanjia:negative`，经 HTTPS 上报至服务端 |
| 音乐推流与全助手统一压低（方案 B） | `kws/lx06-installer/runtime/music-provider/bili-lite/bilibili-pcm.c`、`bili-pcm-lane.inc`、`bili-title-number.h`、`bilibili-catalog.c` | 对话期间约 13 ms 柔和斜坡静音压低，退出后恢复；支持中/阿/大写数字多变体搜歌 |
| 纯哔哩哔哩音乐脚本 | `kws/lx06-installer/runtime/model-adapter/online_music_mcp.sh` | `V20261208-rc104`：移除洛雪/抖音，并发搜歌+流式预检+即时停任务回收+108 首种子 TSV 缓存 |
| 内存与 zram 优化 | `kws/lx06-installer/hooks/robust/lx06-zram.c` | 48 MiB zram、`mem_limit=16 MiB`、`vm.swappiness=30` |
| 会话与灯光保护 | `kws/lx06-installer/hooks/xiaoai/session-run.c`、`stock-led-guard.inc`、`native-wake-bridge.c` | TTS broker 与冷启动/对话唤醒灯光保护 |
| 小智客户端源码 | `kws/scratch/xz-client-rewrite/` | ARMhf 编译后嵌入 `xz_watch.sh`（`V20261206-rc237`） |
| 豆包客户端源码 | `kws/lx06-installer/runtime/doubao/` | ARMhf 编译后嵌入 `doubao_watch.sh`（`V20261206-rc192`） |
| 九个最新已封装脚本 | `kws/lx06-installer/scripts/examples/user-scripts/V20261208.1-rc105/` | 已校验纯 LF 行尾、Web88 版本声明与零隐私凭据 |

## 二、完整打包方式

### 1. 编译 Windows 一键刷机工具与提权助手

```powershell
Set-Location kws/lx06-installer
go vet ./...
go build -trimpath "-ldflags=-s -w -H=windowsgui -X main.version=V20261208.1-rc105 -X main.buildDate=2026-12-08" -o build/LX06Installer.exe .
go build -trimpath "-ldflags=-s -w -H=windowsgui" -o build/elevhelper.exe ./elevhelper
# 校验版本号输出
Start-Process -FilePath build\LX06Installer.exe -ArgumentList '-version' -Wait -NoNewWindow -RedirectStandardOutput build\ver.txt
Get-Content build\ver.txt
```

### 2. 编译 rc54 兼容升级工具（`LX06-Upgrade.exe`）

```powershell
Set-Location kws/lx06-installer/scripts/archived-release-recipes/rc105/rc54-migration
go test ./...
go build -trimpath "-ldflags=-s -w" -o LX06-Upgrade.exe .
```

### 3. Linux / WSL 交叉编译 ARM 设备端组件

先从基线增强镜像提取目标运行库（ARM hard-float、glibc 2.25、OpenSSL 1.0）：

```bash
python3 kws/lx06-installer/scripts/extract_release_libraries.py \
  --image /path/to/official-ssh/root.squashfs \
  --output "$PWD/build/lx06-arm-libs"
export LX06_LIB="$PWD/build/lx06-arm-libs"
export LX06_SYSROOT_LIB="$LX06_LIB" LX06_LEGACY_LIB="$LX06_LIB" LEGACY_LIB_DIR="$LX06_LIB"
```

按需编译设备端组件（`bilibili-pcm`、`lx06-zram`、`lx06webd`、`session-run`）：

```bash
cd kws/lx06-installer
# 1) 音乐推流播放器（方案 B 统一柔和静音压低）
arm-linux-gnueabihf-gcc -O2 -Wall -Wextra \
  -o build/bilibili-pcm runtime/music-provider/bili-lite/bilibili-pcm.c -lpthread -lm
# 2) zram 内存配置工具
arm-linux-gnueabihf-gcc -O2 -Wall -Wextra -static -o build/lx06-zram hooks/robust/lx06-zram.c
# 3) Web88 / 会话控制组件
bash scripts/build_processed_mic.sh
LX06_TLS_PREFIX=/path/to/arm-openssl-1.0 LX06_FW_VERSION=V20261208.1-rc105 \
  bash scripts/build_webd_standalone.sh build/lx06webd
```

### 4. 重打包 SquashFS 与 `.lx06ota` 固件升级包

关键要求：
- 必须保留 `/dev/console` 字符设备节点（`-p "dev d 755 0 0" -p "dev/console c 600 0 0 5 1"`），缺失会导致无法开机；
- 压缩参数：`-comp xz -b 524288 -Xbcj arm,armthumb -tailends -no-xattrs -no-exports -all-root`；
- 同步刷新镜像内的 `/lx06-firmware-version`、`/usr/lib/lx06/native-audio.sha256` 与 `/usr/lib/lx06/wake-stack.json`；
- 根文件系统大小不得超过系统槽安全预算（40 MiB - 256 KiB = 41,680,896 字节）。

从经过校验的 `V20261208.1-rc104.lx06ota` 一键重打包本版 OTA：

```bash
cd kws/lx06-installer/scripts/archived-release-recipes/rc105
sudo python3 rebuild-ota.py /path/to/V20261208.1-rc104.lx06ota ./V20261208.1-rc105.lx06ota
python3 ../../../online_upgrade_package.py verify ./V20261208.1-rc105.lx06ota
```

### 5. 组装完整发布包（一键刷机包 + 固件升级包与脚本合目录）

参考同目录下的 `package-release.py`：
1. 将新编译的 `LX06Installer.exe`、`elevhelper.exe` 与 `root.squashfs` 放入 `LX06Installer-V20261208.1-rc105/`（同步更新 `official-ssh/firmware.json`、`official-ssh/image-audit.json`、`official-ssh/SHA256SUMS.txt`、`official-ssh/version.txt`、`installer-release.json` 及 `文件校验.json`），打包为 `LX06Installer-V20261208.1-rc105.zip`。
2. 在 `固件升级包和脚本/` 目录中放入 `V20261208.1-rc105.lx06ota`、`LX06-Upgrade.exe`、`开始升级.cmd`、`检查连接.cmd`、`兼容升级说明.md`、`使用说明.md` 与 `九个配套脚本/`（含全部 9 个最新 `.sh` 与 `文件校验.json`），同时生成 `LX06OTA-and-Scripts-V20261208.1-rc105.zip` 与 `LX06Scripts-V20261208.1-rc105.zip`。
3. 生成总 `SHA256SUMS.txt` 与 `打包校验.json`，并对每个 ZIP 执行 `ZipFile.testzip()` 与逐成员 SHA-256 校验。
4. 公开仓库发布前必须执行隐私审计，确保源码、ZIP 成员、脚本内嵌 `.gz` 载荷与解压后的 SquashFS 均不包含个人凭据、密钥、私有服务器信息或用户数据。

## 三、本版产物校验值

- `V20261208.1-rc105.lx06ota`：`ea542913fa41d5b7fc688442f43d6b31d3978434bf5a59022bf000ac549d3ac8`（45,854,720 字节）
- `LX06Installer-V20261208.1-rc105.zip`：`306e5410a1c8a622e650a0d7671b183281c30d85f1d77b69214c737d6df93849`（131,155,356 字节）
- `LX06OTA-and-Scripts-V20261208.1-rc105.zip`：`cebbf87fa2e69fad0052f78c1a1043a03f1afad08ab351a1f58ad82262156d2c`（48,834,652 字节）
- `LX06Scripts-V20261208.1-rc105.zip`：`b313c85b4636a455fec7d1c7a6c310413fdac83c574bb6530957d730510241e0`（467,734 字节）
