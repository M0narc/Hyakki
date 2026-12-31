@echo off
setlocal
cd /d "%~dp0"
if not defined GODOT set "GODOT=D:\Godot\Godot_v4.8-stable_win64_console.exe"
:: Creating a folder fails if it exists, so two runs never share a log.
:pick
set "RUN=%TEMP%\hyakki-tests-%RANDOM%"
mkdir "%RUN%" 2>nul || goto pick
set "LOG=%RUN%\tests.log"
"%GODOT%" --headless --path . --import >nul 2>&1
"%GODOT%" --headless --path . -s res://tests/run_tests.gd >"%LOG%" 2>&1
set "RC=%ERRORLEVEL%"
type "%LOG%"
findstr /c:"SCRIPT ERROR" "%LOG%" >nul && set "RC=1"
rmdir /s /q "%RUN%"
exit /b %RC%
