@echo off
setlocal
cd /d "%~dp0"
if not defined GODOT set "GODOT=D:\Godot\Godot_v4.8-stable_win64_console.exe"
"%GODOT%" --headless --path . --import >nul 2>&1
"%GODOT%" --path . res://src/sandbox/sandbox.tscn
