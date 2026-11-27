{ config, pkgs, lib, ... }:

let
  inherit (lib.hm.gvariant) mkTuple;

  gnomeExtensions = with pkgs.gnomeExtensions; [
    user-themes
    just-perfection
    blur-my-shell
    space-bar
    forge
    appindicator
    clipboard-indicator
    rounded-window-corners-reborn
  ];

  # Helper para recargar el tema Matugen de GNOME Shell y sincronizar el wallpaper
  gnomeMatugenSync = pkgs.writeShellApplication {
    name = "gnome-matugen-sync";
    runtimeInputs = [ pkgs.glib pkgs.dconf pkgs.coreutils ];
    text = ''
      set -euo pipefail
      export XDG_DATA_DIRS="${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}:''${XDG_DATA_DIRS:-}"

      # Si se pasa una imagen como argumento, actualizar wallpaper + paleta Matugen
      if [[ $# -ge 1 && -f "$1" ]]; then
        img="$(realpath "$1")"
        bash "$HOME/.config/hypr/scripts/quickshell/wallpaper/apply_palette.sh" "$img"
        gsettings set org.gnome.desktop.background picture-uri "file://$img" || true
        gsettings set org.gnome.desktop.background picture-uri-dark "file://$img" || true
      fi

      # Recargar el tema de GNOME Shell (User Themes) para reflejar el nuevo matugen CSS
      if [[ -f "$HOME/.local/share/themes/Matugen/gnome-shell/gnome-shell.css" ]]; then
        dconf reset /org/gnome/shell/extensions/user-theme/name || true
        sleep 0.15
        dconf write /org/gnome/shell/extensions/user-theme/name "'Matugen'" || true
      fi
    '';
  };
in
{
  home.packages = gnomeExtensions ++ [
    pkgs.gnome-tweaks
    gnomeMatugenSync
  ];

  # Sincronizar el wallpaper actual de Hyprland/Quickshell con GNOME al iniciar
  dconf.settings = {
    # ── Extensiones activas ──
    "org/gnome/shell" = {
      disable-user-extensions = false;
      disable-extension-version-validation = true;
      enabled-extensions = map (ext: ext.extensionUuid) gnomeExtensions;
      favorite-apps = [
        "firefox.desktop"
        "kitty.desktop"
        "org.gnome.Nautilus.desktop"
        "dev.zed.Zed.desktop"
      ];
    };

    # ── Tema dinámico Matugen en GNOME Shell ──
    "org/gnome/shell/extensions/user-theme" = {
      name = "Matugen";
    };

    # ── Just Perfection: quitar dock gigante y hacer GNOME minimalista ──
    "org/gnome/shell/extensions/just-perfection" = {
      dash = false;
      activities-button = false;
      panel-size = 30;
      animation = 3;
      startup-status = 0;
      window-demands-attention-focus = true;
      workspace-switcher-size = 10;
      workspaces-in-app-grid = false;
      ripple-box = false;
    };

    # ── Blur my Shell: efecto frosted glass estilo Hyprland/Quickshell ──
    "org/gnome/shell/extensions/blur-my-shell" = {
      brightness = 0.75;
      sigma = 24;
    };
    "org/gnome/shell/extensions/blur-my-shell/panel" = {
      blur = true;
      sigma = 24;
      brightness = 0.78;
      override-background = true;
      override-background-dynamically = true;
    };
    "org/gnome/shell/extensions/blur-my-shell/overview" = {
      blur = true;
      sigma = 30;
      brightness = 0.6;
    };
    "org/gnome/shell/extensions/blur-my-shell/appfolder" = {
      blur = true;
      sigma = 24;
    };

    # ── Space Bar: workspaces numerados 1..8 en la esquina superior izquierda ──
    "org/gnome/shell/extensions/space-bar/behavior" = {
      indicator-style = "workspaces-bar";
      smart-workspace-names = false;
      toggle-overview = false;
      always-show-numbers = true;
      show-empty-workspaces = false;
    };
    "org/gnome/shell/extensions/space-bar/appearance" = {
      workspaces-bar-padding = 4;
      workspace-margin = 2;
      active-workspace-border-radius = 8;
      inactive-workspace-border-radius = 8;
    };
    "org/gnome/shell/extensions/space-bar/shortcuts" = {
      enable-activate-workspace-shortcuts = true;
      enable-move-to-workspace-shortcuts = true;
    };

    # ── Forge: auto-tiling con gaps y borde de foco estilo Hyprland ──
    "org/gnome/shell/extensions/forge" = {
      tiling-mode-enabled = true;
      auto-split-enabled = true;
      window-gap-size = 6;
      window-gap-size-increment = 2;
      window-gap-hidden-on-single = false;
      focus-border-toggle = true;
      focus-border-size = 2;
      dnd-center-layout = "stacked";
    };

    # ── Atajos de Forge adaptados a Hyprland (libera Super+Return, Super+C, Super+L) ──
    "org/gnome/shell/extensions/forge/keybindings" = {
      window-swap-last-active = [ ];
      window-toggle-float = [ "<Super><Shift>f" ];
      window-toggle-always-float = [ ];
      window-focus-left = [ "<Super>Left" ];
      window-focus-right = [ "<Super>Right" ];
      window-focus-up = [ "<Super>Up" ];
      window-focus-down = [ "<Super>Down" ];
      window-swap-left = [ "<Ctrl><Super>Left" ];
      window-swap-right = [ "<Ctrl><Super>Right" ];
      window-swap-up = [ "<Ctrl><Super>Up" ];
      window-swap-down = [ "<Ctrl><Super>Down" ];
      window-move-left = [ "<Shift><Super>Left" ];
      window-move-right = [ "<Shift><Super>Right" ];
      window-move-up = [ "<Shift><Super>Up" ];
      window-move-down = [ "<Shift><Super>Down" ];
    };

    # ── Clipboard Indicator (atajo Super+Shift+C igual que Hyprland) ──
    "org/gnome/shell/extensions/clipboard-indicator" = {
      toggle-menu = [ "<Super><Shift>c" ];
      history-size = 50;
      strip-text = true;
    };

    # ── Esquinas redondeadas en todas las ventanas ──
    "org/gnome/shell/extensions/rounded-window-corners-reborn" = {
      skip-libadwaita-app = false;
      skip-libhandy-app = false;
    };

    # ── Mutter & Workspaces fijos (8 espacios como Hyprland) ──
    "org/gnome/mutter" = {
      dynamic-workspaces = false;
      edge-tiling = true;
      center-new-windows = true;
      attach-modal-dialogs = true;
    };

    "org/gnome/desktop/wm/preferences" = {
      num-workspaces = 8;
      button-layout = "appmenu:close";
      action-middle-click-titlebar = "minimize";
    };

    # ── Interfaz y tipografía ──
    "org/gnome/desktop/interface" = {
      font-name = "Noto Sans 10";
      document-font-name = "Noto Sans 10";
      monospace-font-name = "JetBrainsMono Nerd Font 10";
      clock-format = "24h";
      clock-show-weekday = true;
      show-battery-percentage = true;
      enable-hot-corners = false;
    };

    # ── Atajos de ventana y workspaces idénticos a Hyprland ──
    "org/gnome/desktop/wm/keybindings" = {
      close = [ "<Super>q" "<Alt>F4" ];
      toggle-fullscreen = [ "<Super>F11" ];
      switch-windows = [ "<Super>Tab" "<Alt>Tab" ];
      switch-windows-backward = [ "<Super><Shift>Tab" "<Alt><Shift>Tab" ];
      switch-applications = [ ];
      switch-applications-backward = [ ];
      switch-to-workspace-1 = [ "<Super>1" ];
      switch-to-workspace-2 = [ "<Super>2" ];
      switch-to-workspace-3 = [ "<Super>3" ];
      switch-to-workspace-4 = [ "<Super>4" ];
      switch-to-workspace-5 = [ "<Super>5" ];
      switch-to-workspace-6 = [ "<Super>6" ];
      switch-to-workspace-7 = [ "<Super>7" ];
      switch-to-workspace-8 = [ "<Super>8" ];
      move-to-workspace-1 = [ "<Super><Shift>1" ];
      move-to-workspace-2 = [ "<Super><Shift>2" ];
      move-to-workspace-3 = [ "<Super><Shift>3" ];
      move-to-workspace-4 = [ "<Super><Shift>4" ];
      move-to-workspace-5 = [ "<Super><Shift>5" ];
      move-to-workspace-6 = [ "<Super><Shift>6" ];
      move-to-workspace-7 = [ "<Super><Shift>7" ];
      move-to-workspace-8 = [ "<Super><Shift>8" ];
    };

    "org/gnome/shell/keybindings" = {
      toggle-application-view = [ "<Super>a" ];
      switch-to-application-1 = [ ];
      switch-to-application-2 = [ ];
      switch-to-application-3 = [ ];
      switch-to-application-4 = [ ];
      switch-to-application-5 = [ ];
      switch-to-application-6 = [ ];
      switch-to-application-7 = [ ];
      switch-to-application-8 = [ ];
      switch-to-application-9 = [ ];
    };

    # ── Atajos de aplicaciones idénticos a config/sessions/hyprland/config/keybindings.lua ──
    "org/gnome/settings-daemon/plugins/media-keys" = {
      screensaver = [ "<Super>l" ];
      play = [ "<Super>space" ];
      custom-keybindings = [
        "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/terminal/"
        "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/browser/"
        "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/files/"
        "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/editor/"
        "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/office/"
        "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/idea/"
        "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/datagrip/"
        "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/pycharm/"
      ];
    };

    "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/terminal" = {
      name = "Kitty Terminal";
      command = "kitty";
      binding = "<Super>Return";
    };
    "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/browser" = {
      name = "Firefox";
      command = "firefox";
      binding = "<Super>b";
    };
    "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/files" = {
      name = "Yazi File Manager";
      command = "kitty yazi";
      binding = "<Super>e";
    };
    "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/editor" = {
      name = "Zed Editor";
      command = "zeditor";
      binding = "<Super>c";
    };
    "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/office" = {
      name = "OnlyOffice";
      command = "onlyoffice-desktopeditors";
      binding = "<Super>o";
    };
    "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/idea" = {
      name = "IntelliJ IDEA";
      command = "/home/evert/.local/share/JetBrains/Toolbox/scripts/idea";
      binding = "<Super>i";
    };
    "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/datagrip" = {
      name = "DataGrip";
      command = "/home/evert/.local/share/JetBrains/Toolbox/scripts/datagrip";
      binding = "<Super>d";
    };
    "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/pycharm" = {
      name = "PyCharm";
      command = "/home/evert/.local/share/JetBrains/Toolbox/scripts/pycharm";
      binding = "<Super><Shift>p";
    };
  };
}
