#!/usr/bin/env bash
# VGM banner doctor — encuentra TODAS las fuentes que dibujan el banner de login.
# Uso: bash banner-doctor.sh [--fix]
set -uo pipefail

FIX=0
TRACE=0
for a in "$@"; do
    case "$a" in
        --fix) FIX=1 ;;
        --trace) TRACE=1 ;;
        -h|--help)
            echo "Uso: banner-doctor.sh [--trace] [--fix]"
            echo "  --trace  muestra lo que imprime un login real (TTY simulado)"
            echo "  --fix    purga y reinstala una sola vez el banner"
            exit 0 ;;
    esac
done

HITS=0
say(){ printf "\n\033[1;36m== %s\033[0m\n" "$*"; }
hit(){ printf "  \033[1;33m[!]\033[0m %s\n" "$*"; HITS=$((HITS+1)); }
ok(){  printf "  \033[1;32m[ok]\033[0m %s\n" "$*"; }
info(){ printf "       %s\n" "$*"; }

PATTERN='vgm-login|VANGUARDMONITOR LOGIN|05-SYSTEM\.sh|CYBERDYNE SYSTEMS|NEURAL BOOT'

if [ "$TRACE" = "1" ]; then
    say "Login real (TTY simulado) en $(hostname) como $(whoami)"
    if command -v script >/dev/null 2>&1; then
        script -q -c "bash -lc 'true'" /dev/null </dev/null 2>&1 | sed -e 's/\x1b\[[0-9;]*[A-Za-z]//g' -e 's/\r//g' | head -60
    else
        bash -lc 'true' 2>&1 | head -60
    fi
fi

say "Binarios y datos"
for f in /usr/local/bin/vgm-login "${HOME}/.local/bin/vgm-login"; do
    if [ -e "$f" ]; then hit "binario presente: $f"; else info "no existe: $f"; fi
done
for d in /usr/local/share/vgm-login "${HOME}/.local/share/vgm-login"; do
    if [ -d "$d" ]; then hit "datos presentes: $d"; else info "no existe: $d"; fi
done
[ -f "${HOME}/SOPORTE/0_SCRIPTS/05-SYSTEM.sh" ] && hit "script antiguo presente: ~/SOPORTE/0_SCRIPTS/05-SYSTEM.sh"
[ -f "${HOME}/.hushlogin" ] && info "existe ~/.hushlogin (silencia el MOTD del sistema)"

