@echo off
rem Drag the game folder onto this file, or run it and paste the path. Then the module name, then -Uninstall or -Dll x86.
setlocal
set "GAME=%~1"
if "%GAME%"=="" set /p "GAME=Warband folder (the one with mb_warband_wse2_x64.exe): "
set "GAME=%GAME:"=%"
set "MODULE=%~2"
if "%MODULE%"=="" set /p "MODULE=Module folder name [Native]: "
if "%MODULE%"=="" set "MODULE=Native"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\install.ps1" -GameDir "%GAME%" -Module "%MODULE%" %3 %4 %5
pause
