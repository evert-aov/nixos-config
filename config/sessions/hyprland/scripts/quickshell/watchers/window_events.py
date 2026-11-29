#!/usr/bin/env python3
"""Stream Hyprland openwindow/closewindow events with exact window geometries as JSON lines."""
import json
import os
import socket
import subprocess
import sys
import time


def query_clients():
    try:
        out = subprocess.check_output(["hyprctl", "clients", "-j"], text=True, stderr=subprocess.DEVNULL)
        clients = json.loads(out)
    except Exception:
        return {}
    result = {}
    for c in clients:
        addr = str(c.get("address", "")).lower().removeprefix("0x")
        at = c.get("at") or [0, 0]
        size = c.get("size") or [0, 0]
        mon = c.get("monitor", 0)
        if addr and size[0] > 20 and size[1] > 20:
            result[addr] = {
                "x": int(at[0]),
                "y": int(at[1]),
                "w": int(size[0]),
                "h": int(size[1]),
                "monId": int(mon) if isinstance(mon, int) else 0,
                "cls": str(c.get("class", "")),
            }
    return result


def query_monitors():
    try:
        out = subprocess.check_output(["hyprctl", "monitors", "-j"], text=True, stderr=subprocess.DEVNULL)
        mons = json.loads(out)
        return {int(m["id"]): {"name": m["name"], "x": int(m["x"]), "y": int(m["y"])} for m in mons}
    except Exception:
        return {}


def emit(event_name, info, monitors):
    mon = monitors.get(info.get("monId", 0), {"name": "", "x": 0, "y": 0})
    payload = {
        "event": event_name,
        "x": info["x"] - mon["x"],
        "y": info["y"] - mon["y"],
        "w": info["w"],
        "h": info["h"],
        "monitor": mon["name"],
    }
    sys.stdout.write(json.dumps(payload) + "\n")
    sys.stdout.flush()


def main():
    sig = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE", "")
    runtime = os.environ.get("XDG_RUNTIME_DIR", "")
    sock_path = os.path.join(runtime, "hypr", sig, ".socket2.sock")
    if not sig or not os.path.exists(sock_path):
        return

    cache = query_clients()
    monitors = query_monitors()
    last_refresh = time.monotonic()

    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
        s.connect(sock_path)
        buf = ""
        while True:
            chunk = s.recv(4096)
            if not chunk:
                break
            buf += chunk.decode("utf-8", errors="ignore")
            while "\n" in buf:
                line, buf = buf.split("\n", 1)
                if ">>" not in line:
                    continue
                ev, data = line.split(">>", 1)

                if ev == "openwindow":
                    addr = data.split(",", 1)[0].strip().lower().removeprefix("0x")
                    time.sleep(0.03)
                    cache = query_clients()
                    monitors = query_monitors()
                    info = cache.get(addr)
                    if info:
                        emit("open", info, monitors)

                elif ev == "closewindow":
                    addr = data.strip().lower().removeprefix("0x")
                    info = cache.pop(addr, None)
                    if info:
                        emit("close", info, monitors)

                elif ev in ("movewindow", "movewindowv2", "changefloatingmode", "fullscreen"):
                    now = time.monotonic()
                    if now - last_refresh > 0.25:
                        cache = query_clients()
                        monitors = query_monitors()
                        last_refresh = now


if __name__ == "__main__":
    main()
