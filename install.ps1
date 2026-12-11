# 一键安装: 酒鬼女神的酒诡 - 酒杯度数透视
# 用法: 右键此文件 -> "使用 PowerShell 运行"; 或在 PowerShell 中执行 .\install.ps1
# 参数:
#   -DetectOnly        仅检测游戏路径，不安装
#   -SteamPath <路径>  手动指定 Steam 根目录(自动检测失败时使用)
param(
    [switch]$DetectOnly,
    [string]$SteamPath
)
$ErrorActionPreference = "Stop"
$AppId = 4150720

function Find-GameBin([string]$Steam) {
    $libs = @($Steam)
    $vdf = Join-Path $Steam "steamapps\libraryfolders.vdf"
    if (Test-Path $vdf) {
        foreach ($m in [regex]::Matches((Get-Content $vdf -Raw), '"path"\s+"([^"]+)"')) {
            $libs += $m.Groups[1].Value
        }
    }
    $seen = @{}
    foreach ($lib in $libs) {
        $lib = $lib.Replace('\\', '\')
        if ($seen.ContainsKey($lib)) { continue }
        $seen[$lib] = $true
        $manifest = Join-Path $lib "steamapps\appmanifest_$AppId.acf"
        if (-not (Test-Path $manifest)) { continue }
        $m = [regex]::Match((Get-Content $manifest -Raw), '"installdir"\s+"([^"]+)"')
        if (-not $m.Success) { continue }
        $installDir = $m.Groups[1].Value
        $gameRoot = Join-Path (Join-Path $lib "steamapps\common") $installDir
        # 兼容两种目录布局: 平铺(<root>\Binaries\Win64) 与 同名嵌套(<root>\<installdir>\Binaries\Win64)
        foreach ($sub in @("", $installDir)) {
            $p = if ($sub) { Join-Path $gameRoot "$sub\Binaries\Win64" } else { Join-Path $gameRoot "Binaries\Win64" }
            if (Test-Path $p) { return $p }
        }
    }
    return $null
}

function Resolve-Pythonw {
    # 1) 通过 py 启动器找到真实解释器，并换成 pythonw.exe
    $pyCmd = Get-Command py -ErrorAction SilentlyContinue
    if ($pyCmd -and $pyCmd.Source) {
        try {
            $exe = (& $pyCmd.Source -3 -c "import sys;print(sys.executable)" 2>$null | Select-Object -First 1)
            if ($LASTEXITCODE -eq 0 -and $exe) {
                $pw = ($exe.Trim() -replace 'python\.exe$', 'pythonw.exe')
                if (Test-Path $pw) { return $pw }
            }
        } catch { }
    }
    # 2) PATH 中的 pythonw(排除 Store 占位程序)
    $pw = Get-Command pythonw -ErrorAction SilentlyContinue
    if ($pw -and $pw.Source -and $pw.Source -notmatch 'WindowsApps' -and (Test-Path $pw.Source)) { return $pw.Source }
    # 3) 默认安装目录(python.org 安装器的默认位置)
    $found = Get-ChildItem "$env:LOCALAPPDATA\Programs\Python" -Filter "pythonw.exe" -Recurse -Depth 2 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($found) { return $found.FullName }
    return $null
}

Write-Host "=== 酒杯度数透视 安装程序 ===" -ForegroundColor Magenta

# 1. 定位 Steam
if (-not $SteamPath) {
    try {
        $SteamPath = (Get-ItemProperty -Path "HKCU:\Software\Valve\Steam" -ErrorAction Stop).SteamPath
    } catch {
        $SteamPath = "C:\Program Files (x86)\Steam"
    }
}
if (-not (Test-Path $SteamPath)) { Write-Error "未找到 Steam，请确认已安装 Steam，或使用 -SteamPath 指定目录。"; exit 1 }
Write-Host "[1/4] Steam 位置: $SteamPath"

# 2. 找到游戏
$RepoRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$GameBin = Find-GameBin $SteamPath
if (-not $GameBin) {
    Write-Error "未找到游戏。请确认已在 Steam 安装《酒鬼女神的酒诡》并至少启动过一次。"
    exit 1
}
Write-Host "[2/4] 游戏位置: $GameBin" -ForegroundColor Green
if ($DetectOnly) {
    Write-Host "DetectOnly 模式: 路径检测通过，未执行安装。" -ForegroundColor Cyan
    exit 0
}

# 3. 复制 UE4SS 运行时 + mod + 悬浮窗
Write-Host "[3/4] 安装文件..."
$srcDwm = Join-Path $RepoRoot "ue4ss-runtime\dwmapi.dll"
$srcUe4ss = Join-Path $RepoRoot "ue4ss-runtime\ue4ss"
$srcMod = Join-Path $RepoRoot "CupReaderMod\Scripts\main.lua"
foreach ($f in @($srcDwm, $srcUe4ss, $srcMod)) {
    if (-not (Test-Path $f)) { Write-Error "安装文件缺失: $f（请完整解压/克隆仓库）"; exit 1 }
}

Copy-Item $srcDwm $GameBin -Force
$dstUe4ss = Join-Path $GameBin "ue4ss"
if (Test-Path $dstUe4ss) {
    Write-Warning "检测到游戏目录已有 ue4ss 文件夹，将被本工具自带的运行时替换。"
    Remove-Item $dstUe4ss -Recurse -Force
}
Copy-Item $srcUe4ss $dstUe4ss -Recurse -Force
$modDst = Join-Path $dstUe4ss "Mods\CupReader"
New-Item -ItemType Directory -Path (Join-Path $modDst "Scripts") -Force | Out-Null
Copy-Item $srcMod (Join-Path $modDst "Scripts\main.lua") -Force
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
    $exe = Join-Path $GameBin "PUKEY_GODDESS_SHOT_TRICK-Win64-Shipping.exe"
    if (Test-Path $exe) { $lnk.IconLocation = $exe }
    $lnk.Description = "酒杯度数透视 - 点击在 开/关 之间切换"
    $lnk.Save()
    Write-Host "      桌面快捷方式已创建: 酒杯读数悬浮窗.lnk" -ForegroundColor Green
} catch {
    Write-Warning "桌面快捷方式创建失败(不影响使用): $($_.Exception.Message)"
}

