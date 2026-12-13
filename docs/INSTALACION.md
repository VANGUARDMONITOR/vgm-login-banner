# Instalación — VGM Login Banner

## Ligera (usuario, sin carpetas propias)

```bash
curl -fsSL https://raw.githubusercontent.com/VANGUARDMONITOR/vgm-login-banner/main/install.sh | bash
```

- `~/.local/bin/vgm-login`
- `~/.local/share/vgm-login/logo.png`
- bloque en `~/.profile`

## Sistema (FHS, sin tocar homes)

```bash
curl -fsSL https://raw.githubusercontent.com/VANGUARDMONITOR/vgm-login-banner/main/install.sh | bash -s -- --system
```

- `/usr/local/bin/vgm-login`
- `/usr/local/share/vgm-login/logo.png`
- `/etc/profile.d/vgm-login.sh`

## Actualizar una instalación vieja

```bash
curl -fsSL https://raw.githubusercontent.com/VANGUARDMONITOR/vgm-login-banner/main/install.sh | bash -s -- --replace-vgm --hushlogin
```

El bloque anterior de `~/.profile` se retira y se reemplaza por el nuevo. La carpeta `~/SOPORTE/0_SCRIPTS` puede borrarse después si ya no se usa.

## Dependencias

```bash
sudo apt install -y chafa lm-sensors jq bc
sudo sensors-detect --auto
```

## Desinstalar

```bash
bash install.sh --uninstall
bash install.sh --system --uninstall
```

## Variables

`ENABLE_ANIMATION`, `ENABLE_IMAGE`, `SCAN_WIDTH`, `VGM_IMAGE_PATH`.
