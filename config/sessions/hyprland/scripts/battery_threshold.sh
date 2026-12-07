#!/usr/bin/env bash
set -euo pipefail

START_FILE="/sys/class/power_supply/BAT0/charge_control_start_threshold"
END_FILE="/sys/class/power_supply/BAT0/charge_control_end_threshold"
source "$(dirname "${BASH_SOURCE[0]}")/lang_helper.sh"

if [[ ! -r "$END_FILE" ]]; then
    echo "unsupported"
    exit 0
fi

write_sysfs() {
    local file="$1"
    local val="$2"
    if [[ -w "$file" ]]; then
        printf '%s\n' "$val" > "$file"
    else
        printf '%s\n' "$val" | sudo tee "$file" >/dev/null
    fi
}

get_end() {
    cat "$END_FILE" 2>/dev/null || echo "100"
}

apply_thresholds() {
    local target_end="$1"
    local target_start="$2"
    local cur_end
    cur_end="$(get_end)"

    # Kernel requires start < end at every intermediate write
    if (( target_end < cur_end )); then
        [[ -e "$START_FILE" ]] && write_sysfs "$START_FILE" "$target_start"
        write_sysfs "$END_FILE" "$target_end"
    else
        write_sysfs "$END_FILE" "$target_end"
        [[ -e "$START_FILE" ]] && write_sysfs "$START_FILE" "$target_start"
    fi
}

cmd="${1:-get}"
case "$cmd" in
    get)
        get_end
        ;;
    set)
        mode="${2:-80}"
        if [[ "$mode" == "80" ]]; then
            apply_thresholds 80 75
            notify-send -a "Battery Care" -t 2200 "$(qs_tr "Cuidado de Batería: 80%" "Battery Care: 80%")" "$(qs_tr "Modo cuidado activo (75% - 80%)" "Care mode active (75% - 80%)")" 2>/dev/null || true
        else
            apply_thresholds 100 95
            notify-send -a "Battery Care" -t 2200 "$(qs_tr "Cuidado de Batería: 100%" "Battery Care: 100%")" "$(qs_tr "Modo viaje activo (carga completa)" "Travel mode active (full charge)")" 2>/dev/null || true
        fi
        ;;
    toggle)
        cur="$(get_end)"
        if (( cur <= 85 )); then
            "$0" set 100
        else
            "$0" set 80
        fi
        ;;
    *)
        echo "Usage: $0 {get|set <80|100>|toggle}" >&2
        exit 2
        ;;
esac
