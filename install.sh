#!/usr/bin/env bash
# VGM Login Banner — instalador. Por defecto instala a nivel de sistema.
set -euo pipefail

REPO="VANGUARDMONITOR/vgm-login-banner"
BRANCH="main"
RAW="https://raw.githubusercontent.com/${REPO}/${BRANCH}"
PROFILE="$HOME/.profile"
MARK_BEGIN="# >>> VANGUARDMONITOR LOGIN SYSTEM START >>>"
MARK_END="# <<< VANGUARDMONITOR LOGIN SYSTEM END <<<"

MODE=system
THEME=vanguard
REPLACE_VGM=0
PURGE=0
QUIET_MOTD=0
HUSHLOGIN=0
DRY_RUN=0
UNINSTALL=0

while [ $# -gt 0 ]; do
  case "$1" in
    --system) MODE=system ;;
    --user) MODE=user ;;
    --theme) THEME="$2"; shift ;;
    --replace-vgm) REPLACE_VGM=1 ;;
    --purge) PURGE=1 ;;
    --quiet-motd) QUIET_MOTD=1 ;;
    --hushlogin) HUSHLOGIN=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --uninstall|-u) UNINSTALL=1 ;;
    --help|-h)
      cat <<'USAGE'
Uso: install.sh [opciones]
  (sin flags)     Instala para todo el sistema en /usr/local (pide sudo)
  --user          Instala solo para el usuario en ~/.local
  --system        Igual que el modo por defecto
  --replace-vgm   Reemplaza el bloque anterior en ~/.profile (modo usuario)
  --quiet-motd    Silencia el MOTD del sistema (sudo)
  --hushlogin     Silencia el MOTD solo para este usuario
  --purge         Quita instalaciones previas (sistema, usuario y bloque viejo) antes de instalar
  --theme <name>  vanguard (default) o csl
  --dry-run       Muestra lo que haría
  --uninstall     Retira el banner y sus enlaces
USAGE
      exit 0 ;;
    *) echo "Opción desconocida: $1"; exit 2 ;;
  esac
  shift
done

if [ "$(id -u)" -eq 0 ]; then SUDO=""; else SUDO="sudo"; fi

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
  ts="$(date +%Y%m%d-%H%M%S)"; bk="/var/backups/vgm-motd-$ts.txt"
  $SUDO bash -c "ls -l /etc/update-motd.d > $bk"
  $SUDO chmod -x /etc/update-motd.d/* 2>/dev/null || true
  $SUDO systemctl disable --now motd-news.timer motd-news.service update-notifier-motd.timer 2>/dev/null || true
  $SUDO sed -i 's/^ENABLED=.*/ENABLED=0/' /etc/default/motd-news 2>/dev/null || true
  say "MOTD silenciado. Respaldo: $bk"
}

purge_legacy(){
  say "Purgando instalaciones anteriores"
  if [ "$DRY_RUN" = 1 ]; then
    if [ "$MODE" = system ]; then
      say "[dry-run] quitaría /usr/local/bin/vgm-login, /usr/local/share/vgm-login, /etc/profile.d/vgm-login.sh y los bloques viejos"
    else
      say "[dry-run] quitaría ~/.local/bin/vgm-login, ~/.local/share/vgm-login y los bloques viejos"
    fi
    return 0
  fi
  local f bk
  if [ "$MODE" = system ]; then
    $SUDO rm -f /usr/local/bin/vgm-login /etc/profile.d/vgm-login.sh 2>/dev/null || true
    $SUDO rm -rf /usr/local/share/vgm-login 2>/dev/null || true
  fi
  rm -f "$HOME/.local/bin/vgm-login" 2>/dev/null || true
  rm -rf "$HOME/.local/share/vgm-login" 2>/dev/null || true
  for f in "$HOME/.profile" "$HOME/.bashrc" "$HOME/.bash_profile"; do
    [ -f "$f" ] || continue
    if grep -qE 'VANGUARDMONITOR LOGIN SYSTEM|SOPORTE/0_SCRIPTS/05-SYSTEM|vgm-login' "$f" 2>/dev/null; then
      bk="$f.bak-$(date +%Y%m%d-%H%M%S)"
      cp -a "$f" "$bk"
      awk '
        /# >>> VANGUARDMONITOR LOGIN SYSTEM START >>>/{skip=1;next}
        /# <<< VANGUARDMONITOR LOGIN SYSTEM END <<</{skip=0;next}
        skip{next}
        /SOPORTE\/0_SCRIPTS\/05-SYSTEM\.sh/{next}
        {print}
      ' "$f" > "$f.tmp"
      if bash -n "$f.tmp" 2>/dev/null; then
        mv "$f.tmp" "$f"
        say "Limpiado $f (respaldo: $(basename "$bk"))"
      else
        rm -f "$f.tmp"
        warn "No limpié $f para no romperlo; queda igual"
      fi
    fi
  done
}

