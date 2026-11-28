@echo off
setlocal
set "ROOT=%~dp0.."
set "DIST=%ROOT%\cloudflare-dist"

if not exist "%ROOT%\web\build\link\gta4.wasm" (
  echo The built web runtime is missing from web\build\link.
  pause
  exit /b 1
)
if not exist "%ROOT%\LibertyRecompLib\aes_key.bin" (
  echo The AES key file is missing from LibertyRecompLib.
  pause
  exit /b 1
)

if exist "%DIST%" rmdir /s /q "%DIST%"
mkdir "%DIST%\app0\hub"
mkdir "%DIST%\app0\fonts"
mkdir "%DIST%\iso"

xcopy "%ROOT%\web\build\link\*" "%DIST%\" /e /i /h /y >nul
if errorlevel 1 goto failed
xcopy "%ROOT%\ps5\package\hub\*" "%DIST%\app0\hub\" /e /i /h /y >nul
if errorlevel 1 goto failed
xcopy "%ROOT%\ps5\assets\fonts\*" "%DIST%\app0\fonts\" /e /i /h /y >nul
if errorlevel 1 goto failed
copy /y "%ROOT%\LibertyRecompLib\aes_key.bin" "%DIST%\iso\aes_key" >nul
if errorlevel 1 goto failed

echo.
echo Cloudflare Pages files are ready in:
echo %DIST%
echo.
echo Upload the CONTENTS of cloudflare-dist to Cloudflare Pages.
echo Do not put your ISO or Title Update in this folder.
pause
exit /b 0

:failed
echo.
echo Packaging failed. Check that the repository folders are complete.
pause
exit /b 1
