#!/usr/bin/env bash
mkdir -p "$HOME/.config/cava"
cat "$HOME/.config/cava/config_base" "$HOME/.config/cava/colors" > "$HOME/.config/cava/config" 2>/dev/null || true
exec /usr/bin/cava "$@"
