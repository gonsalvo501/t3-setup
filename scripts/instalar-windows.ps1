param(
    [switch]$Unattended
)

$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RootDir = Split-Path -Parent $ScriptDir
$TemplatesDir = Join-Path $RootDir "templates"

function Write-Title($text) {
    Write-Host ""
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "  $text" -ForegroundColor Cyan
    Write-Host "============================================================" -ForegroundColor Cyan
}

function Write-Ok($text) {
    Write-Host "  [OK] $text" -ForegroundColor Green
}

function Write-Warn($text) {
    Write-Host "  [!]  $text" -ForegroundColor Yellow
}

function Write-Err($text) {
    Write-Host "  [X]  $text" -ForegroundColor Red
}

function Ask-YesNo($prompt, [bool]$defaultYes = $true) {
    if ($Unattended) { return $defaultYes }
    $suffix = if ($defaultYes) { "[S/n]" } else { "[s/N]" }
    $answer = Read-Host "  $prompt $suffix"
    if ([string]::IsNullOrWhiteSpace($answer)) { return $defaultYes }
    return ($answer.Trim().ToLowerInvariant() -in @("s", "si", "y", "yes"))
}

function Ensure-ExecutionPolicy {
    try {
        $current = Get-ExecutionPolicy -Scope CurrentUser
        if ($current -in @("Undefined", "Restricted", "AllSigned")) {
            Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force -ErrorAction SilentlyContinue
            Write-Ok "Politica de PowerShell ajustada (CurrentUser = RemoteSigned) para permitir comandos npm."
        }
    } catch {}
}

