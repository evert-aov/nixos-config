#!/usr/bin/env bash
set -euo pipefail

profile=$1
outputs=$2
cache=$3
case "$profile" in armor|convergence) ;; *) exit 2 ;; esac
[[ -n "$outputs" && "$outputs" != none ]]
config="$HOME/.config/hypr"
image="$config/tbate/$profile.jpg"
[[ -r "$image" ]]
mkdir -p "$cache"
exec 9>"$cache/atmosphere.lock"
flock 9
args=()
if [[ "$outputs" != all ]]; then args=(-o "$outputs"); fi
awww img "${args[@]}" "$image" --transition-type fade --transition-duration 1
pkill -x mpvpaper || true
cp "$image" "$cache/current_wallpaper.png"
tmp=$(mktemp "$config/.tbate-atmosphere.XXXXXX")
trap 'rm -f "$tmp"' EXIT
printf '{"name":"%s"}\n' "$profile" > "$tmp"
mv -f "$tmp" "$config/tbate-atmosphere.json"
script_dir=$(dirname "$0")
FORCE_MODE=dark bash "$script_dir/apply_palette.sh" "$image"
bash "$script_dir/matugen_reload.sh"
