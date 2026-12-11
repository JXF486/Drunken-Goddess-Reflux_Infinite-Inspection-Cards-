# 一键卸载: 移除全部注入文件，游戏恢复原状
$ErrorActionPreference = "SilentlyContinue"
$SteamPath = (Get-ItemProperty -Path "HKCU:\Software\Valve\Steam" -ErrorAction SilentlyContinue).SteamPath
if (-not $SteamPath) { $SteamPath = "C:\Program Files (x86)\Steam" }
$libs = @($SteamPath)
$vdf = Join-Path $SteamPath "steamapps\libraryfolders.vdf"
if (Test-Path $vdf) {
    (Get-Content $vdf -Raw) | Select-String -Pattern '"path"\s+"([^"]+)"' -AllMatches | ForEach-Object {
        $libs += $_.Matches | ForEach-Object { $_.Groups[1].Value }
    }
}
$seen = @{}
foreach ($lib in $libs) {
    $lib = $lib.Replace('\\', '\')
    if ($seen.ContainsKey($lib)) { continue }
    $seen[$lib] = $true
    $manifest = Join-Path $lib "steamapps\appmanifest_4150720.acf"
    if (Test-Path $manifest) {
        $raw = Get-Content $manifest -Raw
        $m = [regex]::Match($raw, '"installdir"\s+"([^"]+)"')
        if ($m.Success) {
            $GameBin = Join-Path (Join-Path $lib "steamapps\common") (Join-Path $m.Groups[1].Value "Binaries\Win64")
            if (-not (Test-Path $GameBin)) {
                $nested = Join-Path $GameBin "PUKEY_GODDESS_SHOT_TRICK\Binaries\Win64"
                if (Test-Path $nested) { $GameBin = $nested }
            }
            Write-Host "清理: $GameBin"
            Remove-Item (Join-Path $GameBin "dwmapi.dll") -Force
            Remove-Item (Join-Path $GameBin "ue4ss") -Recurse -Force
            Remove-Item (Join-Path $GameBin "overlay.py") -Force
            Remove-Item (Join-Path $GameBin "start_overlay.bat") -Force
            Remove-Item (Join-Path $GameBin "CupState.txt") -Force
            Remove-Item (Join-Path $GameBin "CupDebug.log") -Force
            Remove-Item (Join-Path $GameBin "CupReader.log") -Force
        }
    }
}
Write-Host "=== 卸载完成，游戏恢复原状 ===" -ForegroundColor Green
