@echo off
setlocal
title LG Kids Recovery
set "WINPS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%WINPS%" (
  echo Windows PowerShell is unavailable. Install PowerShell 7 from https://aka.ms/powershell
  pause
  exit /b 1
)
"%WINPS%" -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0LG-Kids-Pomoc.ps1" %*
set "RESULT=%ERRORLEVEL%"
if not "%RESULT%"=="0" (
  echo.
  echo Start failed with exit code %RESULT%. See the message above.
  pause
)
exit /b %RESULT%
