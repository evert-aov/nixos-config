#!/usr/bin/env bash

# Reload Kitty instances
killall -USR1 .kitty-wrapped


# Reload CAVA
if pgrep -x "cava" > /dev/null; then
    # Rebuild the final config file from the base and newly generated colors
    cat ~/.config/cava/config_base ~/.config/cava/colors > ~/.config/cava/config 2>/dev/null
    # Tell CAVA to reload the config
    killall -USR1 cava
fi

# Reload SwayNC CSS styling dynamically without killing the daemon
if command -v swaync-client &> /dev/null; then
    swaync-client -rs
fi

# Restarting swayosd.service is currently the ONLY way to reload its CSS.
# WARNING: This is what causes the sound problems. Because swayosd-server 
# forcefully reconnects to an audio server on boot, restarting it causes audio drops/pops.
if systemctl --user is-active --quiet swayosd.service; then
    systemctl --user restart swayosd.service &
fi

# Restore the mode selected for this wallpaper after refreshing GTK CSS.
bash "$(dirname "${BASH_SOURCE[0]}")/sync_theme_mode.sh"

# Update Hyprland window borders live from the newly generated colors.lua
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" && -f "$HOME/.config/hypr/colors.lua" ]]; then
    hyprctl eval 'local ok, c = pcall(dofile, os.getenv("HOME") .. "/.config/hypr/colors.lua"); if ok and c then hl.config({ general = { col = { active_border = c.active_border, inactive_border = c.inactive_border } } }) end' >/dev/null 2>&1 || true
fi

# Reload GNOME Shell Matugen theme if running inside GNOME
if command -v gnome-matugen-sync &> /dev/null && [[ "${XDG_CURRENT_DESKTOP:-}" == *GNOME* ]]; then
    gnome-matugen-sync &
fi

wait
