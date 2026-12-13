#!/usr/bin/env bash
# login-audit.sh — radiografía del arranque y del login
set -u
OUT=/tmp/login-report.txt
{
echo "===== 1. SISTEMA ====="
hostnamectl 2>/dev/null | sed -n '1,6p'
echo "uptime: $(uptime -p 2>/dev/null)"
echo "boot:   $(who -b 2>/dev/null)"
systemctl --failed --no-pager 2>/dev/null | head -8
echo
echo "===== 2. ARRANQUE SYSTEMD ====="
systemd-analyze 2>/dev/null
systemd-analyze blame 2>/dev/null | head -10
echo
echo "===== 3. CADENA DE LOGIN ====="
for f in /etc/profile /etc/bash.bashrc /etc/environment ~/.bash_profile ~/.bash_login ~/.profile ~/.bashrc ~/.pam_environment; do
  if [ -e "$f" ]; then printf '%-26s %7s B  %s\n' "$f" "$(stat -c%s "$f")" "$(stat -c%y "$f" | cut -d. -f1)"; fi
done
echo "profile.d:"; ls -1 /etc/profile.d 2>/dev/null | tr '\n' ' '; echo
echo
echo "===== 4. QUE IMPRIME AL ENTRAR ====="
grep -nE 'echo|printf|cat |fastfetch|neofetch|btop|05-SYSTEM|VGM|motd|figlet|toilet|lolcat' \
  /etc/profile /etc/bash.bashrc ~/.profile ~/.bashrc 2>/dev/null | head -40
echo
echo "===== 5. SSH Y PAM ====="
grep -iE '^(PrintMotd|PrintLastLog|Banner|UsePAM)' /etc/ssh/sshd_config 2>/dev/null
grep -nE 'pam_motd|pam_exec' /etc/pam.d/sshd 2>/dev/null
[ -f ~/.ssh/rc ] && { echo '--- ~/.ssh/rc ---'; cat ~/.ssh/rc; }
[ -f /etc/ssh/sshrc ] && { echo '--- /etc/ssh/sshrc ---'; cat /etc/ssh/sshrc; }
echo
echo "===== 6. MOTD ====="
ls -l ~/.hushlogin 2>/dev/null || echo 'sin ~/.hushlogin'
ls -l /etc/motd /run/motd.dynamic 2>/dev/null
for f in /etc/update-motd.d/*; do [ -x "$f" ] && echo "EJECUTABLE $f"; done
echo
echo "===== 7. EJECUCION REAL EN PTY ====="
script -qec "bash -lic 'true'" /tmp/login-trace.txt >/dev/null 2>&1
echo "CYBERDYNE:        $(grep -c CYBERDYNE /tmp/login-trace.txt)"
echo "TRANSMISSION:     $(grep -c 'TRANSMISSION COMPLETE' /tmp/login-trace.txt)"
echo "AUTONOMOUS:       $(grep -c 'AUTONOMOUS LOGIN' /tmp/login-trace.txt)"
echo "lineas totales:   $(wc -l < /tmp/login-trace.txt)"
echo "--- primeras 12 ---"; head -12 /tmp/login-trace.txt | cat -v | cut -c1-110
echo "--- ultimas 8 ---"; tail -8 /tmp/login-trace.txt | cat -v | cut -c1-110
echo
echo "===== 8. TIEMPO DE LOGIN ====="
/usr/bin/time -f 'login completo: %e s' script -qec "bash -lic 'true'" /dev/null >/dev/null
echo
echo "===== 9. VARIABLES DEL BANNER ====="
grep -nE 'ENABLE_ANIMATION|ENABLE_IMAGE|SCAN_WIDTH|VGM_' ~/.profile ~/.bashrc 2>/dev/null || echo 'sin variables definidas'
grep -c 'VANGUARDMONITOR LOGIN SYSTEM START' ~/.profile 2>/dev/null | sed 's/^/bloques VGM en .profile: /'
} > "$OUT" 2>&1
wc -l "$OUT"
cat "$OUT"
