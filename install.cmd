@echo off
rem Drag the game folder onto this file, or run it and paste the path.
rem install.cmd "<game folder>" [module ...] [-Dll x86] [-Uninstall]
setlocal
rem shift also moves %0, so remember where this file is
set "HERE=%~dp0"
set "GAME=%~1"
if "%GAME%"=="" set /p "GAME=Warband folder (the one with mb_warband_wse2_x64.exe): "
set "GAME=%GAME:"=%"
set "MODULE="
set "REST="
shift /1
:module
if "%~1"=="" goto run
set "ARG=%~1"
if "%ARG:~0,1%"=="-" goto option
if defined MODULE (set "MODULE=%MODULE%,%ARG%") else set "MODULE=%ARG%"
shift /1
goto module
:option
set "REST=%REST% %1"
shift /1
if not "%~1"=="" goto option
:run
if not defined MODULE set /p "MODULE=Module folder name [Native]: "
if not defined MODULE set "MODULE=Native"
powershell -NoProfile -ExecutionPolicy Bypass -File "%HERE%tools\install.ps1" -GameDir "%GAME%" -Module "%MODULE%"%REST%
pause