# 清理上次运行的旧状态/日志
foreach ($name in @("CupState.txt", "CupDebug.log", "CupHook.log", "CupReader.log")) {
    Remove-Item (Join-Path $GameBin $name) -ErrorAction SilentlyContinue
}

# 默认隐藏 UE4SS 自带的 GUI 控制台(仅改这一项，保留其余设置)
$ini = Join-Path $dstUe4ss "UE4SS-settings.ini"
if (Test-Path $ini) {
    (Get-Content $ini -Raw) -replace 'GuiConsoleVisible\s*=\s*1', 'GuiConsoleVisible = 0' | Set-Content $ini -Encoding ASCII
}

# 4. 检查 Python(悬浮窗需要)
Write-Host "[4/4] 检查 Python..."
$py = Resolve-Pythonw
$pyPathFile = Join-Path $GameBin "pythonw_path.txt"
if (-not $py) {
    Remove-Item $pyPathFile -ErrorAction SilentlyContinue
    Write-Warning "未检测到 Python 3! 悬浮窗需要 Python 3 运行。"
    Write-Warning "请安装 Python 3 (安装时勾选 Add to PATH) 后重新运行 install.ps1。"
    Write-Warning "也可在终端执行: winget install --id Python.Python.3.12 -e"
} else {
    Write-Host "      Python: $py" -ForegroundColor Green
    # 用系统 ANSI 编码写入，便于 bat 的 set /p 正确读取含中文的用户路径
    Set-Content $pyPathFile $py -Encoding Default
}

Write-Host ""
Write-Host "=== 安装完成! ===" -ForegroundColor Green
Write-Host "使用方法:"
Write-Host "  1. 启动游戏《酒鬼女神的酒诡》"
Write-Host "  2. 双击桌面快捷方式「酒杯读数悬浮窗」，或运行:"
Write-Host ("     " + (Join-Path $GameBin "start_overlay.bat"))
Write-Host "  3. 进入酒杯环节, 悬浮窗自动显示 左/中/右 度数"
Write-Host "  4. 关闭: 悬浮窗按 Esc 或点 ×; 重开: 再次双击快捷方式/start_overlay.bat"
Write-Host "卸载: 运行 uninstall.ps1"
