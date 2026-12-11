@echo off
rem Start the glass-reader overlay (prefers pythonw path recorded by install.ps1)
cd /d "%~dp0"

set "PY="
if exist pythonw_path.txt set /p PY=<pythonw_path.txt
if defined PY if exist "%PY%" goto run

rem Try pythonw / python, skipping Microsoft Store placeholder executables
for /f "delims=" %%i in ('where pythonw 2^>nul') do call :try_path "%%i"
if defined PY goto run
for /f "delims=" %%i in ('where python 2^>nul') do call :try_path "%%i"
if defined PY goto run

echo Python 3 not found. Install Python 3 (check "Add to PATH"), then run install.ps1.
pause
exit /b 1

:try_path
if defined PY exit /b 0
echo %~1 | findstr /i "WindowsApps" >nul
if errorlevel 1 set "PY=%~1"
exit /b 0

:run
start "" "%PY%" overlay.py
exit /b 0
