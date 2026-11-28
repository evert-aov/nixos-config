-- ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
--  ◈ AUTOSTART
-- ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
hl.on("hyprland.start", function()
  hl.exec_cmd("bash ~/.config/hypr/scripts/quickshell/wallpaper/sync_theme_mode.sh")
  -- Matar procesos residuales de Wine de sesiones anteriores (evita que ArcMap reaparezca)
  hl.exec_cmd("wineserver -k")

  -- Daemons y herramientas de portapapeles/multimedia
  hl.exec_cmd("awww-daemon")
  hl.exec_cmd("bash ~/.config/hypr/scripts/display_tone.sh restore")
  -- Home Manager gestiona hypridle mediante el servicio de usuario.
  hl.exec_cmd("playerctld")
  hl.exec_cmd("wl-paste --type text --watch cliphist store")
  hl.exec_cmd("wl-paste --type image --watch cliphist store")

  -- Servicios de usuario y scripts locales de escucha
  -- EasyEffects ya lo gestiona el servicio de Home Manager.
  hl.exec_cmd("~/.config/hypr/scripts/volume_listener.sh")

  -- Configuración de apariencia de GNOME / GTK (Cursores)
  hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-theme 'ArcMidnight-Cursors'")
  hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-size 24")

  -- Interfaces y daemons personalizados
  hl.exec_cmd("quickshell -p ~/.config/hypr/scripts/quickshell/Shell.qml")
  hl.exec_cmd("python3 ~/.config/hypr/scripts/quickshell/focustime/focus_daemon.py")
end)
