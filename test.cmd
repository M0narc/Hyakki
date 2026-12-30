@echo off
setlocal
cd /d "%~dp0"
if not defined GODOT set "GODOT=D:\Godot\Godot_v4.8-stable_win64_console.exe"
set "LOG=%TEMP%\hyakki-tests-%RANDOM%.log"
"%GODOT%" --headless --path . --import >nul 2>&1
"%GODOT%" --headless --path . -s res://tests/run_tests.gd >"%LOG%" 2>&1
set "RC=%ERRORLEVEL%"
type "%LOG%"
findstr /c:"SCRIPT ERROR" "%LOG%" >nul && set "RC=1"
del "%LOG%"
exit /b %RC%
