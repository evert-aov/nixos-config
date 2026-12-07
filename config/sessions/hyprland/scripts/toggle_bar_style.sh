#!/usr/bin/env bash
set -euo pipefail

SETTINGS_FILE="$HOME/.config/hypr/settings.json"
mkdir -p "$(dirname "$SETTINGS_FILE")"
source "$(dirname "${BASH_SOURCE[0]}")/lang_helper.sh"

next_style=$(python3 - "$SETTINGS_FILE" <<'PY'
import json, os, sys

path = sys.argv[1]
data = {}
if os.path.isfile(path):
    try:
        with open(path, "r", encoding="utf-8") as f:
            loaded = json.load(f)
            if isinstance(loaded, dict):
                data = loaded
    except Exception:
        pass

order = ["tbate", "slim", "islands"]
current = data.get("barStyle", "tbate")
if current not in order:
    current = "tbate"
nxt = order[(order.index(current) + 1) % len(order)]
data["barStyle"] = nxt

tmp = path + ".tmp"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
os.replace(tmp, path)
print(nxt)
PY
)

case "$next_style" in
    tbate)   label="TBATE Aether Core" ;;
    slim)    label="$(qs_tr "Cristal Slim" "Slim Glass")" ;;
    islands) label="$(qs_tr "Islas Clásicas" "Classic Islands")" ;;
    *)       label="$next_style" ;;
esac
notify-send -a "Quickshell" -t 2000 "$(qs_tr "Estilo de Barra" "Shell Style")" "$(qs_tr "Cambiado a " "Switched to ")$label" 2>/dev/null || true
