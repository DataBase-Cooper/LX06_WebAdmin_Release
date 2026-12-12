# LX06 一键刷机与 Web88

## V20261212-rc123 源码

适用于小爱音箱 Pro LX06。可直接浏览下表中的源码，也可以用 GitHub 的 **Code → Download ZIP** 下载仓库。此次更新提供源码和 12 个可直接导入 Web88 的配套脚本。下方 rc105 的刷机包和固件仅供旧版使用。

| 模块 | 源码与说明 |
| --- | --- |
| Windows 工具 | [一键刷机和设备管理](kws/lx06-installer) · [升级工具](kws/lx06-installer/scripts/archived-release-recipes/rc123/windows) · [小爱-抖音登录工具](kws/lx06-installer/cmd/douyin-login-rc115-ui) |
| Web88 和设备端 | [管理页面及服务](kws/lx06-installer/hooks/webd) · [运行时与音源](kws/lx06-installer/runtime) · [小智客户端](kws/scratch/xz-client-rewrite) |
| Web88 脚本 | [12 个配套脚本及校验文件](kws/lx06-installer/scripts/examples/user-scripts/V20261212-rc123) · [更新和安装说明](kws/lx06-installer/scripts/examples/user-scripts/V20261212-rc123/使用说明.md) |
| 构建和校验 | [Windows 编译与测试、固件构建依赖](kws/lx06-installer/scripts/archived-release-recipes/rc123/README.md) · [源码文件清单](source-manifest.json) · [第三方组件](NOTICE.md) |

首次使用请修改设备出厂密码。仅在可信局域网内向自己的音箱同步登录信息。请勿把 Cookie、账号密码或含登录信息的日志发到公开讨论区。

## 历史下载 · V20261208.1-rc105

历史版本 **V20261208.1-rc105**（真机实测通过），适用于小爱音箱 Pro LX06。[GitHub Release](https://github.com/DataBase-Cooper/LX06_WebAdmin_Release/releases/tag/V20261208.1-rc105)

- [Windows 一键刷机包](https://github.com/DataBase-Cooper/LX06_WebAdmin_Release/releases/download/V20261208.1-rc105/LX06Installer-V20261208.1-rc105.zip)
- [Web88 固件升级包](https://github.com/DataBase-Cooper/LX06_WebAdmin_Release/releases/download/V20261208.1-rc105/V20261208.1-rc105.lx06ota)
- [九个配套脚本](https://github.com/DataBase-Cooper/LX06_WebAdmin_Release/releases/download/V20261208.1-rc105/LX06Scripts-V20261208.1-rc105.zip)
- [固件与脚本合包（含 rc54 兼容工具）](https://github.com/DataBase-Cooper/LX06_WebAdmin_Release/releases/download/V20261208.1-rc105/LX06OTA-and-Scripts-V20261208.1-rc105.zip)
- [SHA-256 校验文件](https://github.com/DataBase-Cooper/LX06_WebAdmin_Release/releases/download/V20261208.1-rc105/SHA256SUMS.txt)

[本版更新与下载说明](downloads/V20261208.1-rc105/README.md) · [九个脚本详细介绍、用途与功能手册](docs/SCRIPT_REFERENCE.md) · [编译与打包完整指南](docs/BUILD.md) · [本版源码与构建食谱](kws/lx06-installer/scripts/archived-release-recipes/rc105/README.md)

## 版本亮点（V20261208.1-rc105）

- **全 6 助手统一柔和静音压低音乐**：播放音乐期间唤醒小爱同学、豆包、小智、ChatGPT、Grok、DeepSeek 任一助手时，自动约 13 ms 柔和静音压低并切至对话灯效，退出后恢复音量与呼吸灯。
- **纯哔哩哔哩音乐引擎（`online_music_mcp.sh` `V20261208-rc104`）**：移除洛雪/抖音，专注哔哩哔哩音源；支持中/阿/大写数字多变体并发搜歌、流式预检与即时停任务回收、安装自动初始化 108 首种子 TSV 缓存、随机播放与歌单自动连播、全部 5 项切歌/循环/停止后退小智开关。
- **内存与唤醒治理**：`lx06-zram` 优化为 48 MiB / `mem_limit=16 MiB` / `swappiness=30`；删除 Web88 唤醒词「训练」按钮，唤醒日志「误唤」提交限定为「你好小智」「你好管家」。

## 历史版本

- [rc84 历史下载](downloads/V20261206.1-rc84/README.md) · [rc45 历史下载](downloads/V20261127.8-rc45)
