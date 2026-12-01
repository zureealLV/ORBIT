@echo off
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install-Orbit-Autostart.ps1" -Remove
if errorlevel 1 pause
