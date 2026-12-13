#!/usr/bin/env bash
# VGM Login Banner — instalador
set -euo pipefail

REPO="VANGUARDMONITOR/vgm-login-banner"
BRANCH="main"
RAW="https://raw.githubusercontent.com/${REPO}/${BRANCH}"
DEST="${VGM_DEST:-$HOME/SOPORTE/0_SCRIPTS}"
PROFILE="$HOME/.profile"
MARK_BEGIN="# >>> VANGUARDMONITOR LOGIN SYSTEM START >>>"
MARK_END="# <<< VANGUARDMONITOR LOGIN SYSTEM END <<<"

REPLACE_VGM=0
QUIET_MOTD=0
HUSHLOGIN=0
DRY_RUN=0
UNINSTALL=0

for arg in "$@"; do
  case "$arg" in
    --replace-vgm) REPLACE_VGM=1 ;;
    --quiet-motd) QUIET_MOTD=1 ;;
    --hushlogin) HUSHLOGIN=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --uninstall|-u) UNINSTALL=1 ;;
    --help|-h)
      cat <<'USAGE'
Uso: install.sh [opciones]
  --replace-vgm   Reemplaza el bloque anterior de VANGUARDMONITOR en ~/.profile
  --quiet-motd    Silencia el MOTD del sistema (requiere sudo)
  --hushlogin     Silencia el MOTD solo para este usuario (sin sudo)
  --dry-run       Muestra lo que haría, sin cambios
  --uninstall     Retira el banner y el bloque de ~/.profile
USAGE
      exit 0 ;;
    *) echo "Opción desconocida: $arg"; exit 2 ;;
  esac
done

say(){ printf '\033[1;36m==>\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m[!]\033[0m %s\n' "$*"; }

remove_block(){
  cp -a "$PROFILE" "$PROFILE.bak-$(date +%Y%m%d-%H%M%S)"
  awk -v a="$MARK_BEGIN" -v b="$MARK_END" '$0==a{skip=1} !skip{print} $0==b{skip=0}' "$PROFILE" > "$PROFILE.tmp"
  mv "$PROFILE.tmp" "$PROFILE"
}

quiet_motd(){
  say "Silenciando MOTD de Ubuntu"
  if [ "$DRY_RUN" = 1 ]; then
    echo "  [dry-run] chmod -x /etc/update-motd.d/*"
    echo "  [dry-run] systemctl disable --now motd-news.timer motd-news.service update-notifier-motd.timer"
    return 0
  fi
  if ! sudo -n true 2>/dev/null; then
    warn "Se necesita sudo para tocar /etc/update-motd.d; se omite"
    return 0
  fi
  ts="$(date +%Y%m%d-%H%M%S)"
  bk="/var/backups/vgm-motd-$ts.txt"
  sudo bash -c "ls -l /etc/update-motd.d > $bk"
  sudo chmod -x /etc/update-motd.d/* 2>/dev/null || true
  sudo systemctl disable --now motd-news.timer 2>/dev/null || true
  sudo systemctl disable --now motd-news.service 2>/dev/null || true
  sudo systemctl disable --now update-notifier-motd.timer 2>/dev/null || true
  sudo sed -i 's/^ENABLED=.*/ENABLED=0/' /etc/default/motd-news 2>/dev/null || true
  say "MOTD silenciado. Respaldo de permisos: $bk"
  say "Para restaurar: sudo chmod +x /etc/update-motd.d/*"
}

uninstall(){
  say "Desinstalando banner"
  if [ -f "$PROFILE" ] && grep -q "$MARK_BEGIN" "$PROFILE" 2>/dev/null; then
    [ "$DRY_RUN" = 1 ] && echo "  [dry-run] retiraría bloque de ~/.profile" || remove_block
    say "Bloque retirado de ~/.profile"
  fi
  [ "$DRY_RUN" = 1 ] && echo "  [dry-run] borraría $DEST/05-SYSTEM.sh y VGM-LOGO.png" || rm -f "$DEST/05-SYSTEM.sh" "$DEST/VGM-LOGO.png"
  say "Listo"
  exit 0
}

