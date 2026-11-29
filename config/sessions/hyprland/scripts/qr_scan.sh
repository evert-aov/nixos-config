#!/usr/bin/env bash
set -euo pipefail

region="$(slurp 2>/dev/null || true)"
[[ -z "$region" ]] && exit 0

tmp_img="$(mktemp --suffix=.png)"
trap 'rm -f "$tmp_img"' EXIT

grim -g "$region" "$tmp_img"
decoded="$(zbarimg --quiet --raw "$tmp_img" 2>/dev/null | head -n1 || true)"

if [[ -n "$decoded" ]]; then
    printf '%s' "$decoded" | wl-copy
    preview="$(printf '%s' "$decoded" | cut -c1-90)"
    notify-send -a "QR Scanner" -t 3500 "QR copiado al portapapeles" "$preview" 2>/dev/null || true
else
    notify-send -a "QR Scanner" -u low -t 2500 "QR no detectado" "No se encontro un codigo QR valido en la seleccion." 2>/dev/null || true
fi
