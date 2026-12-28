@echo off
setlocal
cd /d "%~dp0"
echo Close the game first. Setup needs 64-bit Python 3 with Tk and your own Oodle DLL.
where py.exe >nul 2>nul
if errorlevel 1 (
    python.exe -B "tools\vr\make-loading-overlay.py"
) else (
    py.exe -3 -B "tools\vr\make-loading-overlay.py"
)
set "result=%errorlevel%"
if not "%result%"=="0" echo Setup did not complete. You can still play without it.
pause
exit /b %result%
