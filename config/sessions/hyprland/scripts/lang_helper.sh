# Shared UI language helper for Hyprland/Quickshell custom scripts
qs_get_ui_lang() {
    local settings="$HOME/.config/hypr/settings.json"
    local cache="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell/sylvie_lang"
    local lang=""
    if [[ -f "$settings" ]] && command -v jq >/dev/null 2>&1; then
        lang="$(jq -r '.uiLanguage // empty' "$settings" 2>/dev/null || true)"
    fi
    if [[ "$lang" != "es" && "$lang" != "en" && -f "$cache" ]]; then
        lang="$(tr -d '[:space:]' < "$cache" 2>/dev/null || true)"
    fi
    if [[ "$lang" == "en" ]]; then
        echo "en"
    else
        echo "es"
    fi
}

qs_tr() {
    local es_msg="$1"
    local en_msg="$2"
    if [[ "$(qs_get_ui_lang)" == "en" ]]; then
        printf '%s' "$en_msg"
    else
        printf '%s' "$es_msg"
    fi
}
