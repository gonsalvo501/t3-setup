#!/usr/bin/env bash
set -euo pipefail

echo "============================================================"
echo "  Instalador limpio: T3 Code Nightly + Codex + OpenCode"
echo "  (macOS / Linux)"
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
echo "[1/3] Instalando T3 Code (Nightly)..."
if [ "$OS" = "Darwin" ]; then
  if command -v brew >/dev/null 2>&1; then
    brew install --cask t3-code@nightly || echo "[!] Si fallo brew cask, descarga el .dmg Nightly en https://github.com/pingdotgg/t3code/releases"
  else
    echo "[!] Homebrew no detectado. Descarga el .dmg Nightly desde: https://github.com/pingdotgg/t3code/releases"
  fi
else
  echo "[!] En Linux, descarga la AppImage/paquete Nightly desde: https://github.com/pingdotgg/t3code/releases"
  echo "    Instalando tambien la CLI t3 (canal nightly)..."
  T3CODE_CHANNEL=nightly curl -fsSL https://t3.codes/install.sh | sh
fi

echo ""
echo "[2/3] Instalando OpenAI Codex CLI (@openai/codex)..."
npm install -g @openai/codex@latest

echo ""
echo "[3/3] Instalando OpenCode CLI (@opencode/cli)..."
npm install -g @opencode/cli@latest

echo ""
echo "============================================================"
echo "  Instalacion lista. Siguientes pasos:"
echo "    1. codex login            (con tu propia cuenta ChatGPT/OpenAI)"
echo "    2. opencode auth login    (con tus propios proveedores)"
echo "    3. Abre T3 Code (Nightly) y activa Codex + OpenCode en Ajustes."
echo "============================================================"
