#!/usr/bin/env bash
set -euo pipefail

if ! hyprctl clients -j 2>/dev/null | jq -e '.[] | select(.class == "scratchpad-term")' >/dev/null 2>&1; then
    hyprctl dispatch 'hl.dsp.exec_cmd("kitty --class scratchpad-term -o remember_window_size=no -o initial_window_width=124c -o initial_window_height=29c")' >/dev/null 2>&1 || true
    sleep 0.25
fi

hyprctl dispatch 'hl.dsp.workspace.toggle_special("scratchpad")' >/dev/null 2>&1 || true
