#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/lang_helper.sh"

region="$(slurp 2>/dev/null || true)"
[[ -z "$region" ]] && exit 0

tmp_img="$(mktemp --suffix=.png)"
trap 'rm -f "$tmp_img"' EXIT

grim -g "$region" "$tmp_img"
decoded="$(zbarimg --quiet --raw "$tmp_img" 2>/dev/null | head -n1 || true)"

if [[ -n "$decoded" ]]; then
    printf '%s' "$decoded" | wl-copy
    preview="$(printf '%s' "$decoded" | cut -c1-90)"
    notify-send -a "QR Scanner" -t 3500 "$(qs_tr "QR copiado al portapapeles" "QR copied to clipboard")" "$preview" 2>/dev/null || true
else
    notify-send -a "QR Scanner" -u low -t 2500 "$(qs_tr "QR no detectado" "QR not detected")" "$(qs_tr "No se encontró un código QR válido en la selección." "No valid QR code found in selection.")" 2>/dev/null || true
fi
