#!/usr/bin/env bash
set -euo pipefail

CHIME_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell/agy_chime.wav"
source "$(dirname "${BASH_SOURCE[0]}")/lang_helper.sh"

# Read hook payload from stdin
payload="$(cat || true)"

parsed="$(printf '%s' "$payload" | python3 -c '
import json, os, sys

try:
    data = json.loads(sys.stdin.read() or "{}")
except Exception:
    data = {}

reason = str(data.get("terminationReason") or "NO_TOOL_CALL")
ws_list = data.get("workspacePaths") or []
cwd = data.get("cwd") or (ws_list[0] if ws_list else "")
project = os.path.basename(cwd.rstrip("/")) if cwd else "Antigravity"
last_input = " ".join(str(data.get("lastUserInput") or "").split())
if len(last_input) > 70:
    last_input = last_input[:67] + "..."

print(reason)
print(project)
print(last_input)
' 2>/dev/null || printf 'NO_TOOL_CALL\nAntigravity\n')"

reason="$(printf '%s\n' "$parsed" | sed -n '1p')"
project="$(printf '%s\n' "$parsed" | sed -n '2p')"
summary="$(printf '%s\n' "$parsed" | sed -n '3p')"

if [[ "$reason" != "USER_CANCELED" ]]; then
    # Synthesize a gentle 180ms dual-tone chime once into user cache
    if [[ ! -f "$CHIME_FILE" ]]; then
        mkdir -p "$(dirname "$CHIME_FILE")"
        python3 - "$CHIME_FILE" <<'PY' 2>/dev/null || true
import math, struct, sys, wave

out = sys.argv[1]
sr = 44100
dur = 0.22
n = int(sr * dur)
with wave.open(out, "w") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(sr)
    frames = bytearray()
    for i in range(n):
        t = i / sr
        env = min(1.0, t / 0.012) * math.exp(-t * 14.0)
        freq = 587.33 if t < 0.085 else 880.0
        val = 0.28 * env * math.sin(2.0 * math.pi * freq * t)
        frames += struct.pack("<h", int(max(-1.0, min(1.0, val)) * 32767))
    w.writeframes(bytes(frames))
PY
    fi

    urgency="normal"
    title="Antigravity ($project)"
    body="$(qs_tr "Tarea completada" "Task completed")"

    case "$reason" in
        ERROR)
            urgency="critical"
            body="$(qs_tr "Ejecución detenida por error" "Stopped due to error")"
            ;;
        MAX_INVOCATIONS|MAX_FORCED_INVOCATIONS|MAX_TOKEN_BUDGET_EXCEEDED)
            urgency="normal"
            body="$(qs_tr "Límite alcanzado" "Limit reached") ($reason)"
            ;;
        *)
            if [[ -n "$summary" ]]; then
                body="$(qs_tr "Listo: " "Ready: ")$summary"
            fi
            ;;
    esac

    if command -v notify-send >/dev/null 2>&1; then
        notify-send -a "Antigravity" -u "$urgency" -t 5000 "$title" "$body" >/dev/null 2>&1 </dev/null &
    fi

    if [[ -f "$CHIME_FILE" ]]; then
        if command -v pw-play >/dev/null 2>&1; then
            pw-play --volume 0.45 "$CHIME_FILE" >/dev/null 2>&1 </dev/null &
        elif command -v paplay >/dev/null 2>&1; then
            paplay "$CHIME_FILE" >/dev/null 2>&1 </dev/null &
        fi
    fi
fi

# Return valid Stop hook JSON allowing the agent to stop cleanly
printf '{"decision":"stop"}\n'
