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

## Temas

| Tema | Encabezado | Paleta | Logo |
|---|---|---|---|
| `vanguard` (default) | VANGUARDMONITOR / CYBERDYNE | cian, azul, verde, rojo | `VGM-LOGO.png` |
| `csl` | CSL // CONSULTING & SOLUTIONS | TRON: cian neón y azul eléctrico alternados, rojo neón en alertas | `csl-logo.png` |

```bash
# tema CSL (servidores corporativos)
bash install.sh --theme csl
```

![Tema CSL](docs/screenshot-csl.png)

![Tema VANGUARDMONITOR](docs/screenshot-vanguard.png)

## Reemplazar o purgar una instalación anterior

```bash
# deja solo la instalación nueva, sin restos de la vieja
curl -fsSL https://raw.githubusercontent.com/VANGUARDMONITOR/vgm-login-banner/main/install.sh | sudo bash -s -- --purge --theme csl
```

`--purge` elimina la versión previa (sistema o usuario), los bloques en `~/.profile`, `~/.bashrc` y `~/.bash_profile`, y cualquier llamada al antiguo `05-SYSTEM.sh` de `~/SOPORTE`. Antes de reescribir un archivo guarda un respaldo `.bak-fecha` y valida la sintaxis; si algo quedara roto, lo deja intacto.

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

## Seguridad del repositorio

- *Privado* por defecto. Para instalaciones masivas se puede abrir un momento y volver a cerrar.
- *Releases inmutables*: un release publicado no se puede alterar.
- *Tags firmados* con SSH: `tag.gpgSign=true` en el repo; GitHub los marca como verificados.
- *Hook local* `.git/hooks/pre-push`: bloquea force-push y borrado de ramas.
- Branch protection y rulesets requieren GitHub Pro en repos privados; se activarán si algún día se contrata.

Alternar visibilidad:

```bash
bash tools/visibility.sh public    # abrir para desplegar
bash tools/visibility.sh private   # cerrar otra vez
```

## Licencia

Uso interno de VANGUARDMONITOR®.
