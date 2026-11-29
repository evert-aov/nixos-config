#!/usr/bin/env bash
set -euo pipefail

hex="$(hyprpicker -a -n 2>/dev/null | tr -d '[:space:]' || true)"
[[ -z "$hex" ]] && exit 0

swatch="/tmp/hyprpicker_swatch.png"
magick -size 48x48 "xc:${hex}" "$swatch" 2>/dev/null || swatch=""

if [[ -n "$swatch" && -f "$swatch" ]]; then
    notify-send -a "Color Picker" -i "$swatch" -t 2800 "Color copiado" "$hex" 2>/dev/null || true
else
    notify-send -a "Color Picker" -t 2800 "Color copiado" "$hex" 2>/dev/null || true
fi
