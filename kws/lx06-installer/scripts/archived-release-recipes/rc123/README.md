# V20261212-rc123 构建与校验

## Windows 工具

在 Windows x64 上安装 Go 1.25，确保 PowerShell 能找到 go.exe。首次构建需要下载 Go 模块。运行图形界面需要 Microsoft Edge WebView2 Runtime。以下命令从仓库根目录开始执行。

~~~powershell
cd kws/lx06-installer
.\scripts\archived-release-recipes\rc123\build_windows.ps1
go test -count=1 -buildvcs=false . ./cmd/douyin-login-rc115-ui
go -C scripts/archived-release-recipes/rc123/windows test -count=1 -buildvcs=false .
~~~

构建脚本把程序写到 `build/rc123-release/antigravity-bin/`。刷机程序运行时还需要配套镜像、驱动和烧录工具。

| 文件 | 源码 |
| --- | --- |
| LX06Installer.exe | [一键刷机与设备管理](../../../) |
| elevhelper.exe | [权限辅助程序](../../../elevhelper) |
| LX06-DouyinLogin.exe | [小爱-抖音登录工具](../../../cmd/douyin-login-rc115-ui) |
| LX06-Upgrade.exe | [升级工具](windows) |

抖音登录工具沿用 rc115 的目录名，构建时写入本次版本号。请核对音箱地址，在可信局域网内使用。工具与音箱 Web88 之间使用 HTTP，同网段的其他人可能看到传输内容。

## 校验配套脚本

在上述 kws/lx06-installer 目录运行以下命令，核对 [12 个脚本和使用说明](../../examples/user-scripts/V20261212-rc123) 的长度和 SHA-256。直接下载单个脚本时，请保存 GitHub 的 Raw 文件并保留 LF 换行。

~~~powershell
$dir = 'scripts/examples/user-scripts/V20261212-rc123'
$manifest = Get-Content -Raw -Encoding UTF8 (Join-Path $dir '文件校验.json') | ConvertFrom-Json
foreach ($entry in $manifest.files) {
    $file = Get-Item -LiteralPath (Join-Path $dir $entry.path) -ErrorAction Stop
    if ($file.Length -ne $entry.bytes -or (Get-FileHash -Algorithm SHA256 -LiteralPath $file.FullName).Hash -ne $entry.sha256) {
        throw $entry.path
    }
}
Write-Output "Verified $($manifest.files.Count) files"
~~~

## 固件与打包

[固件构建](build_ota.py)、[发布包组装](package_release.py) 和 [发布包校验](verify.py) 保留了本版构建流程。制作固件还需要 rc122 的构建输入、原厂组件和 ARM 交叉编译环境。仓库不提供私人训练数据、私有模型权重或签名私钥。仅凭仓库无法复原完整的已签名固件。

本目录的 SHA256SUMS.txt 和打包校验.json 记录原发布产物。GitHub 自动生成的源码 ZIP 应按仓库根目录的 [源码清单](../../../../../source-manifest.json) 逐文件校验，整包哈希与发布产物不同。
