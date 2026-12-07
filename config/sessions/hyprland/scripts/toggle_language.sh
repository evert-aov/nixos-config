#!/usr/bin/env bash
set -euo pipefail

SETTINGS_FILE="$HOME/.config/hypr/settings.json"
SYLVIE_LANG_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell/sylvie_lang"
mkdir -p "$(dirname "$SETTINGS_FILE")" "$(dirname "$SYLVIE_LANG_FILE")"

action="${1:-get}"
target="${2:-}"

read_lang() {
    python3 - "$SETTINGS_FILE" "$SYLVIE_LANG_FILE" <<'PY'
import json, os, sys
settings_path, cache_path = sys.argv[1], sys.argv[2]
lang = ""
if os.path.isfile(settings_path):
    try:
        with open(settings_path, "r", encoding="utf-8") as f:
            data = json.load(f)
            if isinstance(data, dict):
                val = data.get("uiLanguage")
                if val in ("es", "en"):
                    lang = val
    except Exception:
        pass
if not lang and os.path.isfile(cache_path):
    try:
        with open(cache_path, "r", encoding="utf-8") as f:
            val = f.read().strip()
            if val in ("es", "en"):
                lang = val
    except Exception:
        pass
print(lang if lang in ("es", "en") else "es")
PY
}

write_lang() {
    local new_lang="$1"
    if [[ "$new_lang" != "es" && "$new_lang" != "en" ]]; then
        echo "Invalid language: $new_lang (expected es|en)" >&2
        exit 2
    fi
    python3 - "$SETTINGS_FILE" "$new_lang" <<'PY'
import json, os, sys
path, lang = sys.argv[1], sys.argv[2]
data = {}
if os.path.isfile(path):
    try:
        with open(path, "r", encoding="utf-8") as f:
            loaded = json.load(f)
            if isinstance(loaded, dict):
                data = loaded
    except Exception:
        pass
data["uiLanguage"] = lang
tmp = path + ".tmp"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
os.replace(tmp, path)
PY
    printf '%s\n' "$new_lang" > "$SYLVIE_LANG_FILE"
}

case "$action" in
    get)
        read_lang
        ;;
    set)
        write_lang "${target:-es}"
        if [[ "${target:-es}" == "es" ]]; then
            notify-send -a "Quickshell" -t 1800 "Idioma de Personalización" "Cambiado a Español" 2>/dev/null || true
        else
            notify-send -a "Quickshell" -t 1800 "Customization Language" "Switched to English" 2>/dev/null || true
        fi
        ;;
    toggle)
        cur="$(read_lang)"
        if [[ "$cur" == "es" ]]; then
            "$0" set en
        else
            "$0" set es
        fi
        ;;
    *)
        echo "Usage: $0 {get|set <es|en>|toggle}" >&2
        exit 2
        ;;
esac
