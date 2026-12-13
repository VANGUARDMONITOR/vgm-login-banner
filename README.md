# VGM Login Banner — VANGUARDMONITOR®

Identidad de VANGUARDMONITOR desde el shell: banner de inicio de sesión con CPU, memoria, disco, red, temperatura y estado del sistema.

![Vista previa](docs/screenshot-login.png)

## Instalación por defecto (todo el sistema)

```bash
curl -fsSL https://raw.githubusercontent.com/VANGUARDMONITOR/vgm-login-banner/main/install.sh | bash
```

Pide `sudo` una vez. Deja:

| Qué | Dónde |
|---|---|
| Ejecutable | `/usr/local/bin/vgm-login` |
| Logo | `/usr/local/share/vgm-login/logo.png` |
| Enganche | `/etc/profile.d/vgm-login.sh` (todos los usuarios) |

## Solo para un usuario

```bash
curl -fsSL https://raw.githubusercontent.com/VANGUARDMONITOR/vgm-login-banner/main/install.sh | bash -s -- --user
```

| Qué | Dónde |
|---|---|
| Ejecutable | `~/.local/bin/vgm-login` |
| Logo | `~/.local/share/vgm-login/logo.png` |
| Enganche | bloque en `~/.profile` |

## Opciones

| Flag | Efecto |
|---|---|
| `--user` | Instala solo para el usuario actual |
| `--hushlogin` | Silencia el MOTD para el usuario (`~/.hushlogin`) |
| `--quiet-motd` | Silencia el MOTD del sistema (sudo) |
| `--replace-vgm` | Reemplaza el bloque anterior en `~/.profile` |
| `--dry-run` | Muestra lo que haría |
| `--uninstall` | Retira todo lo instalado |

## Desinstalar

```bash
bash install.sh --uninstall            # sistema (por defecto)
bash install.sh --user --uninstall     # usuario
```

## Requisitos

```bash
sudo apt install -y chafa lm-sensors jq bc
sudo sensors-detect --auto
```

## Variables

| Variable | Default | Efecto |
|---|---|---|
| `ENABLE_ANIMATION` | `1` | `0` sin animaciones |
| `ENABLE_IMAGE` | `1` | `0` sin logo |
| `SCAN_WIDTH` | `60` | Largo de la barra |
| `VGM_IMAGE_PATH` | autodetectado | Ruta explícita al logo |

## Auditoría de login

```bash
curl -fsSL https://raw.githubusercontent.com/VANGUARDMONITOR/vgm-login-banner/main/tools/login-audit.sh | bash
```

## Licencia

Uso interno de VANGUARDMONITOR®.
