# Instalación — VGM Login Banner

## Por defecto: todo el sistema

```bash
curl -fsSL https://raw.githubusercontent.com/VANGUARDMONITOR/vgm-login-banner/main/install.sh | bash
```

Pide sudo. Instala:
- `/usr/local/bin/vgm-login`
- `/usr/local/share/vgm-login/logo.png`
- `/etc/profile.d/vgm-login.sh`

## Solo usuario

```bash
curl -fsSL https://raw.githubusercontent.com/VANGUARDMONITOR/vgm-login-banner/main/install.sh | bash -s -- --user
```

- `~/.local/bin/vgm-login`
- `~/.local/share/vgm-login/logo.png`
- bloque en `~/.profile`

## Actualizar una instalación anterior

```bash
curl -fsSL https://raw.githubusercontent.com/VANGUARDMONITOR/vgm-login-banner/main/install.sh | bash -s -- --user --replace-vgm --hushlogin
```

## Desinstalar

```bash
bash install.sh --uninstall
bash install.sh --user --uninstall
```

## Dependencias

```bash
sudo apt install -y chafa lm-sensors jq bc
sudo sensors-detect --auto
```
