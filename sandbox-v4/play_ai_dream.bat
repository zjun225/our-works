@echo off
chcp 65001 >nul
setlocal
set "PY=C:\Users\31781\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe"
"%PY%" "%~dp0ai_dream_game.py" %*
if "%~1"=="" pause
