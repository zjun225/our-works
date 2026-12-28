@echo off
setlocal enabledelayedexpansion
set "P=%~dp0game.html"
if not exist "!P!" (
  echo [x] game.html not found
  pause
  exit /b 1
)
set "URL=file:///!P:\=/!"
set "UDD=%LOCALAPPDATA%\dswork\qideng-profile"
set "EDGE=C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
if not exist "!EDGE!" set "EDGE=C:\Program Files\Microsoft\Edge\Application\msedge.exe"
if not exist "!EDGE!" (
  start "" "!P!"
  exit /b 0
)
start "" "!EDGE!" --app="!URL!" --user-data-dir="!UDD!" --disable-gpu --no-first-run --no-default-browser-check --window-size=1440,920
exit /b 0
