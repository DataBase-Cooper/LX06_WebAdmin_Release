# LX06 V20261206.1-rc84 源码及构建输入

源码对应 rc84 发布包的 Windows 安装器、Web88 页面、启动恢复、音乐取流及播放器、小智客户端与九个配套脚本。源代码目录以安装器项目根目录为参照。

| 组件 | 路径 |
| --- | --- |
| Windows 刷机程序和提权组件 | 安装器根目录的 Go 源码、`elevhelper/`、`web/` |
| Web88、在线升级、唤醒、语音引擎恢复 | `hooks/webd/`、`hooks/upgrade/`、`hooks/wakeword/`、`hooks/xiaoai/`、`hooks/robust/xiaoai-recovery.sh` |
| 音乐 rc253 | `runtime/music-provider/bili-lite/`、`runtime/model-adapter/online_music_mcp.sh`、`tools/pack_music_script.py` |
| 小智 rc237 | `kws/scratch/xz-client-rewrite/` |
| 九个已封装脚本 | `scripts/examples/user-scripts/V20261206.1-rc84/` |
| rc54 迁移工具 | 此目录下 `rc54-migration/`，包含工具源码与随发布包校验过的 ARM 桥接输入 |

在 Linux 上准备 Python 3.11+ 和 SquashFS 工具。将经过校验的 rc83 OTA 作为输入，在此目录运行：

```sh
sudo python3 rebuild-ota.py /path/to/V20261205.1-rc83.lx06ota ./V20261206.1-rc84.lx06ota
```

构建会逐项核对新根文件系统的 4 项变更、系统槽容量和最终 OTA SHA-256。原厂内核、语音库、驱动和烧录工具是二进制依赖。Windows 安装器依赖原厂烧录数据和 WebView2。音乐与小智的 ARM 构建使用与设备 ABI 对应的 glibc 2.25 运行库。固件自带抗噪模型，训练数据和个人录音不随源码分发。

`assembly.json` 记录镜像身份与文件校验值。`arm-validation.json` 和 `privacy-audit.json` 记录离线升级、脚本配置和发布脚本载荷检查。用户自有的账号和设备设置在各自音箱上配置。
