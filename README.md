<img src="assets/icon.svg" width="64" height="64" alt="">

# Instalar T3 Code Nightly + Codex + OpenCode (Instalación limpia)

Este repositorio instala **desde cero y de forma automática** en Windows (y con script equivalente para macOS/Linux) tu propio entorno independiente con:

1. **T3 Code (Nightly)** — La interfaz gráfica de escritorio (control plane para tus agentes de programación).
2. **OpenAI Codex CLI** (`@openai/codex`) — El agente oficial de OpenAI (funciona tanto dentro de T3 Code como en terminal).
3. **OpenCode CLI** (`@opencode/cli`) — Agente multi-proveedor (modelos gratuitos de OpenCode, NVIDIA, Anthropic, OpenRouter, modelos locales, etc.), integrado dentro de T3 Code y usable en terminal.

> **Importante:** No se transfiere ninguna sesión, API key, historial ni proyecto de otro ordenador. Tendrás tu propia carpeta (`%USERPROFILE%\.t3`, `%USERPROFILE%\.codex` y `%USERPROFILE%\.config\opencode`), tu propia interfaz y tus propias cuentas.

---

## Instalación rápida en Windows (elige la forma que prefieras)

### Opción A — 1 solo comando en PowerShell (sin descargar nada antes)
Abre **PowerShell** (o **Windows Terminal**) y pega esto:

```powershell
irm https://raw.githubusercontent.com/sanjurjogon-crypto/poner-t3code-en-el-ordenador-de-un-amigo/main/instalar.ps1 | iex
```

### Opción B — Con doble clic (descargando el repositorio)
1. En GitHub pulsa **Code -> Download ZIP** (o clona el repo con `git clone`).
2. Abre la carpeta descargada y haz doble clic en **[`Instalar-Todo.bat`](Instalar-Todo.bat)**.
   - Si Windows muestra *"Windows protegió su PC"*, pulsa **Más información -> Ejecutar de todas formas**.

---

### ¿Qué hace automáticamente el instalador?
1. Comprueba e instala **Git** y **Node.js LTS (v22+)** con `winget` si faltan.
2. Descarga desde las releases oficiales de `pingdotgg/t3code` la última build **Nightly** de escritorio para Windows (`x64` o `arm64`) y la instala silenciosamente.
3. Instala **`@openai/codex@latest`** y **`@opencode/cli@latest`** globalmente vía `npm`.
4. Crea las configuraciones base limpias (`%USERPROFILE%\.codex\config.toml` con `sandbox = "unelevated"` y `%USERPROFILE%\.config\opencode\opencode.json`) si no existen.
5. Al acabar, abre directamente el menú **[`Configurar-Cuentas.bat`](Configurar-Cuentas.bat)** para que inicies sesión con tus cuentas y abras T3 Code.

---

## Configurar tus propias cuentas e interfaz

Desde el menú que se abre al terminar (o ejecutando **`Configurar-Cuentas.bat`** más adelante):

### 1. Conectar Codex (opción `[1]` o `codex login`)
Inicia sesión con tu cuenta de ChatGPT (Plus/Pro/Team) o introduce tu clave API de OpenAI:
```powershell
codex login
codex login status
```

### 2. Conectar OpenCode (opción `[2]` o `opencode auth login`)
Elige el proveedor que quieras usar (por ejemplo **OpenCode**, **NVIDIA NIM**, **Anthropic**, **OpenAI**, **Google**, etc.) e inicia sesión o pega tu API key:
```powershell
opencode auth login
opencode auth list
opencode models
```

> **Tip:** OpenCode incluye modelos gratuitos bajo el proveedor `opencode` (como los modelos `-free`), y también puedes añadir gratis una cuenta de NVIDIA NIM desde `build.nvidia.com`.
> - **Para adjuntar muchos PDFs al chat:** usa **`opencode/subq-savant-1.4-free`** (4M de contexto, soporta `pdf`) o **`opencode/muse-ember-1.1-free`** (1M, soporta `pdf`).
> - **Para código rápido gratis:** **`opencode/deepseek-v4.1-flash-free`** (200k, `text, image`) o los modelos gratuitos de **NVIDIA** (`nvidia/nemotron-3-ultra-550b-a55b`, `z-ai/glm-5.3-flash`, 1M). *(Nota: los de NVIDIA y DeepSeek no aceptan PDF adjunto directo, pero sí pueden leer carpetas de PDFs mediante scripts).*
> - **Ver consumo en T3 Code:** el uso de **Codex** aparece en **Uso → Límites**; el de **OpenCode** con modelos gratuitos/NVIDIA aparece en **Uso → Tokens** (en **Límites** solo aparece si conectas **OpenCode Go** o un presupuesto en OpenCode Console).

### 3. Activar todo en T3 Code (Nightly)
1. Abre **T3 Code (Nightly)** (desde el menú Inicio o pulsando `[5]` en `Configurar-Cuentas.bat`).
2. En el primer arranque, T3 Code creará tu propia interfaz limpia y el comando `t3` en terminal.
3. Ve a **Settings (Ajustes) -> Providers** y activa:
   - **Codex** (detectará tu instalación/sesión de Codex).
   - **OpenCode** (mostrará tus proveedores y modelos configurados en OpenCode).
4. Abre cualquier carpeta de proyecto y ya puedes trabajar en tus propios hilos.

---

## Instalación en macOS / Linux

```bash
git clone https://github.com/sanjurjogon-crypto/poner-t3code-en-el-ordenador-de-un-amigo.git
cd poner-t3code-en-el-ordenador-de-un-amigo
chmod +x scripts/instalar-mac-linux.sh
./scripts/instalar-mac-linux.sh
```

---

## Estructura del repositorio

```text
.
├── Instalar-Todo.bat               # Instalador automático 1-clic (Windows)
├── Configurar-Cuentas.bat          # Menú para iniciar sesión, diagnosticar y abrir T3 Code
├── instalar.ps1                    # Bootstrapper remoto para instalar con 1 comando desde GitHub
├── README.md                       # Esta guía
├── scripts/
│   ├── instalar-windows.ps1        # Instalador PowerShell (soporta modo -Unattended)
│   ├── configurar-cuentas.ps1      # Menú interactivo de login y diagnóstico
│   └── instalar-mac-linux.sh       # Instalador equivalente para macOS / Linux
└── templates/
    ├── codex-config.toml           # Config base limpia de Codex para Windows (sandbox unelevated)
    ├── opencode.starter.json       # Config base limpia de OpenCode (sin claves)
    └── t3-settings.starter.json    # Activa Codex y OpenCode con seguimiento de uso (usageAccess)
```

---

## Solución de problemas comunes

- **"No se reconoce `node`, `npm`, `codex` o `opencode`":**
  Cierra todas las ventanas de PowerShell/CMD y abre una nueva para que Windows recargue el `PATH`.
- **Error de versión de Node.js en Codex:**
  `@openai/codex` requiere **Node.js 22 o superior** (`node -v`). Actualiza con `winget upgrade OpenJS.NodeJS.LTS`.
- **Codex da error de permisos/sandbox en Windows:**
  Comprueba que `%USERPROFILE%\.codex\config.toml` contiene `[windows]` con `sandbox = "unelevated"`, o ejecuta `codex doctor`.
- **T3 Code Nightly no muestra algún proveedor:**
  Entra en **Settings -> Providers** dentro de T3 Code Nightly, verifica que el proveedor está activado (`Enabled`) y que `codex --version` / `opencode --version` responden en terminal.
