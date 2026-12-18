#!/usr/bin/env bash
set -euo pipefail

# Instalador automático 1-comando para Linux:
# T3 Code (Nightly) + OpenAI Codex CLI + OpenCode CLI

AUTO_YES=0
for arg in "$@"; do
  case "$arg" in
    -y|--yes) AUTO_YES=1 ;;
  esac
done

echo "============================================================"
echo "  Instalador Automático: T3 Code Nightly + Codex + OpenCode + Antigravity"
echo "  (Linux)"
echo "============================================================"

if [ "$AUTO_YES" -eq 0 ] && [ -t 0 ]; then
  printf "¿Deseas instalar T3 Code Nightly, Codex CLI, OpenCode CLI y Antigravity CLI en este equipo? [S/n]: "
  read -r ANS
  case "${ANS:-S}" in
    s|S|si|SI|sí|SÍ|y|Y|yes|YES|"") ;;
    *) echo "Instalación cancelada."; exit 0 ;;
  esac
fi

OS="$(uname -s)"
if [ "$OS" != "Linux" ]; then
  echo "[!] Este script está pensado para Linux (detectado: $OS)."
  echo "    En macOS usa scripts/instalar-mac-linux.sh; en Windows usa instalar.ps1."
  exit 1
fi

ARCH="$(uname -m)"
case "$ARCH" in
  x86_64|amd64) DEB_ARCH="amd64"; APP_ARCH="x86_64" ;;
  aarch64|arm64) DEB_ARCH="arm64"; APP_ARCH="arm64" ;;
  *) echo "[X] Arquitectura no soportada: $ARCH"; exit 1 ;;
esac

SUDO=""
if [ "$(id -u)" -ne 0 ]; then
  if command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
  else
    echo "[X] Se necesita 'sudo' o ejecutar como root para instalar paquetes del sistema."
    exit 1
  fi
fi

# 1. Dependencias básicas (curl, git, python3/jq opcional)
echo ""
echo "[1/6] Comprobando dependencias del sistema (curl, git)..."
if command -v apt-get >/dev/null 2>&1; then
  $SUDO apt-get update -qq
  $SUDO apt-get install -y -qq curl git ca-certificates
elif command -v dnf >/dev/null 2>&1; then
  $SUDO dnf install -y -q curl git ca-certificates
elif command -v pacman >/dev/null 2>&1; then
  $SUDO pacman -Sy --noconfirm --needed curl git ca-certificates
fi

# 2. Comprobar / Instalar Node.js v22+
echo ""
echo "[2/6] Comprobando Node.js (v22+ requerido por Codex)..."
NEED_NODE=0
if ! command -v node >/dev/null 2>&1; then
  NEED_NODE=1
else
  NODE_MAJOR="$(node -p "process.versions.node.split('.')[0]" 2>/dev/null || echo 0)"
  if [ "$NODE_MAJOR" -lt 22 ]; then
    echo "  -> Node.js actual: v$NODE_MAJOR (se requiere v22+)."
    NEED_NODE=1
  else
    echo "  -> [OK] Node.js $(node -v) instalado."
  fi
fi

if [ "$NEED_NODE" -eq 1 ]; then
  echo "  -> Instalando Node.js 22 LTS..."
  if command -v apt-get >/dev/null 2>&1; then
    curl -fsSL https://deb.nodesource.com/setup_22.x | $SUDO -E bash -
    $SUDO apt-get install -y -qq nodejs
  elif command -v dnf >/dev/null 2>&1; then
    curl -fsSL https://rpm.nodesource.com/setup_22.x | $SUDO bash -
    $SUDO dnf install -y -q nodejs
  elif command -v pacman >/dev/null 2>&1; then
    $SUDO pacman -Sy --noconfirm --needed nodejs npm
  else
    echo "[X] No se pudo instalar Node.js automáticamente en esta distro. Instala Node.js v22+ y vuelve a ejecutar."
    exit 1
  fi
  echo "  -> [OK] Node.js $(node -v) instalado."
fi

# 3. Instalar T3 Code (Nightly) Desktop + CLI
echo ""
echo "[3/6] Descargando e instalando T3 Code (Nightly)..."
RELEASE_JSON="$(curl -fsSL "https://api.github.com/repos/pingdotgg/t3code/releases?per_page=10")"

get_asset_url() {
  local pattern="$1"
  echo "$RELEASE_JSON" | grep -oE '"browser_download_url":[[:space:]]*"[^"]+"' | cut -d'"' -f4 | grep -E "$pattern" | head -n 1 || true
}

if command -v apt-get >/dev/null 2>&1 && command -v dpkg >/dev/null 2>&1; then
  DEB_URL="$(get_asset_url "T3-Code-.*nightly.*-${DEB_ARCH}\.deb$")"
  if [ -z "$DEB_URL" ]; then
    DEB_URL="$(get_asset_url "T3-Code-.*-${DEB_ARCH}\.deb$")"
  fi
  if [ -n "$DEB_URL" ]; then
    TMP_DEB="$(mktemp --suffix=.deb)"
    echo "  -> Descargando paquete .deb ($DEB_ARCH)..."
    curl -fL "$DEB_URL" -o "$TMP_DEB"
    $SUDO apt-get install -y "$TMP_DEB"
    rm -f "$TMP_DEB"
    echo "  -> [OK] T3 Code Nightly (.deb) instalado."
  fi
