@echo off
rem Locates the Godot 4.7.2 executables. Sets GODOT_GUI and GODOT_CONSOLE.
rem Put the two Godot .exe files either in this folder, in the folder above it,
rem or set the GODOT_DIR environment variable to the folder that holds them.
set "GODOT_GUI="
set "GODOT_CONSOLE="
for %%D in ("%GODOT_DIR%" "%~dp0" "%~dp0.." "%~dp0..\Godot") do (
  if not defined GODOT_GUI if exist "%%~D\Godot_v4.7.2-stable_win64.exe" set "GODOT_GUI=%%~D\Godot_v4.7.2-stable_win64.exe"
  if not defined GODOT_CONSOLE if exist "%%~D\Godot_v4.7.2-stable_win64_console.exe" set "GODOT_CONSOLE=%%~D\Godot_v4.7.2-stable_win64_console.exe"
)
if not defined GODOT_CONSOLE set "GODOT_CONSOLE=%GODOT_GUI%"
if not defined GODOT_GUI set "GODOT_GUI=%GODOT_CONSOLE%"
exit /b 0
