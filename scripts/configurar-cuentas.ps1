$ErrorActionPreference = "Continue"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$machinePath = [Environment]::GetEnvironmentVariable("Path", "Machine")
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
$extraPath = @(
    (Join-Path $env:ProgramFiles "nodejs"),
    (Join-Path $env:APPDATA "npm"),
    (Join-Path $env:USERPROFILE ".t3\bin"),
    (Join-Path $env:USERPROFILE ".local\bin"),
    (Join-Path $env:LOCALAPPDATA "agy\bin")
) | Where-Object { Test-Path $_ }
$env:Path = ((@($machinePath, $userPath) + $extraPath | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }) -join ";")

function Write-Header($title) {
    Write-Host ""
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "  $title" -ForegroundColor Cyan
    Write-Host "============================================================" -ForegroundColor Cyan
}

function Find-T3CodeExe {
    $candidates = @(
        (Join-Path $env:LOCALAPPDATA "Programs\t3code\T3 Code (Nightly).exe"),
        (Join-Path $env:LOCALAPPDATA "Programs\t3code\T3 Code.exe"),
        (Join-Path $env:ProgramFiles "t3code\T3 Code (Nightly).exe"),
        (Join-Path $env:ProgramFiles "t3code\T3 Code.exe"),
        (Join-Path ${env:ProgramFiles(x86)} "t3code\T3 Code (Nightly).exe"),
        (Join-Path $env:USERPROFILE "scoop\apps\t3code\current\T3 Code (Nightly).exe"),
        (Join-Path $env:USERPROFILE "scoop\apps\t3code\current\T3 Code.exe")
    )
    foreach ($c in $candidates) {
        if ($c -and (Test-Path $c)) { return $c }
    }
    $regRoots = @(
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )
    $apps = Get-ItemProperty $regRoots -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -match "T3 Code" }
    foreach ($app in $apps) {
        if ($app.DisplayIcon) {
            $iconPath = ($app.DisplayIcon -split ",")[0].Trim('"')
            if ($iconPath -match '\.exe$' -and (Test-Path $iconPath)) { return $iconPath }
        }
        if ($app.InstallLocation -and (Test-Path $app.InstallLocation)) {
            $exe = Get-ChildItem -Path $app.InstallLocation -Filter "T3 Code*.exe" -File -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($exe) { return $exe.FullName }
        }
    }
    return $null
}

function Show-Status {
    Write-Header "Estado actual de herramientas y sesiones"

    $t3Exe = Find-T3CodeExe
    if ($t3Exe -and (Test-Path $t3Exe)) {
        $ver = (Get-Item $t3Exe).VersionInfo.FileVersion
        Write-Host "  [OK] T3 Code Nightly: $ver ($t3Exe)" -ForegroundColor Green
    } else {
        Write-Host "  [X]  T3 Code Nightly: No encontrado" -ForegroundColor Red
    }

    if (Get-Command codex -ErrorAction SilentlyContinue) {
        Write-Host "  [OK] Codex CLI: $(& codex --version)" -ForegroundColor Green
        Write-Host "       Estado de sesion Codex:" -ForegroundColor Gray
        & codex login status 2>&1 | ForEach-Object { Write-Host "         $_" -ForegroundColor DarkGray }
    } else {
        Write-Host "  [X]  Codex CLI: No encontrado en PATH" -ForegroundColor Red
    }

    if (Get-Command opencode -ErrorAction SilentlyContinue) {
        Write-Host "  [OK] OpenCode CLI: $(& opencode --version)" -ForegroundColor Green
        Write-Host "       Cuentas OpenCode configuradas:" -ForegroundColor Gray
        & opencode auth list 2>&1 | ForEach-Object { Write-Host "         $_" -ForegroundColor DarkGray }
    } else {
        Write-Host "  [X]  OpenCode CLI: No encontrado en PATH" -ForegroundColor Red
    }

    if (Get-Command agy -ErrorAction SilentlyContinue) {
        Write-Host "  [OK] Antigravity CLI (agy): instalado" -ForegroundColor Green
        & agy login --status 2>&1 | Out-Null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "       Cuenta Antigravity: vinculada" -ForegroundColor DarkGray
        } else {
            Write-Host "       Cuenta Antigravity: sin iniciar sesion (usa opcion [3])" -ForegroundColor DarkGray
        }
    } else {
        Write-Host "  [X]  Antigravity CLI (agy): No encontrado en PATH" -ForegroundColor Red
    }
}

