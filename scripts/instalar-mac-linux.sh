#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
TEMPLATES_DIR="$ROOT_DIR/templates"

export PATH="$HOME/.local/bin:$PATH"

echo "============================================================"
echo "  Instalador limpio: T3 Code Nightly + Codex + OpenCode + Antigravity"
echo "  (Linux / macOS)"
echo "============================================================"

OS="$(uname -s)"

if ! command -v node >/dev/null 2>&1; then
  echo "[X] Node.js no esta instalado. Instala Node.js v22+ desde https://nodejs.org/ o con tu gestor de paquetes."
  exit 1
fi

NODE_MAJOR="$(node -p "process.versions.node.split('.')[0]")"
if [ "$NODE_MAJOR" -lt 22 ]; then
  echo "[!] Tienes Node.js v$NODE_MAJOR. OpenAI Codex CLI recomienda Node.js v22+."
fi

echo ""
echo "[1/5] Instalando T3 Code (Nightly)..."
if [ "$OS" = "Darwin" ]; then
  if command -v brew >/dev/null 2>&1; then
    brew install --cask t3-code@nightly || echo "[!] Si fallo brew cask, descarga el .dmg Nightly en https://github.com/pingdotgg/t3code/releases"
  else
    echo "[!] Homebrew no detectado. Descarga el .dmg Nightly desde: https://github.com/pingdotgg/t3code/releases"
  fi
else
  echo "[i] En Linux puedes usar la AppImage/paquete Nightly desde: https://github.com/pingdotgg/t3code/releases"
  echo "    Instalando la CLI 't3' (canal nightly)..."
  T3CODE_CHANNEL=nightly curl -fsSL https://t3.codes/install.sh | sh
fi

echo ""
echo "[2/5] Instalando OpenAI Codex CLI (@openai/codex)..."
npm install -g @openai/codex@latest

echo ""
echo "[3/5] Instalando OpenCode CLI (@opencode/cli)..."
npm install -g @opencode/cli@latest

echo ""
echo "[4/5] Instalando Antigravity CLI (agy)..."
if command -v agy >/dev/null 2>&1; then
  echo "[OK] Antigravity CLI (agy) ya esta instalado: $(command -v agy)"
else
  curl -fsSL https://antigravity.google/cli/install.sh | bash || echo "[!] No se pudo instalar agy automaticamente; prueba manualmente: curl -fsSL https://antigravity.google/cli/install.sh | bash"
fi

echo ""
echo "[5/5] Configuracion base limpia..."
OPENCODE_CFG="$HOME/.config/opencode/opencode.json"
if [ ! -f "$OPENCODE_CFG" ] && [ -f "$TEMPLATES_DIR/opencode.starter.json" ]; then
  mkdir -p "$HOME/.config/opencode"
  cp "$TEMPLATES_DIR/opencode.starter.json" "$OPENCODE_CFG"
  echo "[OK] Creado $OPENCODE_CFG"
fi

T3_CFG="$HOME/.t3/userdata/settings.json"
if [ ! -f "$T3_CFG" ] && [ -f "$TEMPLATES_DIR/t3-settings.starter.json" ]; then
  mkdir -p "$HOME/.t3/userdata"
  cp "$TEMPLATES_DIR/t3-settings.starter.json" "$T3_CFG"
  echo "[OK] Creado $T3_CFG (Antigravity, Codex y OpenCode activados con usageAccess = allowed)"
fi

echo ""
echo "============================================================"
echo "  Instalacion lista. Siguientes pasos:"
echo "    1. codex login            (tu cuenta ChatGPT/OpenAI)"
echo "    2. opencode auth login    (tus proveedores en OpenCode)"
echo "    3. agy login              (vincular tu cuenta Antigravity)"
echo "    4. Abre T3 Code (Nightly) y verifica Ajustes -> Proveedores."
echo "============================================================"

if [ -t 0 ] && [ -f "$SCRIPT_DIR/configurar-cuentas-mac-linux.sh" ]; then
  chmod +x "$SCRIPT_DIR/configurar-cuentas-mac-linux.sh"
  echo ""
  read -r -p "Quieres abrir ahora el menu para vincular tus cuentas? [S/n] " resp
  case "${resp:-S}" in
    [nN]|[nN][oO]) ;;
    *) "$SCRIPT_DIR/configurar-cuentas-mac-linux.sh" ;;
  esac
fi
