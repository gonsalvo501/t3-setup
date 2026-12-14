@echo off
chcp 65001 >nul
setlocal
title Configuracion de cuentas - T3 Code + Codex + OpenCode
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\configurar-cuentas.ps1"
echo.
pause
