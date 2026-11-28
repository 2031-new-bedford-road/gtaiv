@echo off
setlocal
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0build-cloudflare.ps1"
if errorlevel 1 (
  echo.
  echo Cloudflare packaging failed.
  pause
  exit /b 1
)
echo.
pause
