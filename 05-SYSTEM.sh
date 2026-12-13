#!/usr/bin/env bash
# ============================================================================
# 02-system.sh
# VANGUARDMONITOR / CYBERDYNE-SKYNET LOGIN INTERFACE
#
# Estética:
#   Cyberpunk, futurista, distópica, IA militar, terminal tipo Skynet.
#
# Objetivo:
#   Mostrar información crítica del servidor al iniciar sesión.
#
# Características:
#   - Colores ANSI intensos.
#   - Glitch ligero.
#   - Barra NEURAL BUS SCAN configurable y más larga.
#   - Barras de progreso.
#   - Información de CPU, memoria, disco, red y temperatura.
#   - Imagen final con chafa si está disponible.
#
# Seguridad:
#   Este script corre desde .profile. No debe romper el login.
#   Por eso NO usamos set -e.
# ============================================================================

set -u

# ============================================================================
# CONFIGURACIÓN
# ============================================================================

HOSTNAME_SHORT="$(hostname 2>/dev/null || echo UNKNOWN)"
USER_NAME="${USER:-UNKNOWN}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || pwd)"
IMAGE_PATH="${VGM_IMAGE_PATH:-}"
if [ -z "$IMAGE_PATH" ]; then
    for _cand in "$SCRIPT_DIR/VGM-LOGO.png" "$SCRIPT_DIR/assets/VGM-LOGO.png" "$SCRIPT_DIR/../share/vgm-login/logo.png"; do
        [ -f "$_cand" ] && IMAGE_PATH="$_cand" && break
    done
fi
if [ "${VGM_THEME:-vanguard}" = "csl" ]; then
    for _cand in "$SCRIPT_DIR/csl-logo.png" "$SCRIPT_DIR/assets/csl-logo.png" "$SCRIPT_DIR/../share/vgm-login/csl-logo.png"; do
        [ -f "$_cand" ] && IMAGE_PATH="$_cand" && break
    done
fi

# 1 = animaciones activas, 0 = sin animaciones
ENABLE_ANIMATION="${ENABLE_ANIMATION:-1}"

# 1 = intentar mostrar imagen con chafa, 0 = no mostrar imagen
ENABLE_IMAGE="${ENABLE_IMAGE:-1}"

# Largo de la barra después de "NEURAL BUS SCAN"
# Puedes subirlo a 40, 48 o 60 si quieres más impacto visual.
SCAN_WIDTH="${SCAN_WIDTH:-60}"

# Ancho mínimo recomendado para el diseño.
MIN_WIDTH=72

# ============================================================================
# DETECCIÓN BÁSICA DE TERMINAL / UTF-8
# ============================================================================

IS_TTY=0
[ -t 1 ] && IS_TTY=1

IS_UTF8=0
if command -v locale >/dev/null 2>&1; then
    case "$(locale charmap 2>/dev/null || true)" in
        UTF-8|utf8|UTF8) IS_UTF8=1 ;;
    esac
fi

# ============================================================================
# COLORES ANSI
# ============================================================================

if [ "$IS_TTY" -eq 1 ]; then
    ESC=$'\033'

    NC="${ESC}[0m"
    BOLD="${ESC}[1m"
    DIM="${ESC}[2m"
    BLINK="${ESC}[5m"

    RED="${ESC}[0;31m"
    GREEN="${ESC}[0;32m"
    YELLOW="${ESC}[1;33m"
    BLUE="${ESC}[0;34m"
    PURPLE="${ESC}[0;35m"
    CYAN="${ESC}[0;36m"
    WHITE="${ESC}[1;37m"

    BRED="${ESC}[1;31m"
    BGREEN="${ESC}[1;32m"
    BYELLOW="${ESC}[1;33m"
    BBLUE="${ESC}[1;34m"
    BPURPLE="${ESC}[1;35m"
    BCYAN="${ESC}[1;36m"
else
    NC=""; BOLD=""; DIM=""; BLINK=""
    RED=""; GREEN=""; YELLOW=""; BLUE=""; PURPLE=""; CYAN=""; WHITE=""
    BRED=""; BGREEN=""; BYELLOW=""; BBLUE=""; BPURPLE=""; BCYAN=""
fi

