# Migración de NixOS a Arch Linux

Esta carpeta contiene todo lo necesario para migrar tu entorno personalizado (Hyprland, Quickshell TBATE, bilingüe ES/EN, alertas de batería 15%/5%, Kitty, Fastfetch, Zsh, Matugen, UPower, udev del ThinkPad, sysctl, zram y respaldos de bases de datos) hacia **Arch Linux**.

## Contenido
- `migrate.sh`: script modular e idempotente para ejecutar todo por fases o de una sola vez.
- `packages-pacman.txt`: lista de paquetes oficiales (`linux-lts`, Wayland/Hyprland, audio, fuentes, dev, etc.).
- `packages-aur.txt`: lista de paquetes AUR (`quickshell-git`, `awww-git`, `matugen-bin`, `vivaldi`, `mongodb-bin`, etc.).
- `etc/`: archivos de sistema exportados desde `configuration.nix`:
  - `UPower/UPower.conf` (15% / 5% / 2% + `PowerOff`, sin `HybridSleep`).
  - `udev/rules.d/99-thinkpad-power.rules` (umbrales BAT0 80% y perfiles AC/batería).
  - `sysctl.d/99-nixos-ported.conf` (BBR, `fq`, `vm.dirty_*`, `vm.max_map_count`).
  - `systemd/zram-generator.conf` (zram zstd al 50% de RAM).
  - `systemd/logind.conf.d/99-powerkey.conf` (`HandlePowerKey=ignore`).
  - `NetworkManager/conf.d/99-wifi-powersave-off.conf`.
  - `systemd/system/database-backup.{service,timer}`.
- `user/`: `hypridle.conf`, `zshrc`, `cava-wrapper.sh`, `mimeapps.list`.

## Pasos recomendados al instalar Arch
1. Instala Arch base con **`linux-lts`**, **`amd-ucode`**, `networkmanager`, `git` y `sudo`.
2. (Opcional si usas Steam/Wine) Habilita `[multilib]` en `/etc/pacman.conf` y descomenta la sección Gaming en `packages-pacman.txt`.
3. Clona o copia este repositorio en tu Arch recién instalado y ejecuta:
   ```bash
   chmod +x arch-migrate/migrate.sh

   # Vista previa sin tocar nada:
   ./arch-migrate/migrate.sh --all --dry-run

   # Ejecutar todo:
   ./arch-migrate/migrate.sh --all
   ```
   O por fases: `--packages`, `--system`, `--dotfiles`, `--services`.

## Detalles manuales después de migrar
- **PostgreSQL**: inicializa el clúster la primera vez:
  ```bash
  sudo -iu postgres initdb -D /var/lib/postgres/data
  sudo systemctl enable --now postgresql.service
  sudo -iu postgres createuser -s "$USER"
  sudo -iu postgres createdb "$USER"
  ```
- **Hyprland en Lua**: tu configuración actual carga `~/.config/hypr/config/hyprland.lua`. Comprueba que el paquete de `hyprland` instalado en Arch soporte configuración Lua (o traduce los bloques a `hyprland.conf`).
- **Disco `/mnt/datos`**: añade el montaje en `/etc/fstab` si usas los respaldos automáticos de bases de datos.
- **Guía Sylvie/Seris/Tessia**: en `~/.config/hypr/scripts/quickshell/guide/sylvie_brain.py`, puedes reemplazar la referencia a generación de NixOS y el botón `Deploy` por tu comando de actualización en Arch (`yay -Syu`).
