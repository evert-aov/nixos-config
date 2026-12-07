#!/usr/bin/env bash
set -euo pipefail

STATE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell"
STATE_FILE="$STATE_DIR/display_tone"
mkdir -p "$STATE_DIR"
source "$(dirname "${BASH_SOURCE[0]}")/lang_helper.sh"

ensure_daemon() {
    if ! pgrep -x hyprsunset >/dev/null 2>&1; then
        setsid -f hyprsunset >/dev/null 2>&1 || true
        sleep 0.35
    fi
}

get_mode() {
    if [[ -f "$STATE_FILE" ]]; then
        cat "$STATE_FILE"
    else
        echo "normal"
    fi
}

apply_mode() {
    local mode="$1"
    local notify="${2:-false}"
    ensure_daemon

    case "$mode" in
        normal)
            hyprctl hyprsunset identity >/dev/null 2>&1 || true
            label="Normal (6500K)"
            ;;
        cool)
            hyprctl hyprsunset temperature 7600 >/dev/null 2>&1 || true
            label="$(qs_tr "Enfoque Frío (7600K)" "Cool Focus (7600K)")"
            ;;
        read)
            hyprctl hyprsunset temperature 5000 >/dev/null 2>&1 || true
            label="$(qs_tr "Lectura (5000K)" "Reading (5000K)")"
            ;;
        night)
            hyprctl hyprsunset temperature 3800 >/dev/null 2>&1 || true
            label="$(qs_tr "Cuidado Nocturno (3800K)" "Night Eye Care (3800K)")"
            ;;
        *)
            exit 1
            ;;
    esac

    printf '%s\n' "$mode" > "$STATE_FILE"
    if [[ "$notify" == "true" ]]; then
        notify-send -a "Display Tone" -t 1800 "$(qs_tr "Tono de Pantalla" "Display Tone")" "$label" 2>/dev/null || true
    fi
}

case "${1:-get}" in
    get)
        get_mode
        ;;
    set)
        apply_mode "${2:-normal}" "${3:-false}"
        ;;
    restore)
        apply_mode "$(get_mode)" "false"
        ;;
    cycle)
        case "$(get_mode)" in
            normal) apply_mode "cool" "true" ;;
            cool)   apply_mode "read" "true" ;;
            read)   apply_mode "night" "true" ;;
            *)      apply_mode "normal" "true" ;;
        esac
        ;;
    *)
        echo "Usage: $0 {get|set <normal|cool|read|night>|cycle|restore}" >&2
        exit 2
        ;;
esac
