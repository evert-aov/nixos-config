#!/usr/bin/env bash
set -euo pipefail

SETTINGS_FILE="$HOME/.config/hypr/settings.json"
mkdir -p "$(dirname "$SETTINGS_FILE")"
source "$(dirname "${BASH_SOURCE[0]}")/lang_helper.sh"

action="${1:-toggle}"

state=$(python3 - "$SETTINGS_FILE" "$action" <<'PY'
import json, os, sys

path, action = sys.argv[1], sys.argv[2]
data = {}
if os.path.isfile(path):
    try:
        with open(path, "r", encoding="utf-8") as f:
            loaded = json.load(f)
            if isinstance(loaded, dict):
                data = loaded
    except Exception:
        pass

current = bool(data.get("noGaps", False))
if action == "toggle":
    nxt = not current
elif action == "on":
    nxt = True
elif action == "off":
    nxt = False
else:
    nxt = current

if action != "restore" or "noGaps" not in data:
    data["noGaps"] = nxt
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2)
        f.write("\n")
    os.replace(tmp, path)

print("true" if nxt else "false")
PY
)

if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    if [[ "$state" == "true" ]]; then
        hyprctl eval 'hl.config({ general = { gaps_in = 0, gaps_out = 0, border_size = 1 }, decoration = { rounding = 0, shadow = { enabled = false } } })' >/dev/null 2>&1 || true
    else
        hyprctl eval 'hl.config({ general = { gaps_in = 4, gaps_out = 4, border_size = 2 }, decoration = { rounding = 6, shadow = { enabled = true } } })' >/dev/null 2>&1 || true
    fi
fi

if [[ "$action" != "restore" ]]; then
    if [[ "$state" == "true" ]]; then
        notify-send -a "Hyprland" -t 1800 "$(qs_tr "Márgenes de Ventana" "Window Padding")" "$(qs_tr "Desactivado (Acoplamiento al borde)" "Disabled (Flush Tiling)")" 2>/dev/null || true
    else
        notify-send -a "Hyprland" -t 1800 "$(qs_tr "Márgenes de Ventana" "Window Padding")" "$(qs_tr "Activado (Espacios estándar)" "Enabled (Standard Gaps)")" 2>/dev/null || true
    fi
fi
