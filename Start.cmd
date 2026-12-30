@echo off
setlocal
if not defined GODOT set "GODOT=%USERPROFILE%\OneDrive\Desktop\New folder (2)\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT%" (echo Godot was not found. Set GODOT to its path and start again. & pause & exit /b 1)
start "" "%GODOT%" --path "%~dp0launcher"