say "Archivos de arranque con referencias"
FILES="/etc/profile /etc/bash.bashrc /etc/bashrc /etc/environment"
for f in "${HOME}/.profile" "${HOME}/.bashrc" "${HOME}/.bash_profile" "${HOME}/.bash_login"; do FILES="$FILES $f"; done
for f in /etc/profile.d/*.sh; do [ -e "$f" ] && FILES="$FILES $f"; done
INVOCATIONS=0
UNGUARDED=0
for f in $FILES; do
    [ -f "$f" ] || continue
    n=$(grep -vE '^[[:space:]]*#' "$f" 2>/dev/null | grep -E 'vgm-login|05-SYSTEM\.sh' | grep -vE '\[ -x|export |VGM_THEME|VGM_BANNER_SHOWN=' | wc -l)
    if [ "$n" -gt 0 ]; then
        if ! grep -qF 'VGM_BANNER_SHOWN' "$f" 2>/dev/null; then
            hit "$f  -> $n invocacion(es) SIN guard (banner extra)"
            UNGUARDED=$((UNGUARDED + 1))
        else
            hit "$f  -> $n invocacion(es) con guard"
        fi
        grep -nE 'vgm-login|05-SYSTEM\.sh' "$f" | grep -vE '\[ -x|export |VGM_THEME|VGM_BANNER_SHOWN=' | sed 's/^/         /'
        INVOCATIONS=$((INVOCATIONS + n))
    fi
done

say "PS1 / PROMPT_COMMAND"
PSEEN=0
for f in "@@{HOME}/.bashrc" "@@{HOME}/.bash_profile" "@@{HOME}/.profile" /etc/bash.bashrc; do
    [ -f "$f" ] || continue
    while IFS= read -r line; do
        PSEEN=1
        printf "  %s: %s\n" "$f" "$line"
        case "$line" in
            *vgm-login*|*05-SYSTEM*) hit "el banner aparece dentro de PS1/PROMPT_COMMAND en $f (se ejecuta en cada prompt)";;
        esac
    done <<EOF
$(grep -nE 'PS1=|PROMPT_COMMAND' "$f" 2>/dev/null | head -6)
EOF
done
[ "$PSEEN" -eq 0 ] && info "sin PS1/PROMPT_COMMAND personalizados"

say "Origen del PS1 personalizado"
for d in /etc/profile.d "@@{HOME}/.config"; do
    [ -e "$d" ] || continue
    grep -rn --include='*.sh' -E 'PS1=|PROMPT_COMMAND=' "$d" 2>/dev/null | grep -vE 'debian_chroot|^Binary' | head -8 | sed 's/^/  /'
done
for f in "@@{HOME}/.bashrc" "@@{HOME}/.bash_profile" "@@{HOME}/.profile" "@@{HOME}/.bash_login" /etc/bash.bashrc; do
    [ -f "$f" ] || continue
    grep -nE 'PS1=|PROMPT_COMMAND=' "$f" 2>/dev/null | grep -vE 'debian_chroot' | head -4 | sed "s|^|  $f:|"
done
if command -v script >/dev/null 2>&1; then
    eff=$(script -q -c "bash -lic 'printf \"PS1=%s|PC=%s\" \"\$PS1\" \"\$PROMPT_COMMAND\"'" /dev/null </dev/null 2>/dev/null | tr -d '\r' | tail -1)
    [ -n "$eff" ] && printf "  %s\n" "$eff"
fi

say "MOTD dinamico"
if [ -d /etc/update-motd.d ]; then
    for f in /etc/update-motd.d/*; do
        [ -f "$f" ] || continue
        if [ -x "$f" ]; then info "ejecutable: $f"; fi
        grep -qE "$PATTERN" "$f" 2>/dev/null && hit "referencia en $f"
    done
else
    info "no existe /etc/update-motd.d"
fi
[ -s /etc/motd ] && info "/etc/motd tiene contenido ($(wc -c </etc/motd) bytes)"
[ -s /run/motd.dynamic ] && info "/run/motd.dynamic tiene contenido ($(wc -c </run/motd.dynamic) bytes)"

say "Bloques VANGUARDMONITOR en perfiles"
for f in "${HOME}/.profile" "${HOME}/.bashrc" "${HOME}/.bash_profile"; do
    [ -f "$f" ] || continue
    n=$(grep -cE 'VANGUARDMONITOR LOGIN SYSTEM (START|END)' "$f" 2>/dev/null || true)
    [ "${n:-0}" -gt 0 ] && hit "$f tiene ${n} marca(s) de bloque"
done

say "Resumen"
printf "  invocaciones activas del banner: %s (sin guard: %s)\n" "$INVOCATIONS" "$UNGUARDED"
if [ "$INVOCATIONS" -eq 0 ]; then
    ok "No se ejecuta ningun banner al iniciar sesion"
elif [ "$UNGUARDED" -gt 0 ] && [ "$INVOCATIONS" -gt 1 ]; then
    printf "  \033[1;31mHay %s invocaciones y %s sin guard: por eso ve dos banners.\033[0m\n" "$INVOCATIONS" "$UNGUARDED"
    printf "  Solucion: bash banner-doctor.sh --fix (purga y deja una sola instalacion)\n"
elif [ "$UNGUARDED" -gt 0 ]; then
    printf "  \033[1;33mUna invocacion sin guard: si ademas existe el banner del sistema, vera dos.\033[0m\n"
    printf "  Solucion: bash banner-doctor.sh --fix\n"
else
    ok "Todas las invocaciones tienen guard: vera un solo banner"
fi

if [ "$FIX" = "1" ]; then
    say "Aplicando purga"
    tmp=$(mktemp)
    curl -fsSL https://raw.githubusercontent.com/VANGUARDMONITOR/vgm-login-banner/main/install.sh -o "$tmp" || { echo "no pude descargar el instalador"; exit 1; }
    bash "$tmp" --purge --system
    rm -f "$tmp"
fi

exit 0
