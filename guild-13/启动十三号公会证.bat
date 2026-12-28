@echo off
chcp 65001 >nul
set "GAME=%~dp0"
set "GAME=%GAME:~0,-1%"
start "" "D:\dswork\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe" --path "%GAME%" --resolution 1600x900
