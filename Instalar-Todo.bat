@echo off
chcp 65001 >nul
setlocal
title Instalador 1-Clic: T3 Code Nightly + Codex + OpenCode
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\instalar-windows.ps1" -Unattended
echo.
pause
