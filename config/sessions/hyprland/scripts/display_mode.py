#!/usr/bin/env python3
"""Toggle live Hyprland monitors between mirror and their previous layout."""

import fcntl
import json
import math
import os
from pathlib import Path
import subprocess
import sys


def hyprctl(*args):
    result = subprocess.run(["hyprctl", *args], check=True, capture_output=True, text=True)
    return result.stdout.strip()


def notify(message):
    subprocess.run(["notify-send", "Display mode", message, "-i", "video-display", "-t", "3000"],
                   check=False)


def mirrored(monitor):
    return monitor.get("mirrorOf") not in (None, "", "none", -1, "-1")


def rule(monitor):
    width, height = monitor["width"], monitor["height"]
    return {
        "output": monitor["name"],
        "mode": f"{width}x{height}@{monitor['refreshRate']:.6f}",
        "position": f"{monitor['x']}x{monitor['y']}",
        "scale": monitor["scale"],
        "transform": monitor.get("transform", 0),
        "mirror": "",
    }


def lua_string(value):
    # JSON escapes shared by Lua; monitor names/modes are normally ASCII.
    return json.dumps(value, ensure_ascii=False)


def apply(rules):
    statements = []
    for item in rules:
        fields = ", ".join(f"{key} = {lua_string(value)}" for key, value in item.items())
        statements.append("hl.monitor({ " + fields + " })")
    response = hyprctl("eval", "; ".join(statements))
    if response.lower() not in ("", "ok"):
        raise RuntimeError(response)


def identity(monitor):
    return [monitor["name"], monitor.get("description", ""), monitor.get("serial", "")]


def toggle(state):
    monitors = [m for m in json.loads(hyprctl("-j", "monitors", "all"))
                if not m.get("disabled", False) and m.get("width", 0) > 0]
    if len(monitors) < 2:
        notify("Connect another display to mirror or extend the desktop.")
        return
    primary = next((m for m in monitors if m["name"].startswith(("eDP-", "LVDS-", "DSI-"))
                    and not mirrored(m)), None)
    if primary is None:
        primary = next((m for m in monitors if not mirrored(m)), monitors[0])
    monitors = [primary, *(m for m in monitors if m is not primary)]
    identities = sorted(identity(m) for m in monitors)

    if not any(mirrored(m) for m in monitors):
        snapshot = {"monitors": identities, "rules": [rule(m) for m in monitors]}
        temporary = state.with_suffix(".tmp")
        temporary.write_text(json.dumps(snapshot))
        temporary.replace(state)
        rules = []
        for monitor in monitors[1:]:
            item = rule(monitor)
            item.update(mirror=primary["name"], position="auto")
            rules.append(item)
        try:
            apply(rules)
        except Exception:
            # Recover the extended layout if only part of the operation succeeded.
            apply(snapshot["rules"])
            raise
        notify("Mirrored displays — Super + P to extend.")
    else:
        snapshot = {}
        try:
            snapshot = json.loads(state.read_text())
        except (OSError, ValueError):
            pass
        if snapshot.get("monitors") == identities and snapshot.get("rules"):
            rules = snapshot["rules"]
        else:
            # No matching snapshot (e.g. monitors connected while already mirrored).
            # Place displays to the right, respecting scale and rotation.
            rules = []
            offset = 0
            for monitor in monitors:
                item = rule(monitor)
                item["position"] = f"{offset}x0"
                rules.append(item)
                width = monitor["height"] if monitor.get("transform", 0) % 2 else monitor["width"]
                offset += math.ceil(width / monitor["scale"])
        apply(rules)
        state.unlink(missing_ok=True)
        notify("Extended displays — Super + P to mirror.")


def main():
    runtime = Path(os.environ["XDG_RUNTIME_DIR"]) / "hypr-display-mode"
    runtime.mkdir(mode=0o700, exist_ok=True)
    # Each compositor session gets its own layout and lock.
    signature = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE", "session")
    signature = "".join(c for c in signature if c.isalnum() or c in "_-")
    with (runtime / f"{signature}.lock").open("w") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return
        toggle(runtime / f"{signature}.json")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, RuntimeError, subprocess.CalledProcessError) as error:
        print(f"Display mode: {error}", file=sys.stderr)
        notify("Could not change display mode. Check the connected displays with Super + M.")
        sys.exit(1)
