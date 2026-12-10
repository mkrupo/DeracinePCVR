@echo off
setlocal
set "GIT_TERMINAL_PROMPT=0"
set "PCVR_VS_INSTALLER=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer"
if not exist "%PCVR_VS_INSTALLER%\vswhere.exe" (
    echo Install Visual Studio 2022 with the C++ desktop workload and Clang tools.
    exit /b 1
)
set "PCVR_VS="
pushd "%PCVR_VS_INSTALLER%" || exit /b 1
for /f "delims=" %%i in ('vswhere.exe -latest -products * -version "[17.0,18.0)" -requires Microsoft.VisualStudio.Component.VC.Llvm.Clang -property installationPath') do set "PCVR_VS=%%i"
popd
if not defined PCVR_VS (
    echo Visual Studio 2022 with Clang tools was not found.
    exit /b 1
)
call "%PCVR_VS%\Common7\Tools\VsDevCmd.bat" -arch=x64 -host_arch=x64 || exit /b 1
set "PCVR_CMAKE=%PCVR_VS%\Common7\IDE\CommonExtensions\Microsoft\CMake"
set "PATH=%PCVR_VS%\VC\Tools\Llvm\x64\bin;%PCVR_CMAKE%\CMake\bin;%PCVR_CMAKE%\Ninja;%ProgramFiles%\Git\cmd;%PATH%"
if not defined PCVR_PYTHON (
    if exist "%SystemDrive%\Python312\python.exe" (
        set "PCVR_PYTHON=%SystemDrive%\Python312\python.exe"
    ) else (
        set "PCVR_PYTHON=python.exe"
    )
)
"%PCVR_PYTHON%" "%~dp0build-windows.py"
exit /b %ERRORLEVEL%
