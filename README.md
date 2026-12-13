# VGM Login Banner — VANGUARDMONITOR

Banner de inicio de sesión cyberpunk para servidores Ubuntu. Muestra CPU, memoria, disco, red, temperatura y estado del sistema en cada login SSH, con animación de arranque y logo en la terminal.

![Vista previa](docs/screenshot-login.png)

## Instalación en una línea

El repositorio es **privado**, así que la instalación usa `gh` ya autenticado:

```bash
gh repo clone VANGUARDMONITOR/vgm-login-banner /tmp/vgm-login && bash /tmp/vgm-login/install.sh
```

Si el repositorio se hace público, también funciona en una línea:

```bash
curl -fsSL https://raw.githubusercontent.com/VANGUARDMONITOR/vgm-login-banner/main/install.sh | bash
```

El instalador:

1. Descarga el script y el logo a `~/SOPORTE/0_SCRIPTS`.
2. Hace copia de seguridad de lo que ya exista.
3. Agrega el bloque de arranque a `~/.profile` sin duplicarlo.
4. Avisa si faltan dependencias opcionales.

## Modos del instalador

| Flag | Qué hace |
|---|---|
| `--replace-vgm` | Reemplaza el bloque anterior de VANGUARDMONITOR en `~/.profile` (renovación) |
| `--quiet-motd` | Silencia el MOTD por defecto de Ubuntu (`/etc/update-motd.d`, `motd-news`, `update-notifier`) |
| `--dry-run` | Muestra lo que haría, sin cambios |
| `--uninstall` | Retira el banner y el bloque de `~/.profile` |

`--quiet-motd` requiere `sudo`, guarda un respaldo de permisos en `/var/backups/vgm-motd-*.txt` y se revierte con `sudo chmod +x /etc/update-motd.d/*`.

## Desinstalar

```bash
curl -fsSL https://raw.githubusercontent.com/VANGUARDMONITOR/vgm-login-banner/main/install.sh | bash -s -- --uninstall
```

## Requisitos

| Tipo | Paquetes |
|---|---|
| Obligatorios | `bash`, `awk`, `sed`, `grep`, `coreutils`, `procps`, `util-linux`, `lm-sensors` |
| Opcionales | `chafa` (logo), `ipmitool` (temperatura IPMI), `jq`, `bc` |

```bash
sudo apt update && sudo apt install -y chafa lm-sensors ipmitool jq bc
sudo sensors-detect --auto
```

## Variables

| Variable | Default | Efecto |
|---|---|---|
| `ENABLE_ANIMATION` | `1` | `0` desactiva animaciones |
| `ENABLE_IMAGE` | `1` | `0` no dibuja el logo con chafa |
| `SCAN_WIDTH` | `60` | Largo de la barra NEURAL BUS SCAN |
| `VGM_DEST` | `~/SOPORTE/0_SCRIPTS` | Destino de instalación |

## Cómo funciona

- `~/.profile` lanza el banner solo en terminal interactiva (`-t 1`), para no afectar `scp`, `rsync` ni scripts remotos.
- Usa un guard (`VGM_BANNER_SHOWN`) para no repetirse en shells anidados.
- No usa `set -e`: cualquier fallo se ignora y el login continúa.
- Los colores se desactivan si la salida no es TTY o no es UTF-8.
- La imagen se muestra con `chafa` si está disponible; si no, se omite.

## Estructura del repositorio

```text
.
├── 05-SYSTEM.sh          # script del banner
├── install.sh            # instalador / desinstalador
├── assets/
│   └── VGM-LOGO.png      # logo
├── docs/
│   ├── screenshot-login.png
│   └── INSTALACION.md
└── README.md
```

## Solución de problemas

| Síntoma | Causa probable | Solución |
|---|---|---|
| No aparece el banner | `~/.profile` no tiene el bloque | Reinstalar o revisar el archivo |
| Aparece dos veces | shell anidado sin guard | Actualizar al instalador actual |
| Logo distorsionado | tamaño de terminal | Ajustar `SCAN_WIDTH` o `chafa --size` |
| Sin temperatura | `lm-sensors` no configurado | `sudo sensors-detect --auto` |

## Licencia

Uso interno de VANGUARDMONITOR. Todos los derechos reservados.