while ($true) {
    Show-Status
    Write-Host ""
    Write-Host "  Elige una opcion:" -ForegroundColor White
    Write-Host "    [1] Iniciar sesion en Codex (ChatGPT / OpenAI API)" -ForegroundColor Cyan
    Write-Host "    [2] Iniciar sesion en OpenCode (OpenCode Zen / NVIDIA / Anthropic / etc.)" -ForegroundColor Cyan
    Write-Host "    [3] Vincular cuenta de Antigravity (agy login)" -ForegroundColor Cyan
    Write-Host "    [4] Diagnosticar Codex (codex doctor)" -ForegroundColor Cyan
    Write-Host "    [5] Ver modelos disponibles en OpenCode (opencode models)" -ForegroundColor Cyan
    Write-Host "    [6] Ver cuota de Antigravity (agy usage)" -ForegroundColor Cyan
    Write-Host "    [7] Abrir T3 Code (Nightly)" -ForegroundColor Green
    Write-Host "    [0] Salir" -ForegroundColor Gray
    Write-Host ""

    $choice = Read-Host "  Opcion"
    switch ($choice.Trim()) {
        "1" {
            if (Get-Command codex -ErrorAction SilentlyContinue) {
                & codex login
            } else {
                Write-Host "  Codex no esta instalado o falta reiniciar la terminal." -ForegroundColor Red
            }
        }
        "2" {
            if (Get-Command opencode -ErrorAction SilentlyContinue) {
                & opencode auth login
            } else {
                Write-Host "  OpenCode no esta instalado o falta reiniciar la terminal." -ForegroundColor Red
            }
        }
        "3" {
            if (Get-Command agy -ErrorAction SilentlyContinue) {
                & agy login
            } else {
                Write-Host "  Antigravity CLI (agy) no esta instalado. Instalando ahora..." -ForegroundColor Yellow
                powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -Command '$ProgressPreference="SilentlyContinue"; irm https://antigravity.google/cli/install.ps1 | iex'
                $agyDir = Join-Path $env:LOCALAPPDATA "agy\bin"
                if (Test-Path $agyDir) { $env:Path = "$env:Path;$agyDir" }
                if (Get-Command agy -ErrorAction SilentlyContinue) {
                    & agy login
                } else {
                    Write-Host "  No se pudo ejecutar agy tras instalar; reinicia la terminal." -ForegroundColor Red
                }
            }
        }
        "4" {
            if (Get-Command codex -ErrorAction SilentlyContinue) {
                & codex doctor
            }
        }
        "5" {
            if (Get-Command opencode -ErrorAction SilentlyContinue) {
                & opencode models
            }
        }
        "6" {
            if (Get-Command agy -ErrorAction SilentlyContinue) {
                & agy usage
            } else {
                Write-Host "  Antigravity CLI (agy) no esta instalado." -ForegroundColor Red
            }
        }
        "7" {
            $t3Exe = Find-T3CodeExe
            if ($t3Exe -and (Test-Path $t3Exe)) {
                Start-Process -FilePath $t3Exe
            } else {
                Write-Host "  No se encontro T3 Code instalado." -ForegroundColor Red
            }
        }
        "0" {
            break
        }
        default {
            Write-Host "  Opcion no valida." -ForegroundColor Yellow
        }
    }

    if ($choice.Trim() -eq "0") { break }
}
