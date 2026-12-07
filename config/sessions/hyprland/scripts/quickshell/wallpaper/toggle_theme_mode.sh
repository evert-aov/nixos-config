#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell/theme-mode"
source "$SCRIPT_DIR/../../lang_helper.sh"

current="dark"
if [[ -f "$STATE_FILE" ]]; then
    read -r current < "$STATE_FILE" || true
fi

if [[ "$current" == "light" ]]; then
    next_mode="dark"
    label="$(qs_tr "Modo Oscuro" "Dark Mode")"
else
    next_mode="light"
    label="$(qs_tr "Modo Claro" "Light Mode")"
fi

# Find current wallpaper image
img=""
if command -v awww >/dev/null 2>&1; then
    img="$(awww query 2>/dev/null | sed -n 's/.*image: //p' | head -n1 || true)"
fi
if [[ -z "$img" || ! -f "$img" ]]; then
    wp_dir="${WALLPAPER_DIR:-$HOME/Pictures/Wallpapers}"
    img="$(find "$wp_dir" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \) | head -n1 || true)"
fi

if [[ -n "$img" && -f "$img" ]]; then
    FORCE_MODE="$next_mode" bash "$SCRIPT_DIR/apply_palette.sh" "$img"
else
    # Fallback without wallpaper image
    mkdir -p "$(dirname "$STATE_FILE")"
    printf '%s\n' "$next_mode" > "$STATE_FILE"
fi

bash "$SCRIPT_DIR/matugen_reload.sh"
notify-send -a "$(qs_tr "Tema" "Theme")" -t 2000 "$(qs_tr "Tema Actualizado" "Theme Updated")" "$label $(qs_tr "aplicado" "applied")" 2>/dev/null || true
