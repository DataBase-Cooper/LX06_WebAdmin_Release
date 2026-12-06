# LX06 V20261206.1-rc84

适用于小爱音箱 Pro LX06。Windows 一键刷机包内含刷机程序、USB 驱动、烧录工具和固件镜像，正式发布的增强版为 rc84。

## 本版更新

- **Web88 与启动恢复**：洛雪配置下方逐条显示音源的上次更新时间。原厂语音引擎在启动或运行异常时，由恢复脚本判断音频进程状态并执行恢复。沿用前版的 DHCP 启动流程、官方唤醒绑定和脚本版本显示修复。
- **音乐脚本 rc253**：扫码登录后，哔哩哔哩和已配置洛雪曲库走同一个搜索、取流和有声预检流程。搜索时同时处理可信的同音和数字歌名写法。在可用内存允许时并行取流，预检解码保持有界。候选必须匹配请求并通过整曲与有声检查。按歌手或专辑点播时，续播保留相同范围。随机播放从热歌建立随机队列。
- **洛雪更新与音乐控制**：最多配置三个在线音源，支持固定时间或按分钟间隔更新。音源逐条刷新，单条失败保留旧版本并继续处理其余音源。音乐配置将本版发布默认值用于新安装，已有保存值优先。五项音乐控制可分别设置命令完成后是否结束小智对话。
- **本地唤醒**：保留「你好小智」「你好管家」和原厂「小爱同学」。两个抗噪词使用固件内置模型，无需录音和训练。Web88 可配置去向和唤醒阈值，并查看检测记录。
- **升级兼容**：固件与脚本合包附带针对指定 rc54 分区布局的兼容迁移工具。按包内说明核对版本、分区和目标槽，默认保留 DATA。

## 下载与安装

| 文件 | 用途 |
| --- | --- |
| `LX06Installer-V20261206.1-rc84.zip` | Windows 10/11 x64 USB 一键刷机包。完整解压后运行 `LX06Installer.exe`，选择「官方-SSH 增强版」。 |
| `V20261206.1-rc84.lx06ota` | Web88 固件升级包。已有增强版可在「固件升级」上传。要保留配网、账号和设置，请保持「清空 DATA」未勾选。 |
| `LX06Scripts-V20261206.1-rc84.zip` | 九个独立安装脚本。解压后，在 Web88「脚本维护」按需上传 `.sh`。固件升级和脚本升级是独立操作。 |
| `LX06OTA-and-Scripts-V20261206.1-rc84.zip` | 固件、脚本和 rc54 兼容迁移工具。遇到旧版本分区兼容限制时，先查看包内「兼容升级说明.md」。 |
| `SHA256SUMS.txt` | 四个下载文件的 SHA-256，可在解压或上传前核对。 |

## 九个配套脚本

| 脚本 | 分发版本 | 用途 |
| --- | --- | --- |
| `xz_watch.sh` | V20261206-rc237 | 小智语音客户端。绑定小智后，可配置唤醒问候、打断、会话结束和本地 MCP 扩展。 |
| `online_music_mcp.sh` | V20261206-rc253 | 在线点歌与播放。安装搜索、音源验证和播放组件，提供歌手、专辑、歌名、随机队列、切歌和单曲循环。哔哩哔哩登录由各台音箱自行扫码完成。 |
| `mijia_mcp.sh` | V20261204-rc101 | 米家设备、状态与场景的语音入口。可配置交由小爱执行的指令，也可添加受支持的自定义设备。 |
| `doubao_watch.sh` | V20261206-rc192 | 豆包语音对话。填入自己的服务凭据后可配置音色、会话和打断方式。 |
| `deepseek_account.sh` | V20261206-rc193 | DeepSeek 账号登录、对话和深度推理开关。 |
| `chatgpt_account.sh` | V20261204-rc101 | ChatGPT 账号授权、模型选择、文字测试与语音对话。 |
| `grok_account.sh` | V20261204-rc101 | Grok 账号授权、模型选择、文字测试与语音对话。 |
| `mcp_task_watch.sh` | V20261204-rc101 | 通过小爱通道词发起配置好的 MCP 后台任务，并播报任务结果。 |
| `open-door.sh` | V20261204-rc101 | 供用户配置的门控脚本，可作为自定义设备入口。安装后按自己的设备与授权设置。 |

ARM 模拟已核对 rc83 在线升级到 rc84、备用槽写入回读和 DATA 保留，也检查了干净安装的默认值与旧脚本保存设置的优先级。rc54 兼容流程做了模拟检查。rc84 的 USB 实刷和真机首次启动待验证。

## 直接下载

- [Windows 一键刷机包](https://github.com/DataBase-Cooper/LX06_WebAdmin_Release/releases/download/V20261206.1-rc84/LX06Installer-V20261206.1-rc84.zip)
- [Web88 固件升级包](https://github.com/DataBase-Cooper/LX06_WebAdmin_Release/releases/download/V20261206.1-rc84/V20261206.1-rc84.lx06ota)
- [九个配套脚本](https://github.com/DataBase-Cooper/LX06_WebAdmin_Release/releases/download/V20261206.1-rc84/LX06Scripts-V20261206.1-rc84.zip)
- [固件与脚本合包（含 rc54 兼容工具）](https://github.com/DataBase-Cooper/LX06_WebAdmin_Release/releases/download/V20261206.1-rc84/LX06OTA-and-Scripts-V20261206.1-rc84.zip)
- [SHA-256 校验文件](https://github.com/DataBase-Cooper/LX06_WebAdmin_Release/releases/download/V20261206.1-rc84/SHA256SUMS.txt)