uninstall(){
  say "Desinstalando banner ($MODE)"
  if [ "$MODE" = system ]; then
    [ "$DRY_RUN" = 1 ] || { $SUDO rm -f "$BIN_DIR/vgm-login" "$HOOK"; $SUDO rm -rf "$DATA_DIR"; }
  else
    [ "$DRY_RUN" = 1 ] || rm -f "$BIN_DIR/vgm-login"; rm -rf "$DATA_DIR"
    remove_block
  fi
  say "Listo"; exit 0
}

[ "$UNINSTALL" = 1 ] && uninstall
[ "$PURGE" = 1 ] && purge_legacy
[ "$QUIET_MOTD" = 1 ] && quiet_motd

if [ "$HUSHLOGIN" = 1 ]; then
  if [ "$DRY_RUN" = 1 ]; then echo "  [dry-run] crearía ~/.hushlogin"; else touch "$HOME/.hushlogin"; say "Creado ~/.hushlogin"; fi
fi

say "Instalando ($MODE)"
if [ "$DRY_RUN" = 1 ]; then echo "  [dry-run] script -> $BIN_DIR/vgm-login"; echo "  [dry-run] logo -> $DATA_DIR/logo.png"; exit 0; fi

tmp_script="$(mktemp)"; tmp_image="$(mktemp)"; tmp_csl="$(mktemp)"
trap 'rm -f "$tmp_script" "$tmp_image" "$tmp_csl"' EXIT

if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "$(dirname "${BASH_SOURCE[0]}")/05-SYSTEM.sh" ]; then
  SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  say "Usando archivos locales de $SRC_DIR"
  cp "$SRC_DIR/05-SYSTEM.sh" "$tmp_script"
  cp "$SRC_DIR/assets/VGM-LOGO.png" "$tmp_image"
  cp "$SRC_DIR/assets/csl-logo.png" "$tmp_csl"
else
  say "Descargando script y logo"
  curl -fsSL "$RAW/05-SYSTEM.sh" -o "$tmp_script"
  curl -fsSL "$RAW/assets/VGM-LOGO.png" -o "$tmp_image"
  curl -fsSL "$RAW/assets/csl-logo.png" -o "$tmp_csl"
fi

if [ "$MODE" = system ]; then
  $SUDO install -d -m 755 "$DATA_DIR"
  $SUDO install -m 755 "$tmp_script" "$BIN_DIR/vgm-login"
  $SUDO install -m 644 "$tmp_image" "$DATA_DIR/logo.png"
  $SUDO install -m 644 "$tmp_csl" "$DATA_DIR/csl-logo.png"
  $SUDO tee "$HOOK" >/dev/null <<EOF
# VGM login banner
export VGM_THEME=$THEME
if [ -t 1 ] && [ -z "\${VGM_BANNER_SHOWN:-}" ] && [ -x "$BIN_DIR/vgm-login" ]; then
    export VGM_BANNER_SHOWN=1
    "$BIN_DIR/vgm-login" || true
fi
EOF
  $SUDO chmod 644 "$HOOK"
  say "Instalado en $BIN_DIR y $DATA_DIR"
else
  mkdir -p "$BIN_DIR" "$DATA_DIR"
  install -m 755 "$tmp_script" "$BIN_DIR/vgm-login"
  install -m 644 "$tmp_image" "$DATA_DIR/logo.png"
  install -m 644 "$tmp_csl" "$DATA_DIR/csl-logo.png"
  if grep -q "$MARK_BEGIN" "$PROFILE" 2>/dev/null && [ "$REPLACE_VGM" = 1 ]; then remove_block; fi
  if ! grep -q "$MARK_BEGIN" "$PROFILE" 2>/dev/null; then
    cp -a "$PROFILE" "$PROFILE.bak-$(date +%Y%m%d-%H%M%S)" 2>/dev/null || true
    cat >> "$PROFILE" <<EOF

$MARK_BEGIN
export VGM_THEME=$THEME
if [ -t 1 ] && [ -z "\${VGM_BANNER_SHOWN:-}" ] && [ -x "$BIN_DIR/vgm-login" ]; then
    export VGM_BANNER_SHOWN=1
    "$BIN_DIR/vgm-login" || true
fi
$MARK_END
EOF
  fi
fi

say "Listo. Pruebe: $BIN_DIR/vgm-login"


check_entries(){
  local n=0 f c
  for f in /etc/profile.d/vgm-login.sh "$HOME/.profile" "$HOME/.bashrc" "$HOME/.bash_profile"; do
    [ -f "$f" ] || continue
    c=$(grep -vE '^[[:space:]]*#' "$f" 2>/dev/null | grep -E 'vgm-login|05-SYSTEM\.sh' | grep -vE '\[ -x|export |VGM_THEME|VGM_BANNER_SHOWN=' | wc -l)
    n=$((n+c))
  done
  say "Validacion: $n punto(s) de entrada del banner"
  if [ "$n" -gt 1 ]; then
    warn "Hay mas de una entrada. Si al iniciar sesion ve dos banners, ejecute el doctor:"
    warn "curl -fsSL https://raw.githubusercontent.com/VANGUARDMONITOR/vgm-login-banner/main/tools/banner-doctor.sh | bash -s -- --fix"
  fi
}
check_entries
