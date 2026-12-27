@echo off
setlocal
set "ROOT=%~dp0.."
set "CSC=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if not exist "%CSC%" set "CSC=%WINDIR%\Microsoft.NET\Framework\v4.0.30319\csc.exe"
if not exist "%CSC%" (
  echo .NET Framework 4 C# compiler not found.
  exit /b 1
)
if not exist "%ROOT%\dist" mkdir "%ROOT%\dist"
"%CSC%" /nologo /target:exe /platform:anycpu /optimize+ /out:"%ROOT%\dist\LG-Kids-Recovery-Windows.exe" /resource:"%ROOT%\LG-Kids-Pomoc.ps1",LG-Kids-Pomoc.ps1 "%~dp0Launcher.cs"
exit /b %ERRORLEVEL%
