# 一键卸载: 移除全部注入文件，游戏恢复原状
# 参数:
#   -DetectOnly        仅显示将清理的路径，不实际删除
#   -SteamPath <路径>  手动指定 Steam 根目录
param(
    [switch]$DetectOnly,
    [string]$SteamPath
)
$ErrorActionPreference = "SilentlyContinue"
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
        # 兼容平铺与同名嵌套两种布局
        foreach ($sub in @("", $installDir)) {
            $p = if ($sub) { Join-Path $gameRoot "$sub\Binaries\Win64" } else { Join-Path $gameRoot "Binaries\Win64" }
            if (Test-Path $p) { return $p }
        }
    }
    return $null
}

if (-not $SteamPath) {
    $SteamPath = (Get-ItemProperty -Path "HKCU:\Software\Valve\Steam" -ErrorAction SilentlyContinue).SteamPath
}
if (-not $SteamPath) { $SteamPath = "C:\Program Files (x86)\Steam" }

$GameBin = Find-GameBin $SteamPath
if (-not $GameBin) {
    Write-Host "未找到《酒鬼女神的酒诡》安装目录。若游戏已卸载，可手动删除残留文件。" -ForegroundColor Yellow
    exit 1
}

Write-Host "清理目录: $GameBin" -ForegroundColor Green
if ($DetectOnly) {
    Write-Host "DetectOnly 模式: 仅检测，未删除任何文件。" -ForegroundColor Cyan
    exit 0
}

# 先关闭正在运行的悬浮窗(按命令行确认是 overlay.py，避免 PID 复用误杀)
$pidFile = Join-Path $GameBin "overlay.pid"
if (Test-Path $pidFile) {
    $procId = (Get-Content $pidFile -Raw).Trim()
    if ($procId -match '^\d+$') {
        $proc = Get-CimInstance Win32_Process -Filter "ProcessId = $procId" -ErrorAction SilentlyContinue
        if ($proc -and $proc.CommandLine -match 'overlay\.py') {
            Stop-Process -Id $procId -Force -ErrorAction SilentlyContinue
        }
    }
}

# 删除注入文件与运行产物
foreach ($name in @(
    "dwmapi.dll",
    "overlay.py",
    "start_overlay.bat",
    "toggle_overlay.bat",
    "pythonw_path.txt",
    "overlay.pid",
    "CupState.txt",
    "CupDebug.log",
    "CupHook.log",
    "CupReader.log"
)) {
    Remove-Item (Join-Path $GameBin $name) -Force
}
Remove-Item (Join-Path $GameBin "ue4ss") -Recurse -Force

# 删除桌面快捷方式(仅当它指向本工具的 toggle_overlay.bat)
$lnkPath = Join-Path ([Environment]::GetFolderPath("Desktop")) "酒杯读数悬浮窗.lnk"
if (Test-Path $lnkPath) {
    try {
        $ws = New-Object -ComObject WScript.Shell
        $lnk = $ws.CreateShortcut($lnkPath)
        if ($lnk.TargetPath -eq (Join-Path $GameBin "toggle_overlay.bat")) {
            Remove-Item $lnkPath -Force
        }
    } catch { }
}

Write-Host "=== 卸载完成，游戏恢复原状 ===" -ForegroundColor Green
