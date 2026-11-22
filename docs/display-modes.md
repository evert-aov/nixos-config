# Display modes

**Super + P** alternates between mirrored and extended displays. **Super + M**
opens the existing monitor settings panel.

## Monitor settings (Super + M)

The `Scale` row changes the size of apps and text on the selected display:
100%, 125%, 150%, 175% or 200%. Select a value and press `Apply` (or `Apply All`).
Resolution and refresh rate are separate controls. Changes in the preview only
become display settings after applying them.

Use the display-name buttons above `Scale` (or click a monitor in the layout) to
select the output. In extended mode, the laptop can stay at 100% while an external
display uses 125%. The scale heading includes the selected connector name.

Hyprland requires integer logical dimensions: 1366×768 at 125% would produce
1092.8×614.4, so that combination is rejected. When selecting an incompatible
scale, the preview chooses the nearest compatible resolution advertised by that
monitor and shows a message before `Apply`. For example, 1280×720 at 125% produces
1024×576 logical pixels. This lowers the output resolution and can reduce image
sharpness. If no compatible mode is advertised, the preview keeps the old value
and explains why. Native 1366×768 at 100% remains available.

Mirroring shares the source image; an independent UI scale on the mirrored target
is not available. The scale control is disabled for that target and explains how
to switch to extended mode. Applying settings now preserves an existing mirror
relationship rather than silently converting it to an extended display.

The panel now uses `hyprctl eval` and the native Lua monitor API, then reads
the active monitor configuration back before reporting success. An unsupported
combination is reported as an error and the previous settings are restored.
Successful settings are saved in `~/.config/hypr/settings.json` and
`~/.config/hypr/monitors-generated.lua`. The latter is loaded by
`config/monitors.lua` at startup and on configuration reload. The panel no longer
restarts the wallpaper daemon when applying display changes.

Compilation was checked in Quickshell without a display. Simulated tests cover
applying and saving scale, preserving unrelated settings, and restoring the
previous scale without saving a rejected change. Physical display validation
requires the graphical session.

Connect an external monitor, then press Super + P to mirror the laptop screen.
Press it again to restore the extended layout, including positions, resolutions,
scales and rotations. Without a laptop panel, the first non-mirrored display is
the source. With several external displays, all mirror that source.

The shortcut operates on connected, enabled displays. With only one display it
shows a notification. If the set of displays changes while mirrored, it creates
an extended layout to the right instead of restoring a snapshot from different
hardware. Mirroring can change how workspaces are distributed between screens.

This is a session adjustment: it does not replace the saved monitor configuration
or change the default extended mode for a fresh session. The previous extended
layout is kept under `$XDG_RUNTIME_DIR/hypr-display-mode`, per Hyprland instance.

The script uses the [Hyprland Lua monitor API](https://wiki.hypr.land/configuring/core/monitors/)
through `hyprctl eval`. Home Manager installs it with the other Hyprland scripts.
Apply with `./deploy.sh` from the graphical session; it reloads the keybindings.

Logic was checked with simulated monitor data for mirror, restore, missing
snapshot and single-display cases. The tool environment cannot access the live
Hyprland socket; verify the physical displays from the graphical session.
