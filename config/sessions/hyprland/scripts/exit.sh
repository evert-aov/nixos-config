#!/usr/bin/env bash

systemctl --user stop graphical-session.target
systemctl --user stop graphical-session-pre.target

sleep 0.5

if command -v hyprshutdown >/dev/null 2>&1; then
    hyprshutdown
else
    hyprctl dispatch 'hl.dsp.exit()'
fi
