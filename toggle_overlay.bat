@echo off
rem Glass-reader overlay ON/OFF toggle
cd /d "%~dp0"

set "PID="
if exist overlay.pid set /p PID=<overlay.pid
if defined PID call :is_overlay "%PID%"
if defined PID goto kill

del /f overlay.pid >nul 2>nul
if not exist start_overlay.bat (
    echo Missing start_overlay.bat. Please run install.ps1 again.
    pause
    exit /b 1
)
call "%~dp0start_overlay.bat"
echo Overlay ON.
exit /b 0

:kill
taskkill /PID %PID% /F >nul 2>nul
del /f overlay.pid >nul 2>nul
echo Overlay OFF.
exit /b 0

:is_overlay
rem Only kill the PID if it really belongs to Python (guards against PID reuse)
set "IMG="
for /f "tokens=1 delims=," %%i in ('tasklist /FI "PID eq %~1" /FO CSV /NH 2^>nul') do set "IMG=%%~i"
if /i "%IMG%"=="pythonw.exe" exit /b 0
if /i "%IMG%"=="python.exe" exit /b 0
set "PID="
exit /b 1
