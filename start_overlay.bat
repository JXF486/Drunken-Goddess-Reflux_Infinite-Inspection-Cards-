@echo off
rem 启动酒杯读数悬浮窗
cd /d "%~dp0"
where pythonw >nul 2>nul
if %errorlevel%==0 (
    start "" pythonw overlay.py
    exit /b
)
for /f "delims=" %%i in ('py -c "import sys,os;print(os.path.join(os.path.dirname(sys.executable),'pythonw.exe'))" 2^>nul') do set PW=%%i
if defined PW (
    if exist "%PW%" (
        start "" "%PW%" overlay.py
        exit /b
    )
)
where python >nul 2>nul
if %errorlevel%==0 (
    start "" python overlay.py
    exit /b
)
echo 未找到 Python，请先安装 Python 3 并勾选 Add to PATH。
pause
