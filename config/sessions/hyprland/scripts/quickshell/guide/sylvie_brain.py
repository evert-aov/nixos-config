#!/usr/bin/env python3
"""Live system knowledge collector for TBATE Assistant (Sylvie / Seris / Tessia, Bilingual ES/EN)."""
import glob
import json
import os
import platform
import random
import subprocess


def read_text(path, default=""):
    try:
        with open(path, "r", encoding="utf-8") as f:
            return f.read().strip()
    except OSError:
        return default


def cmd_out(cmd, default=""):
    try:
        return subprocess.check_output(cmd, text=True, stderr=subprocess.DEVNULL).strip()
    except Exception:
        return default


def svc_active(name, user=False):
    args = ["systemctl"] + (["--user"] if user else []) + ["is-active", name]
    return cmd_out(args, "inactive") == "active"


CHARACTER_META = {
    "sylvie": {
        "character": "sylvie",
        "name": "SYLVIE LEYWIN",
        "titleEs": "Vínculo · Guía de Éter",
        "titleEn": "Bond · Aether Guide",
        "clanEs": "Clan Indrath · Aevum",
        "clanEn": "Indrath Clan · Aevum",
    },
    "seris": {
        "character": "seris",
        "name": "SERIS VRITRA",
        "titleEs": "Guadaña · Estratega del Éter",
        "titleEn": "Scythe · Aether Strategist",
        "clanEs": "Dominio Vritra · Alacrya",
        "clanEn": "Vritra Domain · Alacrya",
    },
    "tessia": {
        "character": "tessia",
        "name": "TESSIA ERALITH",
        "titleEs": "Princesa · Guía de Dicathen",
        "titleEn": "Princess · Dicathen Guide",
        "clanEs": "Reino de Elenoir · Dicathen",
        "clanEn": "Kingdom of Elenoir · Dicathen",
    },
}


def collect_portraits(home):
    buckets = {"sylvie": [], "seris": [], "tessia": []}
    exts = (".png", ".jpg", ".jpeg", ".webp")

    fastfetch_dir = os.path.join(home, "Pictures", "fastfetch")
    if os.path.isdir(fastfetch_dir):
        for entry in sorted(os.listdir(fastfetch_dir)):
            low = entry.lower()
            if not low.endswith(exts):
                continue
            full = os.path.join(fastfetch_dir, entry)
            if not os.path.isfile(full):
                continue
            if "sylvie" in low:
                buckets["sylvie"].append(full)
            elif "seris" in low or "eris" in low:
                buckets["seris"].append(full)
            elif "tessia" in low:
                buckets["tessia"].append(full)

    all_portraits = []
    for char_key, paths in buckets.items():
        meta = CHARACTER_META[char_key]
        for p in paths:
            item = dict(meta)
            item["path"] = "file://" + p
            all_portraits.append(item)

    non_empty = [k for k, v in buckets.items() if v]
    if non_empty:
        chosen_char = random.choice(non_empty)
        active = dict(CHARACTER_META[chosen_char])
        active["path"] = "file://" + random.choice(buckets[chosen_char])
    else:
        active = dict(CHARACTER_META["sylvie"])
        active["path"] = ""

    return all_portraits, active


def get_system_snapshot():
    home = os.path.expanduser("~")
    settings = {}
    try:
        with open(os.path.join(home, ".config/hypr/settings.json"), "r", encoding="utf-8") as f:
            loaded = json.load(f)
            if isinstance(loaded, dict):
                settings = loaded
    except Exception:
        pass

    gen = "unknown"
    try:
        link = os.readlink("/nix/var/nix/profiles/system")
        gen = link.replace("system-", "").replace("-link", "")
    except OSError:
        pass

    bat_cap = read_text("/sys/class/power_supply/BAT0/capacity", "?")
    bat_stat = read_text("/sys/class/power_supply/BAT0/status", "Unknown")
    bat_end = read_text("/sys/class/power_supply/BAT0/charge_control_end_threshold", "100")
    power_prof = cmd_out(["powerprofilesctl", "get"], "balanced")
    tone = read_text(os.path.join(home, ".cache/quickshell/display_tone"), "normal")
    theme_mode = read_text(os.path.join(home, ".cache/quickshell/theme-mode"), "dark")
    lang = settings.get("uiLanguage", "")
    if lang not in ("es", "en"):
        lang = read_text(os.path.join(home, ".cache/quickshell/sylvie_lang"), "es")
    if lang not in ("es", "en"):
        lang = "es"

    services = [
        {"name": "PostgreSQL", "active": svc_active("postgresql.service")},
        {"name": "MongoDB", "active": svc_active("mongodb.service")},
        {"name": "Docker", "active": svc_active("docker.service")},
        {"name": "Libvirt", "active": svc_active("libvirtd.service")},
        {"name": "KDE Connect", "active": svc_active("kdeconnect.service", user=True)},
        {"name": "SwayOSD", "active": svc_active("swayosd.service", user=True)},
        {"name": "DB Backup Timer", "active": svc_active("database-backup.timer")},
    ]

    portraits, active_portrait = collect_portraits(home)

    return {
        "lang": lang,
        "generation": gen,
        "kernel": platform.release(),
        "hostname": platform.node(),
        "barStyle": settings.get("barStyle", "tbate"),
        "noGaps": bool(settings.get("noGaps", False)),
        "zenMode": bool(settings.get("zenMode", False)),
        "themeMode": theme_mode,
        "displayTone": tone,
        "powerProfile": power_prof,
        "batCapacity": bat_cap,
        "batStatus": bat_stat,
        "batThreshold": bat_end,
        "services": services,
        "portraits": portraits,
        "activePortrait": active_portrait,
    }


if __name__ == "__main__":
    print(json.dumps(get_system_snapshot()))
