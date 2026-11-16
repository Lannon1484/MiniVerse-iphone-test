@echo off
cd /d "%~dp0"
call _find_godot.bat
if not defined GODOT_GUI (
  echo Could not find Godot_v4.7.2-stable_win64.exe. Copy it into this folder or the folder above, then run again.
  pause
  exit /b 1
)
start "" "%GODOT_GUI%" --path . res://scenes/LevelPlayground.tscn
