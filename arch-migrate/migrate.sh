#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Script de migración NixOS -> Arch Linux
# Porta tus dotfiles, Quickshell TBATE, scripts, configs de /etc y paquetes.
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

DO_PACKAGES=0
DO_SYSTEM=0
DO_DOTFILES=0
DO_SERVICES=0
DRY_RUN=0

usage() {
  cat <<EOF
Uso: $0 [opciones]

Opciones:
  --all         Ejecuta todas las fases (packages + system + dotfiles + services)
  --packages    Instala paquetes oficiales (pacman) y AUR (yay)
  --system      Instala configs de /etc (UPower, udev, sysctl, zram, logind, backup) y grupos
  --dotfiles    Copia Hyprland, Quickshell TBATE, Kitty, Fastfetch, Zsh, Matugen, fuentes y cursor
  --services    Habilita servicios systemd de sistema y de usuario
  --dry-run     Muestra las acciones sin modificar el sistema
  -h, --help    Muestra esta ayuda
EOF
}

if (( $# == 0 )); then
  usage
  exit 1
fi

while (( $# > 0 )); do
  case "$1" in
    --all)      DO_PACKAGES=1; DO_SYSTEM=1; DO_DOTFILES=1; DO_SERVICES=1 ;;
    --packages) DO_PACKAGES=1 ;;
    --system)   DO_SYSTEM=1 ;;
    --dotfiles) DO_DOTFILES=1 ;;
    --services) DO_SERVICES=1 ;;
    --dry-run)  DRY_RUN=1 ;;
    -h|--help)  usage; exit 0 ;;
    *) echo "Opción desconocida: $1" >&2; usage; exit 2 ;;
  esac
  shift
done

if [[ $EUID -eq 0 ]]; then
  echo "ERROR: Ejecuta este script como tu usuario normal (no como root); pedirá sudo cuando sea necesario." >&2
  exit 1
fi

log()  { printf '\n\033[1;35m==>\033[0m \033[1m%s\033[0m\n' "$*"; }
info() { printf '  \033[0;36m->\033[0m %s\n' "$*"; }
warn() { printf '  \033[1;33m[!]\033[0m %s\n' "$*"; }

run() {
  if (( DRY_RUN )); then
    printf '  [dry-run] %s\n' "$*"
  else
    "$@"
  fi
}

read_pkg_list() {
  local file="$1"
  grep -vE '^\s*(#|$)' "$file" | awk '{print $1}'
}

