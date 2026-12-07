#!/usr/bin/env bash
set -euo pipefail

SETTINGS_FILE="$HOME/.config/hypr/settings.json"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell"
DND_FILE="$CACHE_DIR/dnd/state"
PREV_GAPS_FILE="$CACHE_DIR/zen_prev_nogaps"
source "$(dirname "${BASH_SOURCE[0]}")/lang_helper.sh"

mkdir -p "$(dirname "$SETTINGS_FILE")" "$(dirname "$DND_FILE")"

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

current = bool(data.get("zenMode", False))
if action == "toggle":
    nxt = not current
elif action == "on":
    nxt = True
elif action == "off":
    nxt = False
else:
    nxt = current

prev_nogaps = bool(data.get("noGaps", False))
data["zenMode"] = nxt

tmp = path + ".tmp"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
os.replace(tmp, path)

print(("true" if nxt else "false") + " " + ("true" if prev_nogaps else "false"))
PY
)

zen_state="$(awk '{print $1}' <<< "$state")"
prev_nogaps="$(awk '{print $2}' <<< "$state")"

if [[ "$zen_state" == "true" ]]; then
    printf '%s\n' "$prev_nogaps" > "$PREV_GAPS_FILE"
    printf '1\n' > "$DND_FILE"
    bash "$HOME/.config/hypr/scripts/toggle_gaps.sh" on >/dev/null 2>&1 || true
    bash "$HOME/.config/hypr/scripts/coffee.sh" --enable >/dev/null 2>&1 || true
    notify-send -a "Zen Mode" -t 2000 "$(qs_tr "Modo Zen Activado" "Zen Mode Enabled")" "$(qs_tr "Barra oculta, sin padding, DND y Café activos (Super+Shift+Z para salir)" "Bar hidden, flush layout, DND and Coffee active (Super+Shift+Z to exit)")" 2>/dev/null || true
else
    printf '0\n' > "$DND_FILE"
    restore_nogaps="false"
    [[ -f "$PREV_GAPS_FILE" ]] && restore_nogaps="$(cat "$PREV_GAPS_FILE" 2>/dev/null || echo false)"
    if [[ "$restore_nogaps" == "true" ]]; then
        bash "$HOME/.config/hypr/scripts/toggle_gaps.sh" on >/dev/null 2>&1 || true
    else
        bash "$HOME/.config/hypr/scripts/toggle_gaps.sh" off >/dev/null 2>&1 || true
    fi
    bash "$HOME/.config/hypr/scripts/coffee.sh" --disable >/dev/null 2>&1 || true
    notify-send -a "Zen Mode" -t 2000 "$(qs_tr "Modo Zen Desactivado" "Zen Mode Disabled")" "$(qs_tr "Escritorio restaurado." "Desktop restored.")" 2>/dev/null || true
fi