# ============================================================================
# TEMA
# ============================================================================
VGM_THEME="${VGM_THEME:-vanguard}"
if [ "$VGM_THEME" = "csl" ]; then
    HEADER_TAG="[ CSL // CONSULTING & SOLUTIONS ]"
    HEADER_TITLE="CSL NEURAL BOOT INTERFACE"
    NODE_LABEL="CSL NODE:"
    NODE_MSG="AUTONOMOUS OBSERVATION MODE ACTIVE"
    # Paleta TRON: cian y azul electrico alternados
    if [ "$IS_TTY" -eq 1 ]; then
        _E=$'\033'
        CYAN="${_E}[38;5;45m";   BCYAN="${_E}[1;38;5;51m"
        BLUE="${_E}[38;5;33m";   BBLUE="${_E}[1;38;5;39m"
        GREEN="${_E}[38;5;51m";  BGREEN="${_E}[1;38;5;39m"
        YELLOW="${_E}[38;5;45m"; BYELLOW="${_E}[1;38;5;45m"
        PURPLE="${_E}[38;5;39m"; BPURPLE="${_E}[1;38;5;39m"
        WHITE="${_E}[1;38;5;231m"
        BRED="${_E}[1;38;5;203m"
        FRAME="${_E}[1;38;5;51m"
        HIGHLIGHT="${_E}[1;38;5;214m"
    else
        CYAN=""; BCYAN=""; BLUE=""; BBLUE=""; GREEN=""; BGREEN=""
        YELLOW=""; BYELLOW=""; PURPLE=""; BPURPLE=""; WHITE=""; BRED=""
        FRAME=""; HIGHLIGHT=""
    fi
    VALUE="$WHITE"
    STATUS_WARN="$BRED"
    TEXT="$BBLUE"
else
    HEADER_TAG="[ CYBERDYNE SYSTEMS // SKYNET NODE ]"
    HEADER_TITLE="VANGUARDMONITOR NEURAL BOOT INTERFACE"
    NODE_LABEL="SKYNET NODE:"
    NODE_MSG="AUTONOMOUS OBSERVATION MODE ACTIVE"
    FRAME="$BRED"
    VALUE="$BCYAN"
    HIGHLIGHT="$BYELLOW"
    STATUS_WARN="$BYELLOW"
    TEXT="$WHITE"
fi

# ============================================================================
# UTILIDADES
# ============================================================================

has_cmd() {
    command -v "$1" >/dev/null 2>&1
}

term_cols() {
    local cols

    if has_cmd tput; then
        cols="$(tput cols 2>/dev/null || true)"
    else
        cols="${COLUMNS:-80}"
    fi

    [[ "$cols" =~ ^[0-9]+$ ]] || cols=80
    [ "$cols" -lt "$MIN_WIDTH" ] && cols="$MIN_WIDTH"

    echo "$cols"
}

safe_sleep() {
    sleep "$1" 2>/dev/null || sleep 1
}

repeat_char() {
    # Importante:
    # No usamos "tr" con Unicode porque puede romper caracteres multibyte
    # y generar símbolos tipo ���� en algunas terminales.
    local char="${1:-=}"
    local count="${2:-80}"
    local i

    [[ "$count" =~ ^[0-9]+$ ]] || count=80

    for ((i=0; i<count; i++)); do
        printf '%s' "$char"
    done
}

hr() {
    local cols char

    cols="$(term_cols)"
    char="${1:-═}"

    if [ "$IS_UTF8" -ne 1 ]; then
        char="="
    fi

    printf '%b' "${DIM}${BLUE}"
    repeat_char "$char" "$cols"
    printf '%b\n' "${NC}"
}

