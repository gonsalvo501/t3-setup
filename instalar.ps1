# Instalador remoto en 1 linea para Windows PowerShell:
#   irm https://raw.githubusercontent.com/sanjurjogon-crypto/poner-t3code-en-el-ordenador-de-un-amigo/main/instalar.ps1 | iex

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$repoZip = "https://github.com/sanjurjogon-crypto/poner-t3code-en-el-ordenador-de-un-amigo/archive/refs/heads/main.zip"
$installDir = Join-Path $env:USERPROFILE "T3Code-Amigo-Setup"
$zipPath = Join-Path $env:TEMP "t3code-amigo-setup.zip"
$extractTmp = Join-Path $env:TEMP "t3code-amigo-extract"

Write-Host ""
Write-Host "Descargando instalador desde GitHub..." -ForegroundColor Cyan
Invoke-WebRequest -Uri $repoZip -OutFile $zipPath -UseBasicParsing

if (Test-Path $extractTmp) { Remove-Item $extractTmp -Recurse -Force }
Expand-Archive -Path $zipPath -DestinationPath $extractTmp -Force
$innerDir = Get-ChildItem -Path $extractTmp -Directory | Select-Object -First 1
if (-not $innerDir) {
    throw "No se pudo extraer el repositorio correctamente."
}

if (Test-Path $installDir) { Remove-Item $installDir -Recurse -Force }
Move-Item -Path $innerDir.FullName -Destination $installDir
Remove-Item $zipPath, $extractTmp -Recurse -Force -ErrorAction SilentlyContinue

Write-Host "Iniciando instalacion automatica en $installDir..." -ForegroundColor Green
& powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File (Join-Path $installDir "scripts\instalar-windows.ps1") -Unattended
