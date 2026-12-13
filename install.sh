#!/usr/bin/env bash
# VGM Login Banner — instalador de una línea
# Uso: curl -fsSL https://raw.githubusercontent.com/VANGUARDMONITOR/vgm-login-banner/main/install.sh | bash
set -euo pipefail

REPO="VANGUARDMONITOR/vgm-login-banner"
BRANCH="main"
RAW="https://raw.githubusercontent.com/${REPO}/${BRANCH}"
DEST="${VGM_DEST:-$HOME/SOPORTE/0_SCRIPTS}"
PROFILE="$HOME/.profile"
MARK_BEGIN="# >>> VANGUARDMONITOR LOGIN SYSTEM START >>>"
MARK_END="# <<< VANGUARDMONITOR LOGIN SYSTEM END <<<"

say(){ printf '\033[1;36m==>\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m[!]\033[0m %s\n' "$*"; }

uninstall(){
  say "Desinstalando banner"
  if [ -f "$PROFILE" ] && grep -q "$MARK_BEGIN" "$PROFILE" 2>/dev/null; then
    cp -a "$PROFILE" "$PROFILE.bak-$(date +%Y%m%d-%H%M%S)"
    awk -v a="$MARK_BEGIN" -v b="$MARK_END" '
      $0==a{skip=1} !skip{print} $0==b{skip=0}' "$PROFILE" > "$PROFILE.tmp"
    mv "$PROFILE.tmp" "$PROFILE"
    say "Bloque retirado de ~/.profile"
  fi
  rm -f "$DEST/05-SYSTEM.sh" "$DEST/VGM-LOGO.png"
  say "Archivos eliminados de $DEST"
  exit 0
}

case "${1:-}" in
  --uninstall|-u) uninstall ;;
esac

say "Instalando VGM Login Banner en $DEST"
mkdir -p "$DEST"

tmp_script="$(mktemp)"; tmp_image="$(mktemp)"
trap 'rm -f "$tmp_script" "$tmp_image"' EXIT

SRC_DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "$(dirname "${BASH_SOURCE[0]}")/05-SYSTEM.sh" ]; then
  SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  say "Usando archivos locales de $SRC_DIR"
  cp "$SRC_DIR/05-SYSTEM.sh" "$tmp_script"
  cp "$SRC_DIR/assets/VGM-LOGO.png" "$tmp_image"
else
  say "Descargando script"
  curl -fsSL "$RAW/05-SYSTEM.sh" -o "$tmp_script"
  say "Descargando imagen"
  curl -fsSL "$RAW/assets/VGM-LOGO.png" -o "$tmp_image"
fi

for f in "$DEST/05-SYSTEM.sh" "$DEST/VGM-LOGO.png"; do
  [ -f "$f" ] && cp -a "$f" "$f.bak-$(date +%Y%m%d-%H%M%S)"
done
install -m 755 "$tmp_script" "$DEST/05-SYSTEM.sh"
install -m 644 "$tmp_image"  "$DEST/VGM-LOGO.png"
say "Archivos instalados"

missing=""
for c in chafa sensors jq bc; do
  command -v "$c" >/dev/null 2>&1 || missing="$missing $c"
done
if [ -n "$missing" ]; then
  warn "Faltan dependencias opcionales:$missing"
  warn "Instálelas con: sudo apt install chafa lm-sensors jq bc"
fi

if grep -q "$MARK_BEGIN" "$PROFILE" 2>/dev/null; then
  say "~/.profile ya tiene el bloque; no se duplica"
else
  cp -a "$PROFILE" "$PROFILE.bak-$(date +%Y%m%d-%H%M%S)" 2>/dev/null || true
  {
    echo ""
    echo "$MARK_BEGIN"
    echo "if [ -t 1 ] && [ -z \"\${VGM_BANNER_SHOWN:-}\" ] && [ -x \"$DEST/05-SYSTEM.sh\" ]; then"
    echo "    export VGM_BANNER_SHOWN=1"
    echo "    \"$DEST/05-SYSTEM.sh\" || true"
    echo "fi"
    echo "$MARK_END"
  } >> "$PROFILE"
  say "Bloque agregado a ~/.profile"
fi

say "Verificando"
[ -x "$DEST/05-SYSTEM.sh" ] && say "OK: $DEST/05-SYSTEM.sh"
[ -r "$DEST/VGM-LOGO.png" ] && say "OK: $DEST/VGM-LOGO.png"
say "Listo. Abra una sesión nueva o ejecute: $DEST/05-SYSTEM.sh"
