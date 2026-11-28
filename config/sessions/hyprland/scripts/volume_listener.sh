#!/usr/bin/env bash
set -u

# Garantizar instancia única para evitar duplicados al recargar Hyprland
LOCK_FILE="${XDG_RUNTIME_DIR:-/tmp}/volume_listener.lock"
exec 9>"$LOCK_FILE"
flock -n 9 || exit 0

# Helper functions to get current state
get_sink() { pactl get-default-sink 2>/dev/null; }
get_vol() { pamixer --get-volume 2>/dev/null; }
get_mute() { pamixer --get-mute 2>/dev/null; }

# 1. Initialize state
last_sink=$(get_sink)
last_vol=$(get_vol)
last_mute=$(get_mute)

# 2. Loop through events
pactl subscribe | grep --line-buffered "Event 'change' on sink" | while read -r _; do
    current_sink=$(get_sink)
    current_vol=$(get_vol)
    current_mute=$(get_mute)

    # CHECK 1: Did the Output Device change? (e.g. Headphones connected)
    if [[ "$current_sink" != "$last_sink" ]]; then
        last_sink="$current_sink"
        last_vol="$current_vol"
        last_mute="$current_mute"
        continue
    fi

    # CHECK 2: Did the Volume/Mute actually change on the SAME device?
    if [[ "$current_vol" != "$last_vol" ]] || [[ "$current_mute" != "$last_mute" ]]; then
        swayosd-client --output-volume 0
        last_vol="$current_vol"
        last_mute="$current_mute"
    fi
done
