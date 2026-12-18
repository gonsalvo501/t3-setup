<img src="assets/icon.svg" width="64" height="64" alt="">

# T3code ayudas — Instalar T3 Code Nightly + Codex + OpenCode + Antigravity

> **Instalación en 1 paso (Windows):** abre **PowerShell**, pulsa el botón de copiar en el recuadro de abajo, pégalo y pulsa **Enter**.

```powershell
irm https://raw.githubusercontent.com/sanjurjogon-crypto/T3code-ayudas/main/instalar.ps1 | iex
```

Este repositorio monta **desde cero y de forma automática** un entorno limpio e independiente con:
1. **T3 Code (Nightly)** — La interfaz gráfica de escritorio.
2. **OpenAI Codex CLI** (`@openai/codex`) — El agente oficial de OpenAI.
3. **OpenCode CLI** (`@opencode/cli`) — Agente multi-proveedor (modelos gratuitos de OpenCode, NVIDIA, Anthropic, OpenRouter, etc.).
4. **Antigravity CLI** (`agy`) — Para vincular tu cuenta de Google / Antigravity dentro de T3 Code.

*No se transfiere ninguna sesión, clave API ni proyecto de otro ordenador: cada usuario tiene sus propias carpetas (`%USERPROFILE%\.t3`, `%USERPROFILE%\.codex` y `%USERPROFILE%\.config\opencode`) y sus propias cuentas.*

---

## Opción alternativa: descargar desde GitHub (con clics)

1. Pulsa **Code → Download ZIP** (o clona el repo con `git clone`).
2. Descomprime la carpeta y haz doble clic en **[`Instalar-Todo.bat`](Instalar-Todo.bat)**.
   - Si Windows muestra *"Windows protegió su PC"*, pulsa **Más información → Ejecutar de todas formas**.

### ¿Qué hace automáticamente el instalador?
1. Comprueba e instala **Git** y **Node.js LTS (v22+)** con `winget` si faltan.
2. Descarga desde las releases oficiales de `pingdotgg/t3code` la última build **Nightly** de escritorio para Windows (`x64` o `arm64`) y la instala silenciosamente.
3. Instala **`@openai/codex@latest`**, **`@opencode/cli@latest`** y **Antigravity CLI (`agy`)**.
4. Crea las configuraciones base limpias si no existen:
   - `%USERPROFILE%\.codex\config.toml` (`sandbox = "unelevated"` para Windows).
   - `%USERPROFILE%\.config\opencode\opencode.json`.
   - `%USERPROFILE%\.t3\userdata\settings.json` (con **Antigravity**, **Codex** y **OpenCode** activados y seguimiento de uso habilitado).
5. Al acabar, abre directamente **[`Configurar-Cuentas.bat`](Configurar-Cuentas.bat)** para iniciar sesión y abrir T3 Code.

---

## Configurar tus cuentas (cuando termine la instalación)

En el menú que se abre automáticamente (o abriendo **`Configurar-Cuentas.bat`** en Windows / **`t3code-cuentas`** en Linux):

1. **Pulsa `1` + Enter** → Inicia sesión en **Codex** con tu cuenta de ChatGPT o tu clave API de OpenAI (`codex login`).
2. **Pulsa `2` + Enter** → Elige un proveedor en **OpenCode** (`opencode auth login`):
   - **OpenCode:** para usar OpenCode Zen o los modelos gratuitos `-free`.
   - **NVIDIA:** para usar modelos gratuitos con tu propia clave de [`build.nvidia.com`](https://build.nvidia.com).
   - *(Si no quieres conectar ninguna clave ahora mismo, pulsa `Esc` para saltar).*
3. **Pulsa `3` + Enter** → Vincula tu cuenta de **Antigravity** (`agy login`).
4. **Pulsa `7` + Enter** (en Windows) → Abre **T3 Code (Nightly)**.
   - Entra en **Settings (Ajustes) → Providers** y comprueba que **Antigravity**, **Codex** y **OpenCode** están activados.

---

## Qué modelos usar en OpenCode y dónde ver el consumo

| Necesidad | Modelo recomendado | Contexto | PDF adjunto directo |
| :--- | :--- | :--- | :--- |
| **Adjuntar muchos PDFs** | `opencode/subq-savant-1.4-free` | ~4M tokens | Sí |
| **Adjuntar PDFs / visión** | `opencode/muse-ember-1.1-free` | ~1M tokens | Sí |
| **Código rápido gratis** | `opencode/deepseek-v4.1-flash-free` | 200k tokens | No (solo texto/imagen) |
| **Texto largo / código estable (NVIDIA)** | `nvidia/nemotron-3-ultra-550b-a55b` | 1M tokens | No (sí lee PDFs vía script) |
| **Rápido y largo (NVIDIA)** | `z-ai/glm-5.3-flash` | 1M tokens | No (sí lee PDFs vía script) |

- **Ver tu consumo en T3 Code:**
  - **Uso → Límites:** muestra las cuotas de **Codex** (y de **OpenCode Go** / Console si usas plan de pago).
  - **Uso → Tokens:** muestra el uso real de sesiones y tokens de **OpenCode** (gratuitos, NVIDIA y locales).
  - En terminal también puedes ejecutar: `opencode stats --models`

---

## Instalación en Linux (1 comando)

Abre una terminal en Linux (Ubuntu/Debian/Mint, Fedora o Arch) y ejecuta:

```bash
curl -fsSL https://raw.githubusercontent.com/sanjurjogon-crypto/T3code-ayudas/main/instalar.sh | bash
```

*(Instala automáticamente `curl`, `git`, Node.js 22 LTS, T3 Code Nightly `.deb` o `.AppImage`, `@openai/codex`, `@opencode/cli`, Antigravity CLI `agy`, el comando `t3code-cuentas` para vincular cuentas y las configuraciones base).*

## Instalación en macOS

```bash
git clone https://github.com/sanjurjogon-crypto/T3code-ayudas.git
cd T3code-ayudas
chmod +x scripts/instalar-mac-linux.sh
./scripts/instalar-mac-linux.sh
```

---

## Estructura del repositorio

```text
.
├── Instalar-Todo.bat               # Instalador automático 1-clic (Windows)
├── Configurar-Cuentas.bat          # Menú para iniciar sesión, diagnosticar y abrir T3 Code
├── instalar.ps1                    # Bootstrapper remoto para instalar con 1 comando (Windows)
├── instalar.sh                     # Instalador automático 1-comando (Linux)
├── README.md                       # Esta guía
├── scripts/
│   ├── instalar-windows.ps1        # Instalador PowerShell (soporta modo -Unattended)
│   ├── configurar-cuentas.ps1      # Menú interactivo de login y diagnóstico (Windows)
│   ├── instalar-mac-linux.sh       # Instalador equivalente para macOS / Linux
│   └── configurar-cuentas-mac-linux.sh  # Menú de cuentas (Codex, OpenCode, Antigravity) para Linux/macOS
└── templates/
    ├── codex-config.toml           # Config base limpia de Codex para Windows (sandbox unelevated)
    ├── opencode.starter.json       # Config base limpia de OpenCode (sin claves)
    └── t3-settings.starter.json    # Activa Antigravity, Codex y OpenCode con seguimiento de uso (usageAccess)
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
  Entra en **Settings → Providers** dentro de T3 Code Nightly, verifica que el proveedor está activado (`Enabled`) y que `codex --version` / `opencode --version` responden en terminal.
