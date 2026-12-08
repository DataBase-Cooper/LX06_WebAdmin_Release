# LX06 V20261208.1-rc105

适用于小爱音箱 Pro LX06，已在真机（`boot1`）实测通过。

## 本版更新要点（相对 rc84 汇总至 rc105）

- **唤醒词管理与误唤上报治理（rc105）**：
  - 删除 Web88「唤醒词管理」中的「训练」按钮与弹窗。
  - Web88「唤醒日志」仅针对「你好小智」「你好管家」显示「误唤」提交按钮，不再允许对「小爱同学」误唤提交。
  - 固件 `/usr/lib/lx06/wake-report.sh` 同步限制仅允许提交 `nihao_xiaozhi` / `nihao_guanjia` 负样本，并修复旧版 `sed`/`curl` 鉴权头格式问题。
- **全助手统一方案 B 柔和静音压低音乐（rc104）**：
  - 播放音乐期间唤醒小爱同学、豆包、小智、ChatGPT、Grok、DeepSeek 任一助手时，`bilibili-pcm` 统一采用约 13 ms 柔和斜坡静音压低并切对话灯效；退出对话后平滑恢复音量与呼吸灯。6 大助手对话均流畅不卡顿、不串音。
- **纯哔哩哔哩音乐引擎与资源优化（rc102–rc104）**：
  - `online_music_mcp.sh` 升级至 `V20261208-rc104`：移除洛雪与抖音线路，专注哔哩哔哩音源；支持中文/阿拉伯/大写数字歌名多变体并发搜索与流式预检；起播或切歌时立即终止未完成搜索/预检/下一首预载并回收资源。
  - 修复随机播放与歌单播完自动连播；安装/启动时自动初始化 `/data/lx06/online-music`（`0700`）及 108 首种子缓存 `bili-track-ids-v1.tsv`（`0600`），日志清晰显示缓存命中/未命中/写入。
  - 恢复全部 5 项切歌/停止/循环「命令后结束小智对话」开关与小爱点歌开关，修复 Web88 版本号识别。
  - `lx06-zram` 优化为 48 MiB / `mem_limit=16 MiB` / `vm.swappiness=30`，提升系统可用内存余量。
- **启动与灯光稳定性（rc97–rc101）**：
  - 保留 `/dev/console` 节点与后台诊断，修复冷启动/TTS 代理与对话唤醒灯效切换。

## 下载与安装

| 文件 | 用途 |
| --- | --- |
| `LX06Installer-V20261208.1-rc105.zip` | Windows 10/11 x64 USB 一键刷机包。完整解压后运行 `LX06Installer.exe`，选择「官方-SSH 增强版」。 |
| `V20261208.1-rc105.lx06ota` | Web88 在线固件升级包。已有增强版可在「固件升级」上传；保留配网、账号和设置时请保持「清空 DATA」未勾选。 |
| `LX06Scripts-V20261208.1-rc105.zip` | 最新 9 个独立配套脚本。解压后在 Web88「脚本维护」按需上传 `.sh`。 |
| `LX06OTA-and-Scripts-V20261208.1-rc105.zip` | 固件升级包、最新 9 个脚本与 rc54 兼容迁移工具合包（同目录整合）。 |
| `SHA256SUMS.txt` | 上述 4 个下载文件的 SHA-256 校验值。 |

## 九个配套脚本介绍与用途

完整字段与功能详见 [九个配套脚本完整手册](../../docs/SCRIPT_REFERENCE.md)。

| 脚本 | 版本 | 用途与核心功能 |
| --- | --- | --- |
| `online_music_mcp.sh` | `V20261208-rc104` | 纯哔哩哔哩点歌与播放：扫码登录、数字多变体并发搜歌、流式预检与即时回收、108 首种子 TSV 缓存、随机播放/歌单连播与全部语音切歌开关。 |
| `xz_watch.sh` | `V20261206-rc237` | 小智实时语音客户端：配对绑定、打断词/人声打断、预留换气、收音增益、问候语、智能家居 MCP 与后台任务自动查询。 |
| `mijia_mcp.sh` | `V20261204-rc101` | 米家智能家居语音控制 MCP：复用本机原厂小爱登录态，支持设备开关、亮度/空调温度调节、场景与自定义设备。 |
| `doubao_watch.sh` | `V20261206-rc192` | 豆包实时语音对话：自定义音色/人设、打断词与人声打断、增强回声保护、起播缓冲与问候语。 |
| `deepseek_account.sh` | `V20261206-rc193` | DeepSeek 官网账号登录（短信验证码/密码）、深度推理开关、文字测试与语音对话。 |
| `chatgpt_account.sh` | `V20261204-rc101` | ChatGPT 官网授权登录、动态模型列表、文字测试、流式播报节奏调节与语音对话。 |
| `grok_account.sh` | `V20261204-rc101` | Grok 官网授权登录、动态模型列表、文字测试、流式播报节奏调节与语音对话。 |
| `mcp_task_watch.sh` | `V20261204-rc101` | 独立 Streamable HTTP MCP 后台任务：通过小爱通道词发起异步工具调用并语音回执结果。 |
| `open-door.sh` | `V20261204-rc101` | 用户自定义门禁控制脚本：通过小爱通道词触发授权门禁动作并播报结果。 |

## 直接下载

- [Windows 一键刷机包](https://github.com/DataBase-Cooper/LX06_WebAdmin_Release/releases/download/V20261208.1-rc105/LX06Installer-V20261208.1-rc105.zip)
- [Web88 固件升级包](https://github.com/DataBase-Cooper/LX06_WebAdmin_Release/releases/download/V20261208.1-rc105/V20261208.1-rc105.lx06ota)
- [九个配套脚本](https://github.com/DataBase-Cooper/LX06_WebAdmin_Release/releases/download/V20261208.1-rc105/LX06Scripts-V20261208.1-rc105.zip)
- [固件与脚本合包（含 rc54 兼容工具）](https://github.com/DataBase-Cooper/LX06_WebAdmin_Release/releases/download/V20261208.1-rc105/LX06OTA-and-Scripts-V20261208.1-rc105.zip)
- [SHA-256 校验文件](https://github.com/DataBase-Cooper/LX06_WebAdmin_Release/releases/download/V20261208.1-rc105/SHA256SUMS.txt)
