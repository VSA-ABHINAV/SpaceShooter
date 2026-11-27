@echo off
setlocal enabledelayedexpansion

:: ============================================================================
:: Space Shooter - Run Main Game
:: Launches the project's configured main scene in Godot 4.x
:: ============================================================================

set "PROJECT_DIR=%~dp0"
set "GODOT_BIN="

:: 1. Check environment variable GODOT_PATH
if defined GODOT_PATH (
    if exist "%GODOT_PATH%\Godot_v4.7.2-stable_win64_console.exe" (
        set "GODOT_BIN=%GODOT_PATH%\Godot_v4.7.2-stable_win64_console.exe"
    ) else if exist "%GODOT_PATH%\Godot_v4.7.2-stable_win64.exe" (
        set "GODOT_BIN=%GODOT_PATH%\Godot_v4.7.2-stable_win64.exe"
    ) else if exist "%GODOT_PATH%" (
        set "GODOT_BIN=%GODOT_PATH%"
    )
)

:: 2. Check system PATH for 'godot'
if not defined GODOT_BIN (
    where godot >nul 2>nul
    if !ERRORLEVEL! equ 0 set "GODOT_BIN=godot"
)

:: 3. Check relative path to Godot install directory
if not defined GODOT_BIN (
    if exist "%PROJECT_DIR%..\..\Godot_v4.7.2-stable_win64_console.exe" (
        set "GODOT_BIN=%PROJECT_DIR%..\..\Godot_v4.7.2-stable_win64_console.exe"
    ) else if exist "%PROJECT_DIR%..\..\Godot_v4.7.2-stable_win64.exe" (
        set "GODOT_BIN=%PROJECT_DIR%..\..\Godot_v4.7.2-stable_win64.exe"
    )
)

:: 4. Fallback to known absolute install path
if not defined GODOT_BIN (
    if exist "D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" (
        set "GODOT_BIN=D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
    ) else if exist "D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe" (
        set "GODOT_BIN=D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
    )
)

if not defined GODOT_BIN (
    echo [ERROR] Godot executable could not be found.
    echo Please install Godot 4.x or set the GODOT_PATH environment variable.
    exit /b 1
)

echo [Antigravity] Launching Main Game: "%GODOT_BIN%" --path "%PROJECT_DIR%." %*
"%GODOT_BIN%" --path "%PROJECT_DIR%." %*