# ------------------------------------------------------------------------------
# 1. PAQUETES (pacman + yay AUR)
# ------------------------------------------------------------------------------
install_packages() {
  log "Fase 1: Instalando paquetes de pacman y AUR"

  mapfile -t pacman_pkgs < <(read_pkg_list "$SCRIPT_DIR/packages-pacman.txt")
  if (( ${#pacman_pkgs[@]} > 0 )); then
    info "Instalando ${#pacman_pkgs[@]} paquetes desde repositorios oficiales..."
    run sudo pacman -Syu --needed --noconfirm "${pacman_pkgs[@]}"
  fi

  if ! command -v yay >/dev/null 2>&1; then
    info "Instalando yay-bin desde AUR..."
    if (( DRY_RUN )); then
      echo "  [dry-run] git clone https://aur.archlinux.org/yay-bin.git && makepkg -si"
    else
      local tmpdir
      tmpdir="$(mktemp -d)"
      git clone https://aur.archlinux.org/yay-bin.git "$tmpdir/yay-bin"
      (cd "$tmpdir/yay-bin" && makepkg -si --noconfirm)
      rm -rf "$tmpdir"
    fi
  fi

  mapfile -t aur_pkgs < <(read_pkg_list "$SCRIPT_DIR/packages-aur.txt")
  if (( ${#aur_pkgs[@]} > 0 )); then
    info "Instalando ${#aur_pkgs[@]} paquetes desde AUR..."
    run yay -S --needed --noconfirm "${aur_pkgs[@]}"
  fi
}

# ------------------------------------------------------------------------------
# 2. CONFIGURACIÓN DE SISTEMA (/etc, grupos, database-backup)
# ------------------------------------------------------------------------------
install_system() {
  log "Fase 2: Instalando configuraciones de sistema en /etc"

  local files=(
    "UPower/UPower.conf"
    "udev/rules.d/99-thinkpad-power.rules"
    "sysctl.d/99-nixos-ported.conf"
    "systemd/zram-generator.conf"
    "systemd/logind.conf.d/99-powerkey.conf"
    "NetworkManager/conf.d/99-wifi-powersave-off.conf"
    "systemd/system/database-backup.service"
    "systemd/system/database-backup.timer"
  )

  for rel in "${files[@]}"; do
    info "Instalando /etc/$rel"
    run sudo install -Dm644 "$SCRIPT_DIR/etc/$rel" "/etc/$rel"
  done

  if [[ -f "$REPO_DIR/config/services/database_backup.py" ]]; then
    info "Instalando /usr/local/bin/database-backup"
    run sudo install -Dm755 "$REPO_DIR/config/services/database_backup.py" "/usr/local/bin/database-backup"
  fi

  info "Agregando usuario '$USER' a grupos necesarios (si existen)..."
  local grp
  for grp in wheel video input docker libvirt vboxusers network; do
    if getent group "$grp" >/dev/null 2>&1; then
      run sudo usermod -aG "$grp" "$USER"
    fi
  done

  if [[ -x /usr/bin/zsh && "${SHELL:-}" != "/usr/bin/zsh" ]]; then
    info "Cambiando shell por defecto a /usr/bin/zsh"
    run chsh -s /usr/bin/zsh "$USER"
  fi

  info "Recargando sysctl, udev y systemd..."
  run sudo sysctl --system >/dev/null || true
  run sudo udevadm control --reload-rules || true
  run sudo udevadm trigger --subsystem-match=power_supply || true
  run sudo systemctl daemon-reload

  if ! grep -q '/mnt/datos' /etc/fstab 2>/dev/null; then
    warn "Recuerda agregar tu disco /mnt/datos en /etc/fstab si quieres los respaldos automáticos:"
    warn "UUID=bfcecd32-0eef-43df-afe9-3adb96680981  /mnt/datos  ext4  defaults,noatime  0 2"
  fi
}

# ------------------------------------------------------------------------------
# 3. DOTFILES Y PERSONALIZACIÓN DE USUARIO (~/.config, ~/.local)
# ------------------------------------------------------------------------------
install_dotfiles() {
  log "Fase 3: Desplegando dotfiles, Quickshell TBATE, fuentes y cursor"

  run mkdir -p \
    "$HOME/.config/hypr/tbate" \
    "$HOME/.config/kitty" \
    "$HOME/.config/fastfetch" \
    "$HOME/.config/matugen" \
    "$HOME/.config/cava" \
    "$HOME/.config/zed" \
    "$HOME/.config/nvim" \
    "$HOME/.config/zsh" \
    "$HOME/.config/gtk-3.0" \
    "$HOME/.config/gtk-4.0" \
    "$HOME/.config/environment.d" \
    "$HOME/.local/bin" \
    "$HOME/.local/share/fonts" \
    "$HOME/.local/share/icons/ArcMidnight-Cursors" \
    "$HOME/.icons/default"

  # Hyprland + Quickshell TBATE
  info "Copiando Hyprland (scripts, config, templates, fondos TBATE, hypridle.conf)..."
  run rsync -a --delete "$REPO_DIR/config/sessions/hyprland/scripts/" "$HOME/.config/hypr/scripts/"
  run rsync -a "$REPO_DIR/config/sessions/hyprland/config/" "$HOME/.config/hypr/config/"
  run rsync -a "$REPO_DIR/config/sessions/hyprland/templates/" "$HOME/.config/hypr/templates/"
  run cp "$REPO_DIR/wallpapers/boot/01-tbate-aether-armor.jpg" "$HOME/.config/hypr/tbate/armor.jpg"
  run cp "$REPO_DIR/wallpapers/boot/03-tbate-convergence.jpg" "$HOME/.config/hypr/tbate/convergence.jpg"
  run cp "$SCRIPT_DIR/user/hypridle.conf" "$HOME/.config/hypr/hypridle.conf"

  # Programas
  info "Copiando configuraciones de Kitty, Fastfetch, Matugen, Cava, Zed y Neovim..."
  run cp "$REPO_DIR/config/programs/kitty/kitty.conf" "$HOME/.config/kitty/kitty.conf"
  run bash -c "cp '$REPO_DIR/config/programs/fastfetch/'*.jsonc '$HOME/.config/fastfetch/'"
  run cp "$REPO_DIR/config/programs/matugen/config.toml" "$HOME/.config/matugen/config.toml"
  run rsync -a "$REPO_DIR/config/programs/matugen/templates/" "$HOME/.config/matugen/templates/"
  run cp "$REPO_DIR/config/programs/cava/config" "$HOME/.config/cava/config_base"
  run install -m755 "$SCRIPT_DIR/user/cava-wrapper.sh" "$HOME/.local/bin/cava"
  run cp "$REPO_DIR/config/programs/zed/settings.json" "$HOME/.config/zed/settings.json"
  run cp "$REPO_DIR/config/programs/neovim/nvim/init.lua" "$HOME/.config/nvim/init.lua"

  # Zsh + Oh My Zsh
  info "Configurando Zsh y zsh-init.sh..."
  run cp "$REPO_DIR/config/programs/zsh/zsh-init.sh" "$HOME/.config/zsh/zsh-init.sh"
  if [[ -f "$HOME/.zshrc" && ! -f "$HOME/.zshrc.pre-arch-migrate" ]]; then
    run cp "$HOME/.zshrc" "$HOME/.zshrc.pre-arch-migrate"
  fi
  run cp "$SCRIPT_DIR/user/zshrc" "$HOME/.zshrc"
  if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
    info "Instalando Oh My Zsh (sin sobrescribir .zshrc)..."
    if (( DRY_RUN )); then
      echo "  [dry-run] git clone https://github.com/ohmyzsh/ohmyzsh.git ~/.oh-my-zsh"
    else
      git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh" || warn "No se pudo clonar Oh My Zsh (sin red o ya existe)."
    fi
  fi

  # Scripts propios (~/.local/bin)
  info "Instalando scripts personales en ~/.local/bin..."
  local s base
  for s in "$REPO_DIR/scripts/"*; do
    [[ -f "$s" ]] || continue
    base="$(basename "$s")"
    base="${base%.sh}"
    base="${base%.py}"
    run install -m755 "$s" "$HOME/.local/bin/$base"
  done

  # GTK Matugen CSS + MIME + Dolphin + Variables de sesión
  info "Configurando GTK CSS (Matugen), mimeapps y variables de entorno..."
  if (( ! DRY_RUN )); then
    printf '@import url("file://%s/.cache/matugen/colors-gtk.css");\n' "$HOME" > "$HOME/.config/gtk-3.0/gtk.css"
    printf '@import url("file://%s/.cache/matugen/colors-gtk.css");\n' "$HOME" > "$HOME/.config/gtk-4.0/gtk.css"
    cat > "$HOME/.config/environment.d/99-custom.conf" <<ENVEOF
TERMINAL=kitty
QT_QPA_PLATFORMTHEME=qt6ct
NIXOS_OZONE_WL=1
ELECTRON_OZONE_PLATFORM_HINT=auto
XCURSOR_THEME=ArcMidnight-Cursors
XCURSOR_SIZE=24
ENVEOF
    cat > "$HOME/.icons/default/index.theme" <<ICONEOf
[Icon Theme]
Inherits=ArcMidnight-Cursors
ICONEOf
  fi
  run cp "$SCRIPT_DIR/user/mimeapps.list" "$HOME/.config/mimeapps.list"

  # Fuentes locales
  if [[ -d "$REPO_DIR/config/fonts" ]]; then
    info "Instalando fuentes locales y regenerando caché..."
    run rsync -a "$REPO_DIR/config/fonts/" "$HOME/.local/share/fonts/"
    run fc-cache -f || true
  fi

  # Cursor ArcMidnight-Cursors
  if [[ -f "$REPO_DIR/assets/arcmidnight-cursors.tar.gz" ]]; then
    info "Instalando cursor ArcMidnight-Cursors..."
    if (( DRY_RUN )); then
      echo "  [dry-run] tar -xzf assets/arcmidnight-cursors.tar.gz -> ~/.local/share/icons/ArcMidnight-Cursors"
    else
      local tmpc
      tmpc="$(mktemp -d)"
      tar -xzf "$REPO_DIR/assets/arcmidnight-cursors.tar.gz" -C "$tmpc"
      cp -a "$tmpc/source/dist/." "$HOME/.local/share/icons/ArcMidnight-Cursors/"
      rm -rf "$tmpc"
    fi
  fi
}

# ------------------------------------------------------------------------------
# 4. SERVICIOS SYSTEMD (sistema y usuario)
# ------------------------------------------------------------------------------
enable_services() {
  log "Fase 4: Habilitando servicios systemd"

  local sys_units=(
    "NetworkManager.service"
    "bluetooth.service"
    "power-profiles-daemon.service"
    "upower.service"
    "fstrim.timer"
    "cups.service"
    "sshd.service"
    "docker.service"
    "libvirtd.service"
    "postgresql.service"
    "mongodb.service"
    "database-backup.timer"
    "gdm.service"
  )

  local unit
  for unit in "${sys_units[@]}"; do
    if systemctl list-unit-files "$unit" >/dev/null 2>&1; then
      info "Habilitando $unit"
      run sudo systemctl enable "$unit" || warn "No se pudo habilitar $unit"
    else
      warn "Unidad no encontrada (paquete no instalado): $unit"
    fi
  done

  local user_units=(
    "pipewire.service"
    "pipewire-pulse.service"
    "wireplumber.service"
    "hypridle.service"
  )

  for unit in "${user_units[@]}"; do
    if systemctl --user list-unit-files "$unit" >/dev/null 2>&1; then
      info "Habilitando (user) $unit"
      run systemctl --user enable "$unit" || true
    fi
  done
}

# ------------------------------------------------------------------------------
# EJECUCIÓN
# ------------------------------------------------------------------------------
(( DO_PACKAGES )) && install_packages
(( DO_SYSTEM ))   && install_system
(( DO_DOTFILES )) && install_dotfiles
(( DO_SERVICES )) && enable_services

log "Migración completada."
info "Notas finales:"
info "  1) Asegúrate de arrancar con el kernel linux-lts (en Limine o GRUB) con parámetros: quiet splash amd_pstate=active tsc=reliable"
info "  2) Revisa ~/.config/hypr/config/hyprland.lua: si tu versión de Hyprland en Arch no soporta Lua, tradúcelo a hyprland.conf."
info "  3) Si usas PostgreSQL en Arch, inicializa el cluster antes de arrancar postgresql.service:"
info "     sudo -iu postgres initdb -D /var/lib/postgres/data"