function Ensure-UserPathEntry([string]$dir) {
    if (-not (Test-Path $dir)) { return }
    $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
    $parts = @()
    if (-not [string]::IsNullOrWhiteSpace($userPath)) {
        $parts = $userPath -split ";" | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
    }
    $normalizedTarget = $dir.TrimEnd('\', '/')
    $exists = $false
    foreach ($p in $parts) {
        if ($p.TrimEnd('\', '/').Equals($normalizedTarget, [System.StringComparison]::OrdinalIgnoreCase)) {
            $exists = $true
            break
        }
    }
    if (-not $exists) {
        $newPath = (@($parts) + $dir) -join ";"
        [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
    }
}

function Invoke-External([scriptblock]$cmd) {
    $prev = $ErrorActionPreference
    try {
        $ErrorActionPreference = "Continue"
        & $cmd
    } finally {
        $ErrorActionPreference = $prev
    }
}

function Refresh-SessionPath {
    $machinePath = [Environment]::GetEnvironmentVariable("Path", "Machine")
    $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
    $extra = @(
        (Join-Path $env:ProgramFiles "nodejs"),
        (Join-Path $env:APPDATA "npm"),
        (Join-Path $env:ProgramFiles "Git\cmd"),
        (Join-Path $env:USERPROFILE ".t3\bin"),
        (Join-Path $env:USERPROFILE ".local\bin"),
        (Join-Path $env:LOCALAPPDATA "agy\bin")
    ) | Where-Object { Test-Path $_ }
    $combined = @($machinePath, $userPath) + $extra | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
    $env:Path = ($combined -join ";")
}

function Get-NodeMajorVersion {
    $cmd = Get-Command node -ErrorAction SilentlyContinue
    if (-not $cmd) { return 0 }
    try {
        $ver = (& node --version).Trim()
        if ($ver -match '^v?(\d+)\.') {
            return [int]$Matches[1]
        }
    } catch {}
    return 0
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
    foreach ($root in $regRoots) {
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
        break
    }

    try {
        $wsh = New-Object -ComObject WScript.Shell
        $lnkDirs = @(
            (Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs"),
            (Join-Path $env:ProgramData "Microsoft\Windows\Start Menu\Programs"),
            ([Environment]::GetFolderPath("Desktop"))
        ) | Where-Object { $_ -and (Test-Path $_) }
        foreach ($ld in $lnkDirs) {
            $lnks = Get-ChildItem -Path $ld -Filter "*T3 Code*.lnk" -Recurse -ErrorAction SilentlyContinue
            foreach ($lnk in $lnks) {
                $target = $wsh.CreateShortcut($lnk.FullName).TargetPath
                if ($target -and (Test-Path $target)) { return $target }
            }
        }
    } catch {}

    return $null
}

function Ensure-Winget {
    $wg = Get-Command winget -ErrorAction SilentlyContinue
    return ($null -ne $wg)
}

Write-Title "Instalacion limpia: T3 Code Nightly + Codex + OpenCode"
Write-Host "  Este asistente instala las herramientas desde cero para tu propio" -ForegroundColor Gray
Write-Host "  usuario, sin copiar sesiones ni credenciales de otro ordenador." -ForegroundColor Gray
Ensure-ExecutionPolicy

# ------------------------------------------------------------------
# 1. Prerrequisitos (Git y Node.js >= 22)
# ------------------------------------------------------------------
Write-Title "1/5 Comprobando Git y Node.js"

$hasWinget = Ensure-Winget

$gitCmd = Get-Command git -ErrorAction SilentlyContinue
if ($gitCmd) {
    $gitVer = (& git --version)
    Write-Ok "Git ya esta instalado: $gitVer"
} else {
    Write-Warn "Git no esta instalado."
    if ($hasWinget -and (Ask-YesNo "Instalar Git automaticamente con winget?" $true)) {
        Invoke-External { winget install --id Git.Git -e --accept-package-agreements --accept-source-agreements }
        Refresh-SessionPath
        if (Get-Command git -ErrorAction SilentlyContinue) {
            Write-Ok "Git instalado correctamente."
        } else {
            Write-Warn "Git se instalo, pero puede requerir reiniciar la terminal."
        }
    } else {
        Write-Warn "Descarga Git manualmente en: https://git-scm.com/downloads/win"
    }
}

$nodeMajor = Get-NodeMajorVersion
if ($nodeMajor -ge 22) {
    Write-Ok "Node.js compatible instalado: $(& node --version)"
} else {
    if ($nodeMajor -gt 0) {
        Write-Warn "Node.js v$nodeMajor detectado, pero Codex CLI requiere Node.js v22 o superior."
    } else {
        Write-Warn "Node.js no esta instalado."
    }

    if ($hasWinget -and (Ask-YesNo "Instalar o actualizar Node.js LTS con winget?" $true)) {
        if ($nodeMajor -gt 0 -and $nodeMajor -lt 22) {
            Invoke-External { winget upgrade --id OpenJS.NodeJS.LTS -e --accept-package-agreements --accept-source-agreements }
            if ($LASTEXITCODE -ne 0) {
                Invoke-External { winget install --id OpenJS.NodeJS.LTS -e --accept-package-agreements --accept-source-agreements }
            }
        } else {
            Invoke-External { winget install --id OpenJS.NodeJS.LTS -e --accept-package-agreements --accept-source-agreements }
        }
        Refresh-SessionPath
        $nodeMajor = Get-NodeMajorVersion
        if ($nodeMajor -ge 22) {
            Write-Ok "Node.js listo: $(& node --version)"
        } else {
            Write-Err "Node.js se instalo, pero esta ventana aun no ve el nuevo PATH."
            Write-Warn "Cierra esta ventana, abre una nueva y vuelve a ejecutar Instalar-Todo.bat."
            exit 1
        }
    } else {
        Write-Err "Necesitas Node.js v22+ (https://nodejs.org/) para instalar Codex y OpenCode."
        exit 1
    }
}

# ------------------------------------------------------------------
# 2. T3 Code (Nightly) Desktop GUI
# ------------------------------------------------------------------
Write-Title "2/5 Instalando T3 Code (Nightly)"

$t3Procs = Get-Process -Name "T3 Code*" -ErrorAction SilentlyContinue
if ($t3Procs) {
    Write-Warn "Cerrando T3 Code para poder instalar/actualizar..."
    $t3Procs | Stop-Process -Force
    Start-Sleep -Seconds 2
}

$t3Exe = Find-T3CodeExe
$installT3Desktop = $true
if ($t3Exe -and (Test-Path $t3Exe)) {
    $verInfo = (Get-Item $t3Exe).VersionInfo.FileVersion
    Write-Ok "Ya tienes T3 Code instalado en: $t3Exe (version $verInfo)."
    $installT3Desktop = Ask-YesNo "Quieres descargar e instalar la ultima build Nightly de todas formas?" $false
}

if ($installT3Desktop) {
    $archSuffix = if ($env:PROCESSOR_ARCHITECTURE -eq "ARM64") { "arm64" } else { "x64" }
    Write-Host "  Buscando la ultima release Nightly en GitHub (arquitectura: $archSuffix)..." -ForegroundColor Gray
    try {
        $downloadUrl = $null
        $assetName = $null
        $tagName = $null

        # Metodo principal sin limite de API (HTML + expanded_assets)
        try {
            $relHtml = (Invoke-WebRequest -Uri "https://github.com/pingdotgg/t3code/releases" -UseBasicParsing -TimeoutSec 20).Content
            $tagMatch = [regex]::Match($relHtml, '/pingdotgg/t3code/releases/tag/(v[^"]+?-nightly\.[^"]+?)["\s]')
            if ($tagMatch.Success) {
                $tagName = $tagMatch.Groups[1].Value
                $expHtml = (Invoke-WebRequest -Uri "https://github.com/pingdotgg/t3code/releases/expanded_assets/$tagName" -UseBasicParsing -TimeoutSec 20).Content
                $exeMatch = [regex]::Match($expHtml, "/pingdotgg/t3code/releases/download/[^""]+/T3-Code-[^""]+-$archSuffix\.exe")
                if ($exeMatch.Success) {
                    $downloadUrl = "https://github.com" + $exeMatch.Value
                    $assetName = [System.IO.Path]::GetFileName($exeMatch.Value)
                }
            }
        } catch {}

        # Respaldo via API de GitHub
        if (-not $downloadUrl) {
            $headers = @{ "User-Agent" = "T3Code-Friend-Installer" }
            $releases = Invoke-RestMethod -Uri "https://api.github.com/repos/pingdotgg/t3code/releases?per_page=20" -Headers $headers -TimeoutSec 20
            $nightly = $releases | Where-Object { $_.prerelease -and $_.tag_name -match '-nightly\.' } | Select-Object -First 1
            if (-not $nightly) {
                throw "No se encontro ninguna release Nightly en las ultimas 20 publicaciones."
            }
            $tagName = $nightly.tag_name
            $assetPattern = "^T3-Code-.*-$archSuffix\.exe$"
            $asset = $nightly.assets | Where-Object { $_.name -match $assetPattern } | Select-Object -First 1
            if (-not $asset) {
                throw "No se encontro el instalador Windows ($assetPattern) en $tagName."
            }
            $downloadUrl = $asset.browser_download_url
            $assetName = $asset.name
        }

        $installerPath = Join-Path $env:TEMP $assetName
        Write-Host "  Descargando $assetName ($tagName)..." -ForegroundColor Gray
        $curlExe = Get-Command curl.exe -ErrorAction SilentlyContinue
        $downloaded = $false
        if ($curlExe) {
            Invoke-External { & curl.exe -fL --retry 3 --progress-bar -o $installerPath $downloadUrl }
            if ($LASTEXITCODE -eq 0 -and (Test-Path $installerPath) -and (Get-Item $installerPath).Length -gt 10MB) {
                $downloaded = $true
            }
        }
        if (-not $downloaded) {
            $savedProgress = $ProgressPreference
            try {
                $ProgressPreference = "SilentlyContinue"
                Invoke-WebRequest -Uri $downloadUrl -OutFile $installerPath -UseBasicParsing -TimeoutSec 300
            } finally {
                $ProgressPreference = $savedProgress
            }
        }

        Write-Host "  Ejecutando el instalador de T3 Code Nightly..." -ForegroundColor Gray
        if ($Unattended) {
            Write-Host "  (Instalacion automatica en segundo plano, espera unos segundos...)" -ForegroundColor DarkGray
            $proc = Start-Process -FilePath $installerPath -ArgumentList "/S" -Wait -PassThru
            if ($proc.ExitCode -ne 0) {
                Write-Warn "El modo silencioso (/S) devolvio codigo $($proc.ExitCode). Reintentando instalador visual..."
                $proc = Start-Process -FilePath $installerPath -Wait -PassThru
            }
        } else {
            Write-Host "  (Sigue el asistente si aparece en pantalla; es rapido)" -ForegroundColor DarkGray
            $proc = Start-Process -FilePath $installerPath -Wait -PassThru
        }
        $t3Exe = Find-T3CodeExe
        if ($proc -and $proc.ExitCode -eq 0 -and $t3Exe -and (Test-Path $t3Exe)) {
            Write-Ok "T3 Code Nightly ($tagName) instalado correctamente en: $t3Exe"
        } else {
            $code = if ($proc) { $proc.ExitCode } else { "desconocido" }
            Write-Err "El instalador termino con codigo $code o no se encontro T3 Code instalado."
        }
        Remove-Item $installerPath -Force -ErrorAction SilentlyContinue
    } catch {
        Write-Err "No se pudo descargar automaticamente T3 Code Nightly: $($_.Exception.Message)"
        Write-Warn "Puedes descargarlo manualmente desde: https://github.com/pingdotgg/t3code/releases"
    }
}

Write-Host "  Instalando/verificando CLI 't3' (canal nightly)..." -ForegroundColor DarkGray
if (Ask-YesNo "Instalar la CLI independiente de T3 Code (canal nightly)?" $true) {
    try {
        powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -Command '$env:T3CODE_CHANNEL="nightly"; irm https://t3.codes/install.ps1 | iex'
        if ($LASTEXITCODE -eq 0) {
            Ensure-UserPathEntry (Join-Path $env:USERPROFILE ".local\bin")
            Refresh-SessionPath
            Write-Ok "CLI independiente de T3 Code instalada."
        } else {
            Write-Warn "La instalacion de la CLI independiente devolvio codigo $LASTEXITCODE."
        }
    } catch {
        Write-Warn "No se pudo instalar la CLI independiente: $($_.Exception.Message)"
    }
}

# ------------------------------------------------------------------
# 3. OpenAI Codex CLI (@openai/codex)
# ------------------------------------------------------------------
Write-Title "3/5 Instalando OpenAI Codex CLI (@openai/codex)"

$npmBin = if (Get-Command npm.cmd -ErrorAction SilentlyContinue) { "npm.cmd" } else { "npm" }

if (Ask-YesNo "Instalar o actualizar OpenAI Codex CLI globalmente via npm?" $true) {
    Invoke-External { & $npmBin install -g @openai/codex@latest }
    if ($LASTEXITCODE -ne 0) {
        Write-Err "Fallo la instalacion de @openai/codex."
    } else {
        Ensure-UserPathEntry (Join-Path $env:APPDATA "npm")
        Refresh-SessionPath
        $codexCmd = Get-Command codex -ErrorAction SilentlyContinue
        if ($codexCmd) {
            Write-Ok "Codex instalado: $(& codex --version)"
        } else {
            Write-Warn "Se instalo @openai/codex, reinicia la terminal para usar el comando 'codex'."
        }
    }
}

# ------------------------------------------------------------------
# 4. OpenCode CLI (@opencode/cli)
# ------------------------------------------------------------------
Write-Title "4/5 Instalando OpenCode CLI (@opencode/cli)"

if (Ask-YesNo "Instalar o actualizar OpenCode CLI (@opencode/cli) globalmente via npm?" $true) {
    Invoke-External { & $npmBin install -g @opencode/cli@latest }
    if ($LASTEXITCODE -ne 0) {
        Write-Err "Fallo la instalacion de @opencode/cli."
    } else {
        Ensure-UserPathEntry (Join-Path $env:APPDATA "npm")
        Refresh-SessionPath
        $opencodeCmd = Get-Command opencode -ErrorAction SilentlyContinue
        if ($opencodeCmd) {
            Write-Ok "OpenCode instalado: $(& opencode --version)"
        } else {
            Write-Warn "Se instalo @opencode/cli, reinicia la terminal para usar el comando 'opencode'."
        }
    }
}

# ------------------------------------------------------------------
# 5. Antigravity CLI (agy)
# ------------------------------------------------------------------
Write-Title "5/6 Instalando Antigravity CLI (agy)"

$agyCmd = Get-Command agy -ErrorAction SilentlyContinue
if (-not $agyCmd -and (Test-Path (Join-Path $env:LOCALAPPDATA "agy\bin\agy.exe"))) {
    Refresh-SessionPath
    $agyCmd = Get-Command agy -ErrorAction SilentlyContinue
}

if ($agyCmd) {
    Write-Ok "Antigravity CLI (agy) ya esta instalado: $($agyCmd.Source)"
} else {
    if (Ask-YesNo "Instalar Antigravity CLI (agy) desde antigravity.google?" $true) {
        try {
            Invoke-External {
                powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -Command '$ProgressPreference="SilentlyContinue"; irm https://antigravity.google/cli/install.ps1 | iex'
            }
            Ensure-UserPathEntry (Join-Path $env:LOCALAPPDATA "agy\bin")
            Refresh-SessionPath
            $agyCmd = Get-Command agy -ErrorAction SilentlyContinue
            if ($agyCmd) {
                Write-Ok "Antigravity CLI (agy) instalado correctamente."
            } else {
                Write-Warn "Se ejecuto el instalador de Antigravity CLI; si no aparece 'agy', reinicia la terminal."
            }
        } catch {
            Write-Warn "No se pudo instalar Antigravity CLI automaticamente: $($_.Exception.Message)"
        }
    }
}

# ------------------------------------------------------------------
# 6. Plantillas de configuracion limpia (sin credenciales)
# ------------------------------------------------------------------
Write-Title "6/6 Configuracion base limpia"

$codexDir = Join-Path $env:USERPROFILE ".codex"
$codexConfigDest = Join-Path $codexDir "config.toml"
$codexTemplate = Join-Path $TemplatesDir "codex-config.toml"

if (-not (Test-Path $codexConfigDest)) {
    if (Ask-YesNo "Crear configuracion base recomendada para Codex en Windows ($codexConfigDest)?" $true) {
        New-Item -ItemType Directory -Force -Path $codexDir | Out-Null
        Copy-Item -Path $codexTemplate -Destination $codexConfigDest
        Write-Ok "Creado $codexConfigDest (sandbox = unelevated para Windows)."
    }
} else {
    Write-Ok "Ya existe $codexConfigDest (se respeta tu configuracion actual)."
}

$opencodeDir = Join-Path $env:USERPROFILE ".config\opencode"
$opencodeConfigDest = Join-Path $opencodeDir "opencode.json"
$opencodeTemplate = Join-Path $TemplatesDir "opencode.starter.json"

if (-not (Test-Path $opencodeConfigDest)) {
    if (Ask-YesNo "Crear archivo inicial limpio para OpenCode ($opencodeConfigDest)?" $true) {
        New-Item -ItemType Directory -Force -Path $opencodeDir | Out-Null
        Copy-Item -Path $opencodeTemplate -Destination $opencodeConfigDest
        Write-Ok "Creado $opencodeConfigDest."
    }
} else {
    Write-Ok "Ya existe $opencodeConfigDest (se respeta tu configuracion actual)."
}

$t3UserDataDir = Join-Path $env:USERPROFILE ".t3\userdata"
$t3SettingsDest = Join-Path $t3UserDataDir "settings.json"
$t3SettingsTemplate = Join-Path $TemplatesDir "t3-settings.starter.json"

if (-not (Test-Path $t3SettingsDest)) {
    if (Ask-YesNo "Activar Antigravity, Codex y OpenCode con seguimiento de uso en T3 Code ($t3SettingsDest)?" $true) {
        New-Item -ItemType Directory -Force -Path $t3UserDataDir | Out-Null
        Copy-Item -Path $t3SettingsTemplate -Destination $t3SettingsDest
        Write-Ok "Creado $t3SettingsDest (Antigravity, Codex y OpenCode activados con usageAccess = allowed)."
    }
} else {
    Write-Ok "Ya existe $t3SettingsDest (se respeta tu configuracion actual de T3 Code)."
}

# ------------------------------------------------------------------
# Resumen final
# ------------------------------------------------------------------
Write-Title "Instalacion completada"
Write-Host "  Siguientes pasos para usar T3 Code con tus propias cuentas:" -ForegroundColor White
Write-Host "    1. Ejecuta 'Configurar-Cuentas.bat' (o en terminal):" -ForegroundColor Gray
Write-Host "         codex login            (tu cuenta ChatGPT o API key de OpenAI)" -ForegroundColor Cyan
Write-Host "         opencode auth login    (tu proveedor: OpenCode, NVIDIA, Anthropic, etc.)" -ForegroundColor Cyan
Write-Host "         agy login              (tu cuenta de Google / Antigravity)" -ForegroundColor Cyan
Write-Host "    2. Abre 'T3 Code (Nightly)' desde el menu Inicio." -ForegroundColor Gray
Write-Host "    3. En T3 Code -> Ajustes (Settings) -> Providers, activa Antigravity, Codex y OpenCode." -ForegroundColor Gray
Write-Host ""

if ($Unattended) {
    Write-Host "  Abriendo el menu de configuracion de cuentas..." -ForegroundColor Green
    & (Join-Path $ScriptDir "configurar-cuentas.ps1")
} else {
    if (Ask-YesNo "Quieres abrir ahora el asistente de cuentas (Configurar-Cuentas)?" $true) {
        & (Join-Path $ScriptDir "configurar-cuentas.ps1")
    } elseif ($t3Exe -and (Test-Path $t3Exe) -and (Ask-YesNo "Quieres abrir T3 Code (Nightly) ahora?" $true)) {
        Start-Process -FilePath $t3Exe
    }
}
