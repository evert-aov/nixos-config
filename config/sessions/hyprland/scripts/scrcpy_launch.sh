#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/lang_helper.sh"

if pgrep -x scrcpy >/dev/null 2>&1; then
    notify-send -a "Android" -t 1800 "$(qs_tr "scrcpy ya activo" "scrcpy already running")" "$(qs_tr "Ya tienes una ventana de teléfono abierta." "A phone window is already open.")" 2>/dev/null || true
    exit 0
fi

devices="$(adb devices 2>/dev/null | awk 'NR>1 && $2=="device" {print $1}')"
if [[ -z "$devices" ]]; then
    notify-send -a "Android" -u low -t 3000 "$(qs_tr "Sin dispositivo ADB" "No ADB device")" "$(qs_tr "Conecta tu teléfono por USB o adb connect primero." "Connect your phone over USB or adb connect first.")" 2>/dev/null || true
    exit 0
fi

notify-send -a "Android" -t 1800 "$(qs_tr "Iniciando scrcpy" "Starting scrcpy")" "$(qs_tr "Abriendo pantalla del teléfono..." "Opening phone screen...")" 2>/dev/null || true
exec scrcpy --window-title="Android Phone" --stay-awake --turn-screen-off --max-size=1280