[ "$UNINSTALL" = 1 ] && uninstall

[ "$QUIET_MOTD" = 1 ] && quiet_motd

if [ "$HUSHLOGIN" = 1 ]; then
  if [ "$DRY_RUN" = 1 ]; then echo "  [dry-run] crearía ~/.hushlogin"; else touch "$HOME/.hushlogin"; say "Creado ~/.hushlogin (MOTD silenciado para $(id -un))"; fi
fi

say "Instalando VGM Login Banner en $DEST"
[ "$DRY_RUN" = 1 ] && { echo "  [dry-run] copiaría archivos y ajustaría ~/.profile"; exit 0; }
mkdir -p "$DEST"

tmp_script="$(mktemp)"; tmp_image="$(mktemp)"; tmp_wordmark="$(mktemp)"
trap 'rm -f "$tmp_script" "$tmp_image" "$tmp_wordmark"' EXIT

if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "$(dirname "${BASH_SOURCE[0]}")/05-SYSTEM.sh" ]; then
  SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  say "Usando archivos locales de $SRC_DIR"
  cp "$SRC_DIR/05-SYSTEM.sh" "$tmp_script"
  cp "$SRC_DIR/assets/VGM-LOGO.png" "$tmp_image"
  cp "$SRC_DIR/assets/wordmark.txt" "$tmp_wordmark"
else
  say "Descargando script"
  curl -fsSL "$RAW/05-SYSTEM.sh" -o "$tmp_script"
  say "Descargando imagen"
  curl -fsSL "$RAW/assets/VGM-LOGO.png" -o "$tmp_image"
  curl -fsSL "$RAW/assets/wordmark.txt" -o "$tmp_wordmark"
fi

for f in "$DEST/05-SYSTEM.sh" "$DEST/VGM-LOGO.png"; do
  [ -f "$f" ] && cp -a "$f" "$f.bak-$(date +%Y%m%d-%H%M%S)"
done
install -m 755 "$tmp_script" "$DEST/05-SYSTEM.sh"
install -m 644 "$tmp_image"  "$DEST/VGM-LOGO.png"
mkdir -p "$DEST/assets"
install -m 644 "$tmp_wordmark" "$DEST/assets/wordmark.txt"
say "Archivos instalados"

missing=""
for c in chafa sensors jq bc; do
  command -v "$c" >/dev/null 2>&1 || missing="$missing $c"
done
[ -n "$missing" ] && warn "Faltan dependencias opcionales:$missing" && warn "sudo apt install chafa lm-sensors jq bc"

if grep -q "$MARK_BEGIN" "$PROFILE" 2>/dev/null; then
  if [ "$REPLACE_VGM" = 1 ]; then
    say "Reemplazando bloque existente en ~/.profile"
    remove_block
  else
    say "~/.profile ya tiene el bloque; use --replace-vgm para renovarlo"
  fi
fi

if ! grep -q "$MARK_BEGIN" "$PROFILE" 2>/dev/null; then
  cp -a "$PROFILE" "$PROFILE.bak-$(date +%Y%m%d-%H%M%S)" 2>/dev/null || true
  cat >> "$PROFILE" <<EOF

$MARK_BEGIN
if [ -t 1 ] && [ -z "\${VGM_BANNER_SHOWN:-}" ] && [ -x "$DEST/05-SYSTEM.sh" ]; then
    export VGM_BANNER_SHOWN=1
    "$DEST/05-SYSTEM.sh" || true
fi
$MARK_END
EOF
  say "Bloque agregado a ~/.profile"
fi

say "Verificando"
[ -x "$DEST/05-SYSTEM.sh" ] && say "OK: $DEST/05-SYSTEM.sh"
[ -r "$DEST/VGM-LOGO.png" ] && say "OK: $DEST/VGM-LOGO.png"
say "Listo. Abra una sesión nueva o ejecute: $DEST/05-SYSTEM.sh"
