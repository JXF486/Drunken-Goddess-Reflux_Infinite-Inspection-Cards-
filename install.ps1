# 一键安装: 酒鬼女神的酒诡 - 酒杯度数透视
# 用法: 右键此文件 -> "使用 PowerShell 运行"; 或在 PowerShell 中执行 .\install.ps1
# 参数: -DetectOnly  仅检测游戏路径，不安装
param([switch]$DetectOnly)
$ErrorActionPreference = "Stop"
$AppId = 4150720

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
$GameRoot = $null
foreach ($lib in $libs) {
    $lib = $lib.Replace('\\', '\')
    if ($seen.ContainsKey($lib)) { continue }
    $seen[$lib] = $true
    $manifest = Join-Path $lib "steamapps\appmanifest_$AppId.acf"
    if (Test-Path $manifest) {
        $raw = Get-Content $manifest -Raw
        $m = [regex]::Match($raw, '"installdir"\s+"([^"]+)"')
        if ($m.Success) {
            $GameRoot = Join-Path (Join-Path $lib "steamapps\common") $m.Groups[1].Value
            break
        }
    }
}
if (-not $GameRoot -or -not (Test-Path $GameRoot)) {
    Write-Error "未找到游戏，请确认已在 Steam 安装《酒鬼女神的酒诡》并至少启动过一次。"
    exit 1
}
# 兼容两种目录布局: 平铺(<root>\Binaries\Win64) 与 同名嵌套(<root>\<installdir>\Binaries\Win64)
$GameBin = Join-Path $GameRoot "Binaries\Win64"
if (-not (Test-Path $GameBin)) {
    $nested = Join-Path $GameRoot "PUKEY_GODDESS_SHOT_TRICK\Binaries\Win64"
    if (Test-Path $nested) { $GameBin = $nested }
}
if (-not (Test-Path $GameBin)) {
    Write-Error "未在游戏目录下找到 Binaries\Win64: $GameRoot"
    exit 1
}
Write-Host "[2/4] 游戏位置: $GameBin" -ForegroundColor Green
if ($DetectOnly) {
    Write-Host "DetectOnly 模式: 路径检测通过，未执行安装。" -ForegroundColor Cyan
    exit 0
}

# 3. 复制 UE4SS 运行时 + mod + 悬浮窗
Write-Host "[3/4] 安装文件..."
Copy-Item (Join-Path $RepoRoot "ue4ss-runtime\dwmapi.dll") $GameBin -Force
$dstUe4ss = Join-Path $GameBin "ue4ss"
if (Test-Path $dstUe4ss) { Remove-Item $dstUe4ss -Recurse -Force }
Copy-Item (Join-Path $RepoRoot "ue4ss-runtime\ue4ss") $dstUe4ss -Recurse -Force
$modDst = Join-Path $dstUe4ss "Mods\CupReader"
New-Item -ItemType Directory -Path (Join-Path $modDst "Scripts") -Force | Out-Null
Copy-Item (Join-Path $RepoRoot "CupReaderMod\Scripts\main.lua") (Join-Path $modDst "Scripts\main.lua") -Force
Set-Content (Join-Path $modDst "enabled.txt") "1" -Encoding ASCII
Copy-Item (Join-Path $RepoRoot "overlay.py") $GameBin -Force
Copy-Item (Join-Path $RepoRoot "start_overlay.bat") $GameBin -Force
Copy-Item (Join-Path $RepoRoot "toggle_overlay.bat") $GameBin -Force
# 创建桌面快捷方式(点击开/关切换悬浮窗)
try {
    $ws = New-Object -ComObject WScript.Shell
    $desktop = [Environment]::GetFolderPath("Desktop")
    $lnk = $ws.CreateShortcut((Join-Path $desktop "酒杯读数悬浮窗.lnk"))
    $lnk.TargetPath = (Join-Path $GameBin "toggle_overlay.bat")
    $lnk.WorkingDirectory = $GameBin
    $lnk.IconLocation = (Join-Path $GameBin "PUKEY_GODDESS_SHOT_TRICK.exe")
    $lnk.Description = "酒杯度数透视 - 点击在 开/关 之间切换"
    $lnk.Save()
    Write-Host "      桌面快捷方式已创建: 酒杯读数悬浮窗.lnk" -ForegroundColor Green
} catch {
    Write-Warning "桌面快捷方式创建失败(不影响使用): $($_.Exception.Message)"
}
Remove-Item (Join-Path $GameBin "CupState.txt") -ErrorAction SilentlyContinue
Remove-Item (Join-Path $GameBin "CupDebug.log") -ErrorAction SilentlyContinue
Remove-Item (Join-Path $GameBin "CupReader.log") -ErrorAction SilentlyContinue
$ini = Join-Path $dstUe4ss "UE4SS-settings.ini"
(Get-Content $ini -Raw) -replace 'GuiConsoleVisible = 1', 'GuiConsoleVisible = 0' | Set-Content $ini -Encoding UTF8

# 4. 检查 Python(悬浮窗需要)
Write-Host "[4/4] 检查 Python..."
$py = $null
foreach ($c in @("pythonw", "py")) {
    if (Get-Command $c -ErrorAction SilentlyContinue) { $py = $c; break }
}
if (-not $py) {
    $found = Get-ChildItem "$env:LOCALAPPDATA\Programs\Python" -Filter "pythonw.exe" -Recurse -Depth 2 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($found) { $py = $found.FullName }
}
if (-not $py) {
    Write-Warning "未检测到 Python! 悬浮窗需要 Python 3 运行。"
    Write-Warning "请安装 Python 3 并勾选 Add to PATH 后重新运行 install.ps1。"
} else {
    Write-Host "      Python: $py" -ForegroundColor Green
    if ($py -eq "pythonw") {
        Set-Content (Join-Path $GameBin "pythonw_path.txt") "pythonw" -Encoding ASCII
    } elseif ((Get-Command $py -ErrorAction SilentlyContinue).Source) {
        Set-Content (Join-Path $GameBin "pythonw_path.txt") ((Get-Command $py).Source -replace 'python.exe', 'pythonw.exe') -Encoding ASCII
    } else {
        Set-Content (Join-Path $GameBin "pythonw_path.txt") $py -Encoding ASCII
    }
}

Write-Host ""
Write-Host "=== 安装完成! ===" -ForegroundColor Green
Write-Host "使用方法:"
Write-Host "  1. 启动游戏《酒鬼女神的酒诡》"
Write-Host ("  2. 双击 " + (Join-Path $GameBin "start_overlay.bat") + " 打开悬浮窗")
Write-Host "  3. 进入酒杯环节, 悬浮窗自动显示 左/中/右 度数"
Write-Host "  4. 关闭: 悬浮窗按 Esc 或点 ×; 重开: 再次双击 start_overlay.bat"
Write-Host "卸载: 运行 uninstall.ps1"
