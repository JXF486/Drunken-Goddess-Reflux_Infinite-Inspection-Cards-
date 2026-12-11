@echo off
rem Glass reader overlay ON/OFF toggle
cd /d "%~dp0"
if exist overlay.pid (
    for /f %%p in (overlay.pid) do taskkill /PID %%p /F >nul 2>nul
    del /f overlay.pid 2>nul
    echo Overlay OFF.
    exit /b
)
set "PYTHONW="
if exist pythonw_path.txt set /p PYTHONW=<pythonw_path.txt
if not defined PYTHONW (
    where pythonw >nul 2>nul && set "PYTHONW=pythonw"
)
if not defined PYTHONW (
    echo Python not found. Run install.ps1 first.
    pause
    exit /b 1
)
start "" "%PYTHONW%" overlay.py
echo Overlay ON.
