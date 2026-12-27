@echo off
setlocal
where pwsh.exe >nul 2>nul
if errorlevel 1 (
  echo ShellOps requires PowerShell 7.2 or later.
  echo Install PowerShell 7, then run this launcher again.
  echo https://aka.ms/powershell
  pause
  exit /b 1
)
pwsh.exe -NoLogo -NoProfile -File "%~dp0src\ShellOps.ps1"
set "EXITCODE=%ERRORLEVEL%"
if not "%EXITCODE%"=="0" (
  echo.
  echo ShellOps exited with code %EXITCODE%.
  pause
)
exit /b %EXITCODE%