center_text_plain() {
    local text="$1"
    local cols pad

    cols="$(term_cols)"
    pad=$(( (cols - ${#text}) / 2 ))
    [ "$pad" -lt 0 ] && pad=0

    printf '%*s%s\n' "$pad" '' "$text"
}

human_bytes() {
    awk -v bytes="${1:-0}" '
    BEGIN {
        split("B KiB MiB GiB TiB PiB", unit, " ");
        value = bytes + 0;
        i = 1;

        while (value >= 1024 && i < 6) {
            value = value / 1024;
            i++;
        }

        if (i == 1) {
            printf "%.0f %s", value, unit[i];
        } else {
            printf "%.1f %s", value, unit[i];
        }
    }'
}

progress_bar() {
    local percent="${1:-0}"
    local width="${2:-30}"
    local filled empty color i
    local full_char empty_char

    percent="${percent%.*}"
    [[ "$percent" =~ ^[0-9]+$ ]] || percent=0
    [ "$percent" -gt 100 ] && percent=100
    [ "$percent" -lt 0 ] && percent=0

    filled=$(( percent * width / 100 ))
    empty=$(( width - filled ))

    color="$BGREEN"
    [ "$percent" -ge 60 ] && color="$BYELLOW"
    [ "$percent" -ge 85 ] && color="$BRED"

    if [ "$IS_UTF8" -eq 1 ]; then
        full_char="█"
        empty_char="░"
    else
        full_char="#"
        empty_char="-"
    fi

    printf '%b' "$color"
    for ((i=0; i<filled; i++)); do
        printf '%s' "$full_char"
    done

    printf '%b' "$DIM"
    for ((i=0; i<empty; i++)); do
        printf '%s' "$empty_char"
    done

    printf '%b' "$NC"
}

glitch_line() {
    local text="$1"
    local color="${2:-$BCYAN}"
    local chars noise i n pass

    chars='01ZXCVBNMASDFGHJKL{}[]<>/\#@+-=*'
    n=${#chars}

    if [ "$ENABLE_ANIMATION" = "1" ] && [ "$IS_TTY" -eq 1 ]; then
        for pass in 1 2; do
            noise=""
            for ((i=0; i<${#text}; i++)); do
                noise+="${chars:RANDOM%n:1}"
            done
            printf '\r%b%s%b' "$DIM$BLUE" "$noise" "$NC"
            safe_sleep 0.035
        done
        printf '\r%b%s%b\n' "$color" "$text" "$NC"
    else
        printf '%b%s%b\n' "$color" "$text" "$NC"
    fi
}

boot_tick() {
    local label="$1"
    local status="${2:-OK}"
    local color="$BGREEN"
    local head tail pre post

    [ "$status" = "WARN" ] && color="$STATUS_WARN"
    [ "$status" = "FAIL" ] && color="$BRED"

    printf '%b[%b %b%-4s%b %b]%b ' "$DIM" "$NC" "$color" "$status" "$NC" "$DIM" "$NC"

    if [[ "$label" == *:* ]]; then
        head="${label%%:*}"
        tail="${label#*:}"
        printf '%b%s:%b%b' "$TEXT" "$head" "$NC" "$VALUE"
        if [ -n "$USER_NAME" ] && [[ "$tail" == *"$USER_NAME"* ]]; then
            pre="${tail%%"$USER_NAME"*}"
            post="${tail#*"$USER_NAME"}"
            printf '%s' "$pre"
            printf '%b%s%b' "$HIGHLIGHT" "$USER_NAME" "$VALUE"
            printf '%s%b\n' "$post" "$NC"
        else
            printf '%s%b\n' "$tail" "$NC"
        fi
    else
        printf '%b%s%b\n' "$TEXT" "$label" "$NC"
    fi
}

animated_scan() {
    local msg="${1:-SCANNING}"
    local width="${2:-$SCAN_WIDTH}"
    local i
    local block_char

    [[ "$width" =~ ^[0-9]+$ ]] || width=36

    if [ "$IS_UTF8" -eq 1 ]; then
        block_char="▌"
    else
        block_char="|"
    fi

    printf '%b%s%b ' "$BBLUE" "$msg" "$NC"

    if [ "$ENABLE_ANIMATION" = "1" ] && [ "$IS_TTY" -eq 1 ]; then
        for ((i=1; i<=width; i++)); do
            printf '%b%s%b' "$BRED" "$block_char" "$NC"
            safe_sleep 0.018
        done
    else
        for ((i=1; i<=width; i++)); do
            printf '%b%s%b' "$BRED" "$block_char" "$NC"
        done
    fi

    printf ' %bCOMPLETE%b\n' "$BGREEN" "$NC"
}

# ============================================================================
# DATOS DEL SISTEMA - CPU
# ============================================================================

get_cpu_model() {
    if has_cmd lscpu; then
        lscpu 2>/dev/null | awk -F: '/Model name/ {
            gsub(/^[ \t]+/, "", $2);
            print $2;
            exit;
        }'
    elif has_cmd sysctl; then
        sysctl -n machdep.cpu.brand_string 2>/dev/null
    else
        grep -m1 'model name' /proc/cpuinfo 2>/dev/null | cut -d: -f2- | sed 's/^ *//'
    fi
}

get_cpu_threads() {
    if has_cmd nproc; then
        nproc --all 2>/dev/null || nproc 2>/dev/null
    elif has_cmd sysctl; then
        sysctl -n hw.logicalcpu 2>/dev/null
    elif has_cmd lscpu; then
        lscpu 2>/dev/null | awk -F: '/^CPU\(s\)/ {
            gsub(/^[ \t]+/, "", $2);
            print $2;
            exit;
        }'
    else
        grep -c '^processor' /proc/cpuinfo 2>/dev/null
    fi
}

get_cpu_freq() {
    if [ -r /proc/cpuinfo ] && grep -q 'cpu MHz' /proc/cpuinfo 2>/dev/null; then
        awk -F: '/cpu MHz/ {
            gsub(/^[ \t]+/, "", $2);
            printf "%d MHz", $2;
            exit;
        }' /proc/cpuinfo
    elif has_cmd sysctl; then
        local hz
        hz="$(sysctl -n hw.cpufrequency 2>/dev/null || echo 0)"
        awk -v hz="$hz" 'BEGIN { printf "%d MHz", hz / 1000000 }'
    else
        echo "N/A"
    fi
}

get_load_percent() {
    local threads load

    threads="$(get_cpu_threads)"
    [[ "$threads" =~ ^[0-9]+$ ]] || threads=1
    [ "$threads" -eq 0 ] && threads=1

    if [ -r /proc/loadavg ]; then
        load="$(awk '{print $1}' /proc/loadavg 2>/dev/null)"
    else
        load="$(uptime 2>/dev/null | awk -F'load averages?: ' '{print $2}' | awk -F',' '{print $1}')"
    fi

    load="${load:-0}"

    awk -v l="$load" -v c="$threads" 'BEGIN {
        pct = (l / c) * 100;
        if (pct > 100) pct = 100;
        if (pct < 0) pct = 0;
        printf "%.0f", pct;
    }'
}

get_cpu_temp() {
    local temp

    if has_cmd sensors; then
        temp="$(sensors 2>/dev/null | awk '
            /Package id 0:/ {
                print $4;
                exit;
            }
            /Tctl:/ {
                print $2;
                exit;
            }
            /Tdie:/ {
                print $2;
                exit;
            }
        ')"
    else
        temp=""
    fi

    if [ -z "$temp" ] && has_cmd ipmitool; then
        temp="$(ipmitool sensor 2>/dev/null | awk -F'|' '
            $1 ~ /^Temp[ ]*$/ && $4 ~ /ok/ {
                gsub(/ /, "", $2);
                if ($2 != "na" && $2 != "") {
                    printf "%s°C", int($2);
                    exit;
                }
            }
        ')"
    fi

    [ -z "$temp" ] && temp="N/A"
    echo "$temp"
}

# ============================================================================
# DATOS DEL SISTEMA - MEMORIA
# ============================================================================

get_mem_linux() {
    awk '
    /^MemTotal:/ { total=$2 * 1024 }
    /^MemAvailable:/ { avail=$2 * 1024 }
    END {
        if (total <= 0) total = 1;
        if (avail < 0) avail = 0;
        used = total - avail;
        pct = used * 100 / total;
        printf "%.0f %.0f %.0f %.0f", total, used, avail, pct;
    }' /proc/meminfo 2>/dev/null
}

get_mem_macos() {
    local page_size pages_free pages_inactive pages_speculative total_bytes free_bytes used_bytes pct

    page_size="$(vm_stat 2>/dev/null | awk '/page size of/ {gsub("\\.", "", $8); print $8}')"
    pages_free="$(vm_stat 2>/dev/null | awk '/Pages free/ {gsub("\\.", "", $3); print $3}')"
    pages_inactive="$(vm_stat 2>/dev/null | awk '/Pages inactive/ {gsub("\\.", "", $3); print $3}')"
    pages_speculative="$(vm_stat 2>/dev/null | awk '/Pages speculative/ {gsub("\\.", "", $3); print $3}')"
    total_bytes="$(sysctl -n hw.memsize 2>/dev/null)"

    page_size="${page_size:-4096}"
    pages_free="${pages_free:-0}"
    pages_inactive="${pages_inactive:-0}"
    pages_speculative="${pages_speculative:-0}"
    total_bytes="${total_bytes:-1}"

    free_bytes=$(( (pages_free + pages_inactive + pages_speculative) * page_size ))
    used_bytes=$(( total_bytes - free_bytes ))

    pct="$(awk -v u="$used_bytes" -v t="$total_bytes" 'BEGIN { printf "%.0f", (u/t)*100 }')"

    printf '%s %s %s %s' "$total_bytes" "$used_bytes" "$free_bytes" "$pct"
}

get_memory_info() {
    if [ -r /proc/meminfo ]; then
        get_mem_linux
    elif has_cmd vm_stat && has_cmd sysctl; then
        get_mem_macos
    else
        echo "1 0 1 0"
    fi
}

# ============================================================================
# DATOS DEL SISTEMA - DISCO
# ============================================================================

get_disk_info() {
    local result

    result="$(df -k / 2>/dev/null | awk 'NR==2 {
        total=$2 * 1024;
        used=$3 * 1024;
        free=$4 * 1024;
        pct=$5;
        gsub("%", "", pct);
        printf "%.0f %.0f %.0f %.0f", total, used, free, pct;
    }')"

    if [ -z "$result" ]; then
        echo "1 0 1 0"
    else
        echo "$result"
    fi
}

# ============================================================================
# DATOS DEL SISTEMA - RED
# ============================================================================

get_primary_ip() {
    local ipaddr

    if has_cmd ip; then
        ipaddr="$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{
            for (i=1; i<=NF; i++) {
                if ($i == "src") {
                    print $(i+1);
                    exit;
                }
            }
        }')"
    elif has_cmd ifconfig; then
        ipaddr="$(ifconfig 2>/dev/null | awk '/inet / && $2 != "127.0.0.1" {print $2; exit}')"
    else
        ipaddr="N/A"
    fi

    [ -z "$ipaddr" ] && ipaddr="N/A"
    echo "$ipaddr"
}

get_default_iface() {
    local iface

    if has_cmd ip; then
        iface="$(ip route 2>/dev/null | awk '/^default/ {print $5; exit}')"
    elif has_cmd route; then
        iface="$(route -n get default 2>/dev/null | awk '/interface:/ {print $2; exit}')"
    else
        iface="N/A"
    fi

    [ -z "$iface" ] && iface="N/A"
    echo "$iface"
}

get_power_usage() {
    local power

    if has_cmd sensors; then
        power="$(sensors 2>/dev/null | awk '/power1:/ {
            print $2 " " $3;
            exit;
        }')"
    fi

    if [ -z "${power:-}" ] && has_cmd ipmitool; then
        power="$(ipmitool sensor 2>/dev/null | awk -F'|' '
            $1 ~ /Pwr Consumption/ {
                gsub(/^[ \t]+|[ \t]+$/, "", $2);
                if ($2 != "na" && $2 != "") {
                    printf "%s W", int($2);
                    exit;
                }
            }
        ')"
    fi

    [ -z "${power:-}" ] && power="N/A"
    echo "$power"
}

# ============================================================================
# RENDER - CABECERA
# ============================================================================

render_header() {
    clear 2>/dev/null || true

    local _tag_pad _title_pad
    _tag_pad=$(( 71 - ${#HEADER_TAG} ));   [ "$_tag_pad" -lt 1 ] && _tag_pad=1
    _title_pad=$(( 70 - ${#HEADER_TITLE} )); [ "$_title_pad" -lt 1 ] && _title_pad=1

    printf '\n'
    printf '%b╔════════════════════════════════════════════════════════════════════════════╗%b\n' "$FRAME" "$NC"
    printf '%b║%b  %b◉%b  %b%s%b%*s%b%b║%b\n' \
        "$FRAME" "$NC" "$BCYAN" "$NC" "$WHITE" "$HEADER_TAG" "$NC" "$_tag_pad" "" "$NC" "$FRAME" "$NC"
    printf '%b║%b  %b▓▓▓%b %b%s%b%*s%b%b║%b\n' \
        "$FRAME" "$NC" "$BBLUE" "$NC" "$WHITE" "$HEADER_TITLE" "$NC" "$_title_pad" "" "$NC" "$FRAME" "$NC"
    printf '%b╚════════════════════════════════════════════════════════════════════════════╝%b\n' "$FRAME" "$NC"

    printf '\n'
    glitch_line ">>> AUTONOMOUS LOGIN PROTOCOL INITIALIZED" "$BCYAN"

    printf '%bTIMESTAMP:%b %b%s%b  %bNODE:%b %b%s%b  %bUSER:%b %b%s%b\n' \
        "$BCYAN" "$NC" "$BGREEN" "$(date '+%Y-%m-%d %H:%M:%S')" "$NC" \
        "$BCYAN" "$NC" "$WHITE" "$HOSTNAME_SHORT" "$NC" \
        "$BCYAN" "$NC" "$HIGHLIGHT" "$USER_NAME" "$NC"

    hr "═"
}

render_boot_sequence() {
    animated_scan "NEURAL BUS SCAN" "$SCAN_WIDTH"

    boot_tick "Kernel telemetry stream attached"
    boot_tick "Memory grid synchronization online"
    boot_tick "Storage matrix mounted"
    boot_tick "Threat model: passive observation mode"
    boot_tick "Human operator detected: $USER_NAME" "WARN"

    hr "═"
}

# ============================================================================
# RENDER - SECCIONES
# ============================================================================

render_cpu() {
    local model threads freq load temp

    model="$(get_cpu_model)"
    threads="$(get_cpu_threads)"
    freq="$(get_cpu_freq)"
    load="$(get_load_percent)"
    temp="$(get_cpu_temp)"

    [ -z "$model" ] && model="UNKNOWN CPU"
    [ -z "$threads" ] && threads="N/A"
    [ -z "$freq" ] && freq="N/A"
    [ -z "$load" ] && load="0"
    [ -z "$temp" ] && temp="N/A"

    printf '\n%b🧠 ┌─[%b CENTRAL PROCESSING CORE %b]────────────────────────────────────%b\n' \
        "$BCYAN" "$BRED" "$BCYAN" "$NC"
    printf '%b   │%b\n' "$BPURPLE" "$NC"
    printf '%b   ├%b %bMODEL:%b   %b%s%b\n' \
        "$BPURPLE" "$NC" "$BYELLOW" "$NC" "$WHITE" "$model" "$NC"
    printf '%b   ├%b %bTHREADS:%b %b%s%b %b[logical neural lanes]%b\n' \
        "$BPURPLE" "$NC" "$BYELLOW" "$NC" "$BGREEN" "$threads" "$NC" "$BBLUE" "$NC"
    printf '%b   ├%b %bCLOCK:%b   %b%s%b\n' \
        "$BPURPLE" "$NC" "$BYELLOW" "$NC" "$BCYAN" "$freq" "$NC"
    printf '%b   ├%b %bTEMP:%b    %b%s%b\n' \
        "$BPURPLE" "$NC" "$BYELLOW" "$NC" "$BRED" "$temp" "$NC"
    printf '%b   ├%b %bLOAD:%b    [' \
        "$BPURPLE" "$NC" "$BYELLOW" "$NC"
    progress_bar "$load" 42
    printf '] %b%s%%%b\n' "$WHITE" "$load" "$NC"
    printf '%b   └──────────────────────────────────────────────────────────────────%b\n' \
        "$DIM$BLUE" "$NC"
}

render_memory() {
    local total used free pct total_h used_h free_h

    read -r total used free pct <<<"$(get_memory_info)"

    total_h="$(human_bytes "$total")"
    used_h="$(human_bytes "$used")"
    free_h="$(human_bytes "$free")"

    printf '\n%b💾 ┌─[%b MEMORY SUBSYSTEM %b]──────────────────────────────────────────%b\n' \
        "$BGREEN" "$BRED" "$BGREEN" "$NC"
    printf '%b   │%b\n' "$BGREEN" "$NC"
    printf '%b   ├%b %bTOTAL:%b   %b%s%b\n' \
        "$BGREEN" "$NC" "$BYELLOW" "$NC" "$WHITE" "$total_h" "$NC"
    printf '%b   ├%b %bUSED:%b    %b%s%b %b[active daemon lattice]%b\n' \
        "$BGREEN" "$NC" "$BYELLOW" "$NC" "$BRED" "$used_h" "$NC" "$DIM$BLUE" "$NC"
    printf '%b   ├%b %bFREE:%b    %b%s%b\n' \
        "$BGREEN" "$NC" "$BYELLOW" "$NC" "$BGREEN" "$free_h" "$NC"
    printf '%b   ├%b %bUSAGE:%b   [' \
        "$BGREEN" "$NC" "$BYELLOW" "$NC"
    progress_bar "$pct" 42
    printf '] %b%s%%%b\n' "$WHITE" "$pct" "$NC"
    printf '%b   └──────────────────────────────────────────────────────────────────%b\n' \
        "$DIM$BLUE" "$NC"
}

render_disk() {
    local total used free pct total_h used_h free_h

    read -r total used free pct <<<"$(get_disk_info)"

    total="${total:-1}"
    used="${used:-0}"
    free="${free:-0}"
    pct="${pct:-0}"

    total_h="$(human_bytes "$total")"
    used_h="$(human_bytes "$used")"
    free_h="$(human_bytes "$free")"

    printf '\n%b💿 ┌─[%b STORAGE MATRIX %b]────────────────────────────────────────────%b\n' \
        "$BYELLOW" "$BRED" "$BYELLOW" "$NC"
    printf '%b   │%b\n' "$BYELLOW" "$NC"
    printf '%b   ├%b %bMOUNT:%b   %b/%b %b[primary databank]%b\n' \
        "$BYELLOW" "$NC" "$BYELLOW" "$NC" "$WHITE" "$NC" "$DIM$BLUE" "$NC"
    printf '%b   ├%b %bTOTAL:%b   %b%s%b\n' \
        "$BYELLOW" "$NC" "$BYELLOW" "$NC" "$WHITE" "$total_h" "$NC"
    printf '%b   ├%b %bUSED:%b    %b%s%b\n' \
        "$BYELLOW" "$NC" "$BYELLOW" "$NC" "$BRED" "$used_h" "$NC"
    printf '%b   ├%b %bFREE:%b    %b%s%b\n' \
        "$BYELLOW" "$NC" "$BYELLOW" "$NC" "$BGREEN" "$free_h" "$NC"
    printf '%b   ├%b %bUSAGE:%b   [' \
        "$BYELLOW" "$NC" "$BYELLOW" "$NC"
    progress_bar "$pct" 42
    printf '] %b%s%%%b\n' "$WHITE" "$pct" "$NC"
    printf '%b   └──────────────────────────────────────────────────────────────────%b\n' \
        "$DIM$BLUE" "$NC"
}

render_network() {
    local ipaddr iface

    ipaddr="$(get_primary_ip)"
    iface="$(get_default_iface)"

    printf '\n%b📡 ┌─[%b NETWORK UPLINK %b]────────────────────────────────────────────%b\n' \
        "$BCYAN" "$BRED" "$BCYAN" "$NC"
    printf '%b   │%b\n' "$BCYAN" "$NC"
    printf '%b   ├%b %bIFACE:%b   %b%s%b\n' \
        "$BCYAN" "$NC" "$BYELLOW" "$NC" "$WHITE" "$iface" "$NC"
    printf '%b   ├%b %bIP:%b      %b%s%b\n' \
        "$BCYAN" "$NC" "$BYELLOW" "$NC" "$BGREEN" "$ipaddr" "$NC"
    printf '%b   └──────────────────────────────────────────────────────────────────%b\n' \
        "$DIM$BLUE" "$NC"
}

render_power() {
    local power

    power="$(get_power_usage)"

    printf '\n%b⚡ ┌─[%b POWER TELEMETRY %b]───────────────────────────────────────────%b\n' \
        "$BYELLOW" "$BRED" "$BYELLOW" "$NC"
    printf '%b   │%b\n' "$BYELLOW" "$NC"
    printf '%b   ├%b %bPOWER:%b   %b%s%b\n' \
        "$BYELLOW" "$NC" "$BYELLOW" "$NC" "$WHITE" "$power" "$NC"
    printf '%b   └──────────────────────────────────────────────────────────────────%b\n' \
        "$DIM$BLUE" "$NC"
}

render_assessment() {
    local cpu_pct mem_total mem_used mem_free mem_pct disk_total disk_used disk_free disk_pct
    local status status_msg color

    cpu_pct="$(get_load_percent)"
    read -r mem_total mem_used mem_free mem_pct <<<"$(get_memory_info)"
    read -r disk_total disk_used disk_free disk_pct <<<"$(get_disk_info)"

    cpu_pct="${cpu_pct:-0}"
    mem_pct="${mem_pct:-0}"
    disk_pct="${disk_pct:-0}"

    status="NOMINAL"
    status_msg="ALL SYSTEMS OPERATIONAL"
    color="$BGREEN"

    if [ "$cpu_pct" -ge 85 ] || [ "$mem_pct" -ge 85 ] || [ "$disk_pct" -ge 85 ]; then
        status="CRITICAL"
        status_msg="RESOURCE SATURATION IMMINENT"
        color="$BRED"
    elif [ "$cpu_pct" -ge 65 ] || [ "$mem_pct" -ge 65 ] || [ "$disk_pct" -ge 65 ]; then
        status="WARNING"
        status_msg="ELEVATED RESOURCE ACTIVITY"
        color="$BYELLOW"
    fi

    local _lbl_pad _row1 _row2 _pad1 _pad2
    printf -v _lbl_pad '%*s' $(( 18 - ${#NODE_LABEL} )) ''
    printf -v _row1 ' %s      %-10s %s' "THREAT ASSESSMENT:" "$status" "$status_msg"
    printf -v _row2 ' %s%s       %s' "$NODE_LABEL" "$_lbl_pad" "$NODE_MSG"
    _pad1=$(( 76 - ${#_row1} )); [ "$_pad1" -lt 1 ] && _pad1=1
    _pad2=$(( 76 - ${#_row2} )); [ "$_pad2" -lt 1 ] && _pad2=1

    printf '\n%b╔════════════════════════════════════════════════════════════════════════════╗%b\n' "$FRAME" "$NC"
    printf '%b║%b %bTHREAT ASSESSMENT:%b      %b%-10s%b %s%b%*s%b%b║%b\n' \
        "$FRAME" "$NC" "$BCYAN" "$NC" "$color" "$status" "$NC" "$status_msg" "$NC" "$_pad1" "" "$NC" "$FRAME" "$NC"
    printf '%b║%b %b%s%b%s       %b%s%b%*s%b%b║%b\n' \
        "$FRAME" "$NC" "$BPURPLE" "$NODE_LABEL" "$NC" "$_lbl_pad" "$WHITE" "$NODE_MSG" "$NC" "$_pad2" "" "$NC" "$FRAME" "$NC"
    printf '%b╚════════════════════════════════════════════════════════════════════════════╝%b\n' "$FRAME" "$NC"
}

render_image() {
    [ "$ENABLE_IMAGE" = "1" ] || return 0
    [ -f "$IMAGE_PATH" ] || return 0

    printf '\n'

    if has_cmd chafa; then
        chafa -f sixels \
              --size=18.2x9.8 \
              --work=9 \
              --optimize=9 \
              --color-space=din99d \
              --color-extractor=median \
              --dither=diffusion \
              --dither-intensity=0.85 \
              "$IMAGE_PATH" 2>/dev/null || \
        chafa --size=26x14 "$IMAGE_PATH" 2>/dev/null || true
    else
        printf '%b[ IMAGE MODULE OFFLINE ]%b chafa no está instalado o no está en PATH.\n' \
            "$DIM$YELLOW" "$NC"
    fi
}

render_footer() {
    printf '\n'
    hr "▒"
    printf '%bTRANSMISSION COMPLETE%b %b◼%b %bSESSION HANDOFF AUTHORIZED%b %b◼%b %bHASTA LA VISTA%b\n' \
        "$DIM$CYAN" "$NC" "$FRAME" "$NC" "$DIM$CYAN" "$NC" "$FRAME" "$NC" "$DIM$CYAN" "$NC"
    hr "▒"
    printf '\n'
}

# ============================================================================
# MAIN
# ============================================================================

main() {
    # Si no es terminal interactiva, no ensuciamos salidas de scripts remotos.
    if [ "$IS_TTY" -ne 1 ]; then
        return 0
    fi

    render_header
    render_boot_sequence
    render_cpu
    render_memory
    render_disk
    render_network
    render_power
    render_assessment
    render_image
    render_footer

    return 0
}

main "$@"
exit 0
