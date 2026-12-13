#!/usr/bin/env bash
# VGM Login Banner — instalador ligero (rutas del sistema, sin carpetas propias)
set -euo pipefail

REPO="VANGUARDMONITOR/vgm-login-banner"
BRANCH="main"
RAW="https://raw.githubusercontent.com/${REPO}/${BRANCH}"
PROFILE="$HOME/.profile"
MARK_BEGIN="# >>> VANGUARDMONITOR LOGIN SYSTEM START >>>"
MARK_END="# <<< VANGUARDMONITOR LOGIN SYSTEM END <<<"

MODE=user
REPLACE_VGM=0
QUIET_MOTD=0
HUSHLOGIN=0
DRY_RUN=0
UNINSTALL=0

for arg in "$@"; do
  case "$arg" in
    --system) MODE=system ;;
    --replace-vgm) REPLACE_VGM=1 ;;
    --quiet-motd) QUIET_MOTD=1 ;;
    --hushlogin) HUSHLOGIN=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --uninstall|-u) UNINSTALL=1 ;;
    --help|-h)
      cat <<'USAGE'
Uso: install.sh [opciones]
  (sin flags)     Instala en ~/.local/bin y ~/.local/share/vgm-login
  --system        Instala en /usr/local/bin, /usr/local/share y /etc/profile.d (sudo)
  --replace-vgm   Reemplaza el bloque anterior en ~/.profile
  --quiet-motd    Silencia el MOTD del sistema (sudo)
  --hushlogin     Silencia el MOTD solo para este usuario (sin sudo)
  --dry-run       Muestra lo que haría
  --uninstall     Retira banner y enlaces
USAGE
      exit 0 ;;
    *) echo "Opción desconocida: $arg"; exit 2 ;;
  esac
done

if [ "$MODE" = system ]; then
  BIN_DIR="/usr/local/bin"; DATA_DIR="/usr/local/share/vgm-login"; HOOK="/etc/profile.d/vgm-login.sh"
else
  BIN_DIR="$HOME/.local/bin"; DATA_DIR="$HOME/.local/share/vgm-login"; HOOK=""
fi

say(){ printf '\033[1;36m==>\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m[!]\033[0m %s\n' "$*"; }

remove_block(){
  [ -f "$PROFILE" ] || return 0
  cp -a "$PROFILE" "$PROFILE.bak-$(date +%Y%m%d-%H%M%S)"
  awk -v a="$MARK_BEGIN" -v b="$MARK_END" '$0==a{skip=1} !skip{print} $0==b{skip=0}' "$PROFILE" > "$PROFILE.tmp"
  mv "$PROFILE.tmp" "$PROFILE"
}

quiet_motd(){
  say "Silenciando MOTD de Ubuntu"
  if [ "$DRY_RUN" = 1 ]; then echo "  [dry-run] chmod -x /etc/update-motd.d/*"; return 0; fi
  if ! sudo -n true 2>/dev/null; then warn "sudo no disponible; se omite"; return 0; fi
  ts="$(date +%Y%m%d-%H%M%S)"; bk="/var/backups/vgm-motd-$ts.txt"
  sudo bash -c "ls -l /etc/update-motd.d > $bk"
  sudo chmod -x /etc/update-motd.d/* 2>/dev/null || true
  sudo systemctl disable --now motd-news.timer motd-news.service update-notifier-motd.timer 2>/dev/null || true
  sudo sed -i 's/^ENABLED=.*/ENABLED=0/' /etc/default/motd-news 2>/dev/null || true
  say "MOTD silenciado. Respaldo: $bk"
}

uninstall(){
  say "Desinstalando banner ($MODE)"
  if [ "$MODE" = system ]; then
    sudo -n true 2>/dev/null || { warn "--system requiere sudo"; exit 1; }
    [ "$DRY_RUN" = 1 ] || { sudo rm -f "$BIN_DIR/vgm-login" "$HOOK"; sudo rm -rf "$DATA_DIR"; }
  else
    [ "$DRY_RUN" = 1 ] || rm -f "$BIN_DIR/vgm-login"; rm -rf "$DATA_DIR"
    remove_block
  fi
  say "Listo"; exit 0
}

