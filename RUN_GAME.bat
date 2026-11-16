@echo off
cd /d "%~dp0"
call _find_godot.bat
if not defined GODOT_GUI (
  echo Could not find Godot_v4.7.2-stable_win64.exe.
  echo Copy the Godot .exe files into this folder or the folder above it, then run this again.
  pause
  exit /b 1
)
rem First run imports artwork and audio, which can take a minute.
"%GODOT_CONSOLE%" --headless --path . --import >nul 2>&1
start "" "%GODOT_GUI%" --path .
