# VGM Login Banner — VANGUARDMONITOR

Banner de inicio de sesión cyberpunk para Ubuntu: CPU, memoria, disco, red, temperatura y estado del sistema, con logo y animación.

![Vista previa](docs/screenshot-login.png)

## Instalación ligera (recomendada)

Usa rutas estándar del sistema, *sin crear carpetas propias* en el home:

```bash
curl -fsSL https://raw.githubusercontent.com/VANGUARDMONITOR/vgm-login-banner/main/install.sh | bash
```

| Qué | Dónde |
|---|---|
| Ejecutable | `~/.local/bin/vgm-login` |
| Logo | `~/.local/share/vgm-login/logo.png` |
| Enganche | bloque en `~/.profile` (archivo existente) |

## Instalación para todo el sistema

Sin tocar el home de nadie; usa rutas FHS:

```bash
curl -fsSL https://raw.githubusercontent.com/VANGUARDMONITOR/vgm-login-banner/main/install.sh | bash -s -- --system
```

| Qué | Dónde |
|---|---|
| Ejecutable | `/usr/local/bin/vgm-login` |
| Logo | `/usr/local/share/vgm-login/logo.png` |
| Enganche | `/etc/profile.d/vgm-login.sh` |

## Opciones

| Flag | Efecto |
|---|---|
| `--system` | Instala en rutas del sistema (sudo) |
| `--hushlogin` | Silencia el MOTD solo para el usuario (`~/.hushlogin`) |
| `--quiet-motd` | Silencia el MOTD del sistema (sudo) |
| `--replace-vgm` | Reemplaza el bloque anterior en `~/.profile` |
| `--dry-run` | Muestra lo que haría |
| `--uninstall` | Retira todo lo instalado |

## Desinstalar

```bash
# usuario
bash install.sh --uninstall

# sistema
bash install.sh --system --uninstall
```

## Requisitos

```bash
sudo apt install -y chafa lm-sensors jq bc
sudo sensors-detect --auto
```

## Variables

| Variable | Default | Efecto |
|---|---|---|
| `ENABLE_ANIMATION` | `1` | `0` desactiva animaciones |
| `ENABLE_IMAGE` | `1` | `0` oculta el logo |
| `SCAN_WIDTH` | `60` | Largo de la barra NEURAL BUS SCAN |
| `VGM_IMAGE_PATH` | autodetectado | Ruta explícita al logo |

## Cómo funciona

- Corre solo en TTY interactiva (`-t 1`): no afecta `scp`, `rsync` ni scripts.
- Guard `VGM_BANNER_SHOWN`: no se repite en shells anidados.
- Sin `set -e`: cualquier fallo se ignora y el login continúa.
- Logo autodetectado junto al script o en `../share/vgm-login/`.

## Auditoría

```bash
curl -fsSL https://raw.githubusercontent.com/VANGUARDMONITOR/vgm-login-banner/main/tools/login-audit.sh | bash
```

## Licencia

Uso interno de VANGUARDMONITOR.