else
  APP_URL="$(get_asset_url "T3-Code-Nightly-${APP_ARCH}\.AppImage$")"
  if [ -n "$APP_URL" ]; then
    mkdir -p "$HOME/.local/bin" "$HOME/.local/share/applications"
    APP_DEST="$HOME/.local/bin/t3code.AppImage"
    echo "  -> Descargando AppImage ($APP_ARCH)..."
    curl -fL "$APP_URL" -o "$APP_DEST"
    chmod +x "$APP_DEST"
    cat > "$HOME/.local/share/applications/t3code.desktop" <<EOF
[Desktop Entry]
Name=T3 Code (Nightly)
Exec=$APP_DEST --no-sandbox %U
Type=Application
Categories=Development;IDE;
Terminal=false
EOF
    echo "  -> [OK] T3 Code Nightly instalado en $APP_DEST"
  else
    echo "[!] No se encontró AppImage para $APP_ARCH. Descárgalo manualmente en https://github.com/pingdotgg/t3code/releases"
  fi
fi

# Instalar CLI t3 (opcional si está disponible)
T3CODE_CHANNEL=nightly curl -fsSL https://t3.codes/install.sh | sh || true
export PATH="$HOME/.local/bin:$PATH"
for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
  if [ -f "$rc" ] && ! grep -q '\.local/bin' "$rc"; then
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$rc"
  fi
done

# 4. Instalar @openai/codex y @opencode/cli sin errores EACCES
echo ""
echo "[4/6] Instalando OpenAI Codex CLI y OpenCode CLI..."
NPM_PREFIX="$(npm config get prefix 2>/dev/null || echo "")"
if [ "$(id -u)" -ne 0 ] && [ -n "$NPM_PREFIX" ] && [ ! -w "$NPM_PREFIX" ]; then
  mkdir -p "$HOME/.npm-global"
  npm config set prefix "$HOME/.npm-global"
  export PATH="$HOME/.npm-global/bin:$PATH"
  for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
    if [ -f "$rc" ] && ! grep -q '\.npm-global/bin' "$rc"; then
      echo 'export PATH="$HOME/.npm-global/bin:$PATH"' >> "$rc"
    fi
  done
fi

npm install -g @openai/codex@latest @opencode/cli@latest
echo "  -> [OK] Codex y OpenCode instalados."

# 5. Instalar Antigravity CLI (agy)
echo ""
echo "[5/6] Comprobando / instalando Antigravity CLI (agy)..."
if command -v agy >/dev/null 2>&1; then
  echo "  -> [OK] Antigravity CLI (agy) ya instalado."
else
  curl -fsSL https://antigravity.google/cli/install.sh | bash || echo "[!] No se pudo instalar agy automáticamente; prueba: curl -fsSL https://antigravity.google/cli/install.sh | bash"
  export PATH="$HOME/.local/bin:$PATH"
fi

# 6. Crear configuraciones base limpias si no existen
echo ""
echo "[6/6] Creando configuraciones base limpias..."
RAW_BASE="https://raw.githubusercontent.com/sanjurjogon-crypto/T3code-ayudas/main"

mkdir -p "$HOME/.codex" "$HOME/.config/opencode" "$HOME/.t3/userdata" "$HOME/.local/bin"

if [ ! -f "$HOME/.config/opencode/opencode.json" ]; then
  curl -fsSL "$RAW_BASE/templates/opencode.starter.json" -o "$HOME/.config/opencode/opencode.json" || true
fi

if [ ! -f "$HOME/.t3/userdata/settings.json" ]; then
  curl -fsSL "$RAW_BASE/templates/t3-settings.starter.json" -o "$HOME/.t3/userdata/settings.json" || true
fi

if curl -fsSL "$RAW_BASE/scripts/configurar-cuentas-mac-linux.sh" -o "$HOME/.local/bin/t3code-cuentas"; then
  chmod +x "$HOME/.local/bin/t3code-cuentas"
fi

echo ""
echo "============================================================"
echo "  ¡Instalación completada!"
echo "  Siguientes pasos (o ejecuta 't3code-cuentas' para el menú):"
echo "    1. codex login            (inicia sesión en ChatGPT/OpenAI)"
echo "    2. opencode auth login    (configura proveedores en OpenCode)"
echo "    3. agy login              (vincula tu cuenta de Antigravity)"
echo "    4. Abre T3 Code (Nightly) desde tu menú de aplicaciones."
echo "============================================================"

if [ -t 0 ] && [ -x "$HOME/.local/bin/t3code-cuentas" ]; then
  printf "¿Quieres abrir ahora el menú para vincular tus cuentas? [S/n]: "
  read -r MENU_ANS
  case "${MENU_ANS:-S}" in
    n|N|no|NO) ;;
    *) "$HOME/.local/bin/t3code-cuentas" ;;
  esac
fi
