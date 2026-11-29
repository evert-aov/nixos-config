#!/usr/bin/env bash
set -euo pipefail

region="$(slurp 2>/dev/null || true)"
[[ -z "$region" ]] && exit 0

tmp_img="$(mktemp --suffix=.png)"
trap 'rm -f "$tmp_img"' EXIT

grim -g "$region" "$tmp_img"

# Upscale slightly for crisp OCR on small UI fonts
text="$(tesseract "$tmp_img" stdout -l spa+eng --psm 6 2>/dev/null | sed 's/[[:space:]]*$//' | sed '/^$/N;/^\n$/D' || true)"

if [[ -n "$text" ]]; then
    printf '%s' "$text" | wl-copy
    preview="$(printf '%s' "$text" | tr '\n' ' ' | cut -c1-90)"
    notify-send -a "OCR" -t 3000 "Texto copiado al portapapeles" "$preview" 2>/dev/null || true
else
    notify-send -a "OCR" -u low -t 2500 "OCR sin resultado" "No se detecto texto legible en la seleccion." 2>/dev/null || true
fi
