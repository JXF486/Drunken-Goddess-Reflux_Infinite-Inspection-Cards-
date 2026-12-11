# 一键安装: 酒鬼女神的酒诡 - 酒杯度数透视
# 用法: 右键此文件 -> "使用 PowerShell 运行"; 或在 PowerShell 中执行 .\install.ps1
$ErrorActionPreference = "Stop"
$AppId = 4150720
$AppFolder = "PUKEY_GODDESS_SHOT_TRICK"

Write-Host "=== 酒杯度数透视 安装程序 ===" -ForegroundColor Magenta

# 1. 定位 Steam
$SteamPath = $null
try {
    $SteamPath = (Get-ItemProperty -Path "HKCU:\Software\Valve\Steam" -ErrorAction Stop).SteamPath
} catch {
    $SteamPath = "C:\Program Files (x86)\Steam"
}
if (-not (Test-Path $SteamPath)) { Write-Error "未找到 Steam，请确认已安装 Steam。"; exit 1 }
Write-Host "[1/4] Steam 位置: $SteamPath"

# 2. 遍历 Steam 库, 找到游戏
$RepoRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$GameBin = $null
$libs = @($SteamPath)
$vdf = Join-Path $SteamPath "steamapps\libraryfolders.vdf"
if (Test-Path $vdf) {
    (Get-Content $vdf -Raw) | Select-String -Pattern '"path"\s+"([^"]+)"' -AllMatches | ForEach-Object {
        $libs += $_.Matches | ForEach-Object { $_.Groups[1].Value }
    }
}
$seen = @{}
foreach ($lib in $libs) {
    $lib = $lib -replace '\\\\', '\'
    if ($seen.ContainsKey($lib)) { continue }
    $seen[$lib] = $true
    $manifest = Join-Path $lib "steamapps\appmanifest_$AppId.acf"
    if (Test-Path $manifest) {
        $installDir = ((Get-Content $manifest -Raw) | Select-String -Pattern '"installdir"\s+"([^"]+)"').Matches[0].Groups[1].Value
        $GameBin = Join-Path $lib "steamapps\common\$installDir\Binaries\Win64"
        break
    }
}
if (-not $GameBin -or -not (Test-Path $GameBin)) {
    Write-Error "未找到游戏 $AppFolder，请确认已在 Steam 安装《酒鬼女神的酒诡》并至少启动过一次。"
    exit 1
}
Write-Host "[2/4] 游戏位置: $GameBin" -ForegroundColor Green

# 3. 复制 UE4SS 运行时 + mod + 悬浮窗
Write-Host "[3/4] 安装文件..."
Copy-Item (Join-Path $RepoRoot "ue4ss-runtime\dwmapi.dll") $GameBin -Force
$dstUe4ss = Join-Path $GameBin "ue4ss"
if (Test-Path $dstUe4ss) { Remove-Item $dstUe4ss -Recurse -Force }
Copy-Item (Join-Path $RepoRoot "ue4ss-runtime\ue4ss") $dstUe4ss -Recurse -Force
# 安装 CupReader mod
$modDst = Join-Path $dstUe4ss "Mods\CupReader"
New-Item -ItemType Directory -Path (Join-Path $modDst "Scripts") -Force | Out-Null
Copy-Item (Join-Path $RepoRoot "CupReaderMod\Scripts\main.lua") (Join-Path $modDst "Scripts\main.lua") -Force
Set-Content (Join-Path $modDst "enabled.txt") "1" -Encoding ASCII
# 悬浮窗 + 启动脚本
Copy-Item (Join-Path $RepoRoot "overlay.py") $GameBin -Force
Copy-Item (Join-Path $RepoRoot "start_overlay.bat") $GameBin -Force
# 清理旧日志/状态
Remove-Item (Join-Path $GameBin "CupState.txt"), (Join-Path $GameBin "CupDebug.log"), (Join-Path $GameBin "CupReader.log") -ErrorAction SilentlyContinue
# 隐藏 UE4SS 调试控制台(按 F10 可呼出)
$ini = Join-Path $dstUe4ss "UE4SS-settings.ini"
(Get-Content $ini -Raw) -replace 'GuiConsoleVisible = 1', 'GuiConsoleVisible = 0' | Set-Content $ini -Encoding UTF8

# 4. 检查 Python(悬浮窗需要)
Write-Host "[4/4] 检查 Python..."
$py = $null
foreach ($c in @("pythonw", "py")) {
    if (Get-Command $c -ErrorAction SilentlyContinue) { $py = $c; break }
}
if (-not $py) {
    foreach ($p in @("$env:LOCALAPPDATA\Programs\Python")) {
        $found = Get-ChildItem $p -Filter "pythonw.exe" -Recurse -Depth 2 -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($found) { $py = $found.FullName; break }
    }
}
if (-not $py) {
    Write-Warning "未检测到 Python! 悬浮窗需要 Python 3 运行。"
    Write-Warning "请安装: https://www.python.org/downloads/ (勾选 Add to PATH) 后重新运行 install.ps1，或手动运行 overlay.py。"
} else {
    Write-Host "      Python: $py" -ForegroundColor Green
}

Write-Host ""
Write-Host "=== 安装完成! ===" -ForegroundColor Green
Write-Host "使用方法:"
Write-Host "  1. 启动游戏《酒鬼女神的酒诡》"
Write-Host "  2. 双击游戏目录下的 start_overlay.bat 打开悬浮窗"
Write-Host "     ($GameBin\start_overlay.bat)"
Write-Host "  3. 进入酒杯环节, 悬浮窗自动显示 左/中/右 度数"
Write-Host "  4. 关闭: 悬浮窗按 Esc 或点 ×; 重开: 再次双击 start_overlay.bat"
Write-Host "卸载: 运行 uninstall.ps1"
