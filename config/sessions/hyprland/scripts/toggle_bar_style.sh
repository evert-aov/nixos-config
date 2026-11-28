#!/usr/bin/env bash
set -euo pipefail

SETTINGS_FILE="$HOME/.config/hypr/settings.json"
mkdir -p "$(dirname "$SETTINGS_FILE")"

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

current = data.get("barStyle", "slim")
nxt = "islands" if current == "slim" else "slim"
data["barStyle"] = nxt

tmp = path + ".tmp"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
os.replace(tmp, path)
print(nxt)
PY
)

label="Slim Glass"
if [[ "$next_style" == "islands" ]]; then
    label="Classic Islands"
fi
notify-send -a "TopBar" -t 1800 "Bar Style" "Switched to $label" 2>/dev/null || true