[ "$UNINSTALL" = 1 ] && uninstall
[ "$QUIET_MOTD" = 1 ] && quiet_motd

if [ "$HUSHLOGIN" = 1 ]; then
  if [ "$DRY_RUN" = 1 ]; then echo "  [dry-run] crearía ~/.hushlogin"; else touch "$HOME/.hushlogin"; say "Creado ~/.hushlogin"; fi
fi

say "Instalando ($MODE) en $BIN_DIR"
if [ "$DRY_RUN" = 1 ]; then echo "  [dry-run] script -> $BIN_DIR/vgm-login"; echo "  [dry-run] logo -> $DATA_DIR/logo.png"; exit 0; fi

tmp_script="$(mktemp)"; tmp_image="$(mktemp)"
trap 'rm -f "$tmp_script" "$tmp_image"' EXIT

if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "$(dirname "${BASH_SOURCE[0]}")/05-SYSTEM.sh" ]; then
  SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  say "Usando archivos locales de $SRC_DIR"
  cp "$SRC_DIR/05-SYSTEM.sh" "$tmp_script"
  cp "$SRC_DIR/assets/VGM-LOGO.png" "$tmp_image"
else
  say "Descargando script y logo"
  curl -fsSL "$RAW/05-SYSTEM.sh" -o "$tmp_script"
  curl -fsSL "$RAW/assets/VGM-LOGO.png" -o "$tmp_image"
fi

if [ "$MODE" = system ]; then
  sudo -n true 2>/dev/null || { warn "--system requiere sudo"; exit 1; }
  sudo install -d -m 755 "$DATA_DIR"
  sudo install -m 755 "$tmp_script" "$BIN_DIR/vgm-login"
  sudo install -m 644 "$tmp_image" "$DATA_DIR/logo.png"
  sudo tee "$HOOK" >/dev/null <<EOF
# VGM login banner
if [ -t 1 ] && [ -z "\${VGM_BANNER_SHOWN:-}" ] && [ -x "$BIN_DIR/vgm-login" ]; then
    export VGM_BANNER_SHOWN=1
    "$BIN_DIR/vgm-login" || true
fi
EOF
  sudo chmod 644 "$HOOK"
  say "Instalado en $BIN_DIR y $DATA_DIR"
else
  mkdir -p "$BIN_DIR" "$DATA_DIR"
  install -m 755 "$tmp_script" "$BIN_DIR/vgm-login"
  install -m 644 "$tmp_image" "$DATA_DIR/logo.png"
  if grep -q "$MARK_BEGIN" "$PROFILE" 2>/dev/null && [ "$REPLACE_VGM" = 1 ]; then remove_block; fi
  if ! grep -q "$MARK_BEGIN" "$PROFILE" 2>/dev/null; then
    cp -a "$PROFILE" "$PROFILE.bak-$(date +%Y%m%d-%H%M%S)" 2>/dev/null || true
    cat >> "$PROFILE" <<EOF

$MARK_BEGIN
if [ -t 1 ] && [ -z "\${VGM_BANNER_SHOWN:-}" ] && [ -x "$BIN_DIR/vgm-login" ]; then
    export VGM_BANNER_SHOWN=1
    "$BIN_DIR/vgm-login" || true
fi
$MARK_END
EOF
  fi
fi

say "Verificando"
if [ "$MODE" = system ]; then [ -x "$BIN_DIR/vgm-login" ] && say "OK $BIN_DIR/vgm-login"; else [ -x "$BIN_DIR/vgm-login" ] && say "OK $BIN_DIR/vgm-login"; fi
say "Listo. Pruebe: $BIN_DIR/vgm-login"
