# Guía de instalación — VGM Login Banner

## 1. Requisitos

- Ubuntu 22.04 o superior (probado en 25.10).
- Bash 5+, `coreutils`, `procps`, `util-linux`.
- Opcional: `chafa` (logo), `lm-sensors` (temperatura), `ipmitool`.

```bash
sudo apt update
sudo apt install -y chafa lm-sensors jq bc
sudo sensors-detect --auto
```

## 2. Instalación

### Repositorio público

```bash
curl -fsSL https://raw.githubusercontent.com/VANGUARDMONITOR/vgm-login-banner/main/install.sh | bash
```

### Repositorio privado (con gh autenticado)

```bash
gh repo clone VANGUARDMONITOR/vgm-login-banner /tmp/vgm-login && bash /tmp/vgm-login/install.sh
```

### Manual

```bash
git clone git@github.com:VANGUARDMONITOR/vgm-login-banner.git
cd vgm-login-banner
install -m 755 05-SYSTEM.sh ~/SOPORTE/0_SCRIPTS/05-SYSTEM.sh
install -m 644 assets/VGM-LOGO.png ~/SOPORTE/0_SCRIPTS/VGM-LOGO.png
```

Luego agregar a `~/.profile`:

```bash
# >>> VANGUARDMONITOR LOGIN SYSTEM START >>>
if [ -t 1 ] && [ -z "${VGM_BANNER_SHOWN:-}" ] && [ -x "$HOME/SOPORTE/0_SCRIPTS/05-SYSTEM.sh" ]; then
    export VGM_BANNER_SHOWN=1
    "$HOME/SOPORTE/0_SCRIPTS/05-SYSTEM.sh" || true
fi
# <<< VANGUARDMONITOR LOGIN SYSTEM END <<<
```

## 3. Personalización

| Variable | Default | Uso |
|---|---|---|
| `ENABLE_ANIMATION=0` | 1 | Login instantáneo, sin animación |
| `ENABLE_IMAGE=0` | 1 | Omite el logo |
| `SCAN_WIDTH=80` | 60 | Barra NEURAL BUS SCAN más larga |
| `VGM_DEST=/ruta` | `~/SOPORTE/0_SCRIPTS` | Otro destino de instalación |

Para fijarlas, expórtelas antes del bloque en `~/.profile`.

## 4. Cambiar el logo

Reemplace `assets/VGM-LOGO.png` por otra imagen PNG y vuelva a instalar. Recomendado: fondo transparente, 1000 px de alto.

## 5. Modos opcionales

```bash
# reemplazar el bloque anterior (actualización)
bash install.sh --replace-vgm

# silenciar el MOTD de Ubuntu para que solo quede el banner
bash install.sh --quiet-motd

# ver qué haría, sin tocar nada
bash install.sh --dry-run
```

`--quiet-motd` desactiva los scripts de `/etc/update-motd.d`, el timer de `motd-news` y `update-notifier-motd`. Deja respaldo de permisos en `/var/backups/vgm-motd-*.txt`; se revierte con `sudo chmod +x /etc/update-motd.d/*` y `sudo systemctl enable --now motd-news.timer`.

## 6. Desinstalar

```bash
bash install.sh --uninstall
```

Retira el bloque de `~/.profile` (con respaldo) y borra los archivos. No toca nada más.

## 6. Problemas frecuentes

| Síntoma | Causa | Solución |
|---|---|---|
| No aparece | Falta el bloque en `~/.profile` | Reinstalar |
| Sale dos veces | Shell anidado | Usar el instalador actual (guard `VGM_BANNER_SHOWN`) |
| Sin temperatura | `lm-sensors` sin configurar | `sudo sensors-detect --auto` |
| Logo invisible | Terminal sin soporte sixel | El script cae a símbolos; verificar `chafa --version` |
| Se corta en SSH | TTY no interactiva | Es intencional: no corre en `scp`/`rsync` |

## 7. Seguridad

- El script no usa `set -e` y termina con `|| true`: nunca bloquea el login.
- Solo se ejecuta si `[ -t 1 ]` (terminal interactiva).
- No hace llamadas de red.
- No lee ni imprime credenciales.
