$ErrorActionPreference='Stop'
$root=(Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$dest=Join-Path $root 'build\rc123-release\antigravity-bin'
[void](New-Item -ItemType Directory -Path $dest -Force)
$v='V20261212-rc123'
$env:GOOS='windows'
$env:GOARCH='amd64'
$env:CGO_ENABLED='0'
$go=(Get-Command go.exe -ErrorAction Stop).Source
function Build-LX06Executable([string]$Name,[string]$Package,[string]$Flags) {
    & $go build -buildvcs=false -trimpath -ldflags $Flags -o (Join-Path $dest $Name) $Package
    if($LASTEXITCODE -ne 0){throw "Failed to build $Name"}
}
Push-Location $root
try {
    $flags="-s -w -H windowsgui -X main.version=$v -X main.buildDate=2026-12-12"
    Build-LX06Executable 'LX06Installer.exe' '.' $flags
    Build-LX06Executable 'elevhelper.exe' './elevhelper' '-s -w -H windowsgui'
    Build-LX06Executable 'LX06-DouyinLogin.exe' './cmd/douyin-login-rc115-ui' $flags
    Set-Location (Join-Path $PSScriptRoot 'windows')
    Build-LX06Executable 'LX06-Upgrade.exe' '.' '-s -w'
    Get-ChildItem $dest -Filter '*.exe' | Select-Object Name,Length
} finally {
    Pop-Location
}
