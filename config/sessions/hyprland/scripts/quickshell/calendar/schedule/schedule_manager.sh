#!/usr/bin/env bash
set -euo pipefail

scripts=$(dirname "${BASH_SOURCE[0]}")
source "$scripts/../../../caching.sh"
qs_ensure_cache schedule

profile=${QS_SCHEDULE_PROFILE:-"$HOME/.mozilla/firefox/schedule.special"}
url='https://all.studieplus.dk/skema/?id=id_menu_skema'
cache="$QS_CACHE_SCHEDULE/schedule.json"

if [[ ${1:-} == --connect ]]; then
    mkdir -p -- "$profile"
    exec 8>"$QS_RUN_SCHEDULE/login.lock"
    flock -n 8 || exit 0
    exec 9>"$QS_RUN_SCHEDULE/update.lock"
    flock 9
    firefox --no-remote --profile "$profile" "$url"
    flock -u 9
    flock -u 8
    exec bash "$0" --refresh
fi

exec 8>"$QS_RUN_SCHEDULE/login.lock"
if [[ ! -d "$profile" ]] || ! flock -sn 8; then
    printf '{"status":"signin","header":"Horario sin vincular","lessons":[],"link":""}\n'
    exit 0
fi

flock -u 8

# Only one calendar instance refreshes the cache at a time.
exec 9>"$QS_RUN_SCHEDULE/update.lock"
flock 9
if [[ -s "$cache" ]] && jq -e '(.lessons | type) == "array" and .header != "Error"' "$cache" >/dev/null; then
    jq -c . "$cache"
    if [[ ${1:-} != --refresh ]] && (( $(date +%s) - $(stat -c %Y "$cache") < 600 )); then
        exit 0
    fi
fi

if ! timeout 180 nix-shell "$scripts/shell.nix" --run "python3 '$scripts/get_schedule.py'" >&2; then
    printf '{"status":"unavailable","header":"Horario no disponible","lessons":[],"link":""}\n'
    exit 0
fi
jq -c . "$cache"
