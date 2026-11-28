#!/usr/bin/env python3
import json
import os
import sys


def icon_for_file(name: str, is_dir: bool) -> str:
    if is_dir:
        return "󰉋"
    ext = os.path.splitext(name)[1].lower()
    if ext in (".png", ".jpg", ".jpeg", ".webp", ".gif", ".svg"):
        return "󰈟"
    if ext in (".mp4", ".mkv", ".webm", ".mov", ".avi"):
        return "󰕧"
    if ext in (".mp3", ".flac", ".wav", ".ogg", ".opus"):
        return "󰈣"
    if ext in (".pdf",):
        return "󰈦"
    if ext in (".zip", ".tar", ".gz", ".xz", ".7z", ".rar"):
        return "󰗄"
    if ext in (".nix", ".py", ".js", ".ts", ".lua", ".sh", ".qml", ".json", ".toml", ".rs", ".go", ".c", ".cpp", ".java"):
        return "󰈮"
    return "󰈙"


def list_directory(target: str, show_hidden: bool = False):
    home = os.path.expanduser("~")
    path = os.path.abspath(os.path.expanduser(target or home))
    if not os.path.isdir(path):
        path = home

    items = []

    # Action to open the current folder directly in file manager
    items.append({
        "name": "Open folder in Files",
        "path": path,
        "isDir": False,
        "action": "open_dir",
        "glyph": "󰏌",
    })

    parent = os.path.dirname(path)
    if parent and parent != path:
        items.append({
            "name": "..",
            "path": parent,
            "isDir": True,
            "action": "cd",
            "glyph": "󰁝",
        })

    dirs = []
    files = []
    try:
        with os.scandir(path) as it:
            for entry in it:
                name = entry.name
                if not show_hidden and name.startswith("."):
                    continue
                try:
                    is_dir = entry.is_dir()
                except OSError:
                    is_dir = False
                item = {
                    "name": name,
                    "path": entry.path,
                    "isDir": is_dir,
                    "action": "cd" if is_dir else "open_file",
                    "glyph": icon_for_file(name, is_dir),
                }
                if is_dir:
                    dirs.append(item)
                else:
                    files.append(item)
    except OSError:
        pass

    dirs.sort(key=lambda x: x["name"].lower())
    files.sort(key=lambda x: x["name"].lower())
    items.extend(dirs)
    items.extend(files)

    print(json.dumps({"cwd": path, "items": items}))


if __name__ == "__main__":
    target_dir = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~")
    show_hidden = len(sys.argv) > 2 and sys.argv[2] == "1"
    list_directory(target_dir, show_hidden)
