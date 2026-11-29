#!/usr/bin/env bash
set -euo pipefail

if pgrep -x scrcpy >/dev/null 2>&1; then
    notify-send -a "Android" -t 1800 "scrcpy ya activo" "Ya tienes una ventana de telefono abierta." 2>/dev/null || true
    exit 0
fi

devices="$(adb devices 2>/dev/null | awk 'NR>1 && $2=="device" {print $1}')"
if [[ -z "$devices" ]]; then
    notify-send -a "Android" -u low -t 3000 "Sin dispositivo ADB" "Conecta tu telefono por USB o adb connect primero." 2>/dev/null || true
    exit 0
fi

notify-send -a "Android" -t 1800 "Iniciando scrcpy" "Abriendo pantalla del telefono..." 2>/dev/null || true
exec scrcpy --window-title="Android Phone" --stay-awake --turn-screen-off --max-size=1280
