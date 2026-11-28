@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoLogo -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0Minecraft-Farm.ps1"
if errorlevel 1 (
  echo.
  echo Le script n'a pas pu demarrer. Voir l'erreur ci-dessus.
  pause
)
