#!/usr/bin/env bash
set -u

export PATH="$HOME/.local/bin:$PATH"

show_status() {
  echo ""
  echo "============================================================"
  echo "  Estado actual de herramientas y sesiones (Linux / macOS)"
  echo "============================================================"

  if command -v t3 >/dev/null 2>&1; then
    echo "  [OK] T3 Code CLI: $(command -v t3)"
  else
    echo "  [i]  T3 Code CLI (t3): no encontrado en PATH (puedes abrir la app Desktop)"
  fi

  if command -v codex >/dev/null 2>&1; then
    echo "  [OK] Codex CLI: $(codex --version 2>/dev/null || echo instalado)"
    codex login status 2>&1 | sed 's/^/       /' || true
  else
    echo "  [X]  Codex CLI: no encontrado en PATH"
  fi

  if command -v opencode >/dev/null 2>&1; then
    echo "  [OK] OpenCode CLI: $(opencode --version 2>/dev/null || echo instalado)"
    opencode auth list 2>&1 | sed 's/^/       /' || true
  else
    echo "  [X]  OpenCode CLI: no encontrado en PATH"
  fi

  if command -v agy >/dev/null 2>&1; then
    echo "  [OK] Antigravity CLI (agy): $(command -v agy)"
    if agy login --status >/dev/null 2>&1; then
      echo "       Cuenta Antigravity: vinculada"
    else
      echo "       Cuenta Antigravity: sin iniciar sesion (usa opcion [3])"
    fi
  else
    echo "  [X]  Antigravity CLI (agy): no encontrado en PATH"
  fi
}

while true; do
  show_status
  echo ""
  echo "  Elige una opcion:"
  echo "    [1] Iniciar sesion en Codex (ChatGPT / OpenAI API)"
  echo "    [2] Iniciar sesion en OpenCode (OpenCode Zen / NVIDIA / Anthropic / etc.)"
  echo "    [3] Vincular cuenta de Antigravity (agy login)"
  echo "    [4] Diagnosticar Codex (codex doctor)"
  echo "    [5] Ver modelos disponibles en OpenCode (opencode models)"
  echo "    [6] Ver cuota de Antigravity (agy usage)"
  echo "    [0] Salir"
  echo ""
  read -r -p "  Opcion: " choice

  case "${choice:-}" in
    1)
      if command -v codex >/dev/null 2>&1; then
        codex login || true
      else
        echo "  Codex no esta instalado."
      fi
      ;;
    2)
      if command -v opencode >/dev/null 2>&1; then
        opencode auth login || true
      else
        echo "  OpenCode no esta instalado."
      fi
      ;;
    3)
      if ! command -v agy >/dev/null 2>&1; then
        echo "  Antigravity CLI (agy) no esta instalado. Instalando..."
        curl -fsSL https://antigravity.google/cli/install.sh | bash || true
        export PATH="$HOME/.local/bin:$PATH"
      fi
      if command -v agy >/dev/null 2>&1; then
        agy login || true
      else
        echo "  No se pudo ejecutar agy."
      fi
      ;;
    4)
      command -v codex >/dev/null 2>&1 && codex doctor || true
      ;;
    5)
      command -v opencode >/dev/null 2>&1 && opencode models || true
      ;;
    6)
      command -v agy >/dev/null 2>&1 && agy usage || echo "  Antigravity CLI (agy) no esta instalado."
      ;;
    0)
      break
      ;;
    *)
      echo "  Opcion no valida."
      ;;
  esac
done
