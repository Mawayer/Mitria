@echo off
setlocal EnableExtensions

rem =====================================================================
rem  GODOT_PATH  -  full path to the Godot 4.8 executable.
rem  Edit this line if you move Godot. The "_console" build is used so
rem  errors stay readable in this window.
rem =====================================================================
set "GODOT_PATH=%USERPROFILE%\OneDrive\Desktop\Godot_v4.8-stable\Godot_v4.8-stable_win64_console.exe"

set "GODOT_EXE="
if exist "%GODOT_PATH%" set "GODOT_EXE=%GODOT_PATH%"
if not defined GODOT_EXE (
    where godot >nul 2>nul
    if not errorlevel 1 set "GODOT_EXE=godot"
)

if not defined GODOT_EXE (
    echo.
    echo  [Mitria] Could not find Godot 4.8.
    echo.
    echo  Checked GODOT_PATH:
    echo     "%GODOT_PATH%"
    echo  and "godot" on the PATH.
    echo.
    echo  Fix: open run_mitria.bat in a text editor and set GODOT_PATH at the top
    echo  to the full path of Godot_v4.8-stable_win64_console.exe ^(or the
    echo  non-console .exe^). If Godot is inside OneDrive, make sure the folder
    echo  is downloaded locally ^("Always keep on this device"^).
    echo.
    pause
    exit /b 1
)

echo [Mitria] Starting: "%GODOT_EXE%"
set "GODOT_PATH=%GODOT_EXE%"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\play.ps1" %*
set "EXIT_CODE=%ERRORLEVEL%"

if not "%EXIT_CODE%"=="0" (
    echo.
    echo [Mitria] The game exited with error code %EXIT_CODE%. Read the messages above.
    pause
)
exit /b %EXIT_CODE%
