{
  config,
  pkgs,
  lib,
  ...
}:

{
  imports = [
    ./hypridle.nix
  ];

  wayland.windowManager.hyprland = {
    enable = true;
    configType = "lua";
    extraConfig = ''
      dofile(os.getenv("HOME") .. "/.config/hypr/config/hyprland.lua")
    '';
  };

  home.packages = with pkgs; [
    pavucontrol
    alsa-utils
    awww
    hyprsunset
    hyprpicker
    (tesseract.override { enableLanguages = [ "eng" "spa" ]; })
    wl-clipboard
    fd
    qt6.qtmultimedia
    qt6.qt5compat
    qt6.qtwebsockets
    ripgrep
    gtk3
    cava
    cliphist
    tree
    jq
    socat
    pamixer
    brightnessctl
    acpi
    iw
    bluez
    libnotify
    networkmanager
    lm_sensors
    bc
    pulseaudio
    ladspaPlugins
    ladspa-sdk
    imagemagick
  ];

  home.sessionVariables.NIXOS_OZONE_WL = "1";

  services.kdeconnect = {
    enable = true;
    indicator = true;
  };

  home.file.".config/hypr/tbate/armor.jpg".source = ../../../wallpapers/boot/01-tbate-aether-armor.jpg;
  home.file.".config/hypr/tbate/convergence.jpg".source = ../../../wallpapers/boot/03-tbate-convergence.jpg;
  home.file.".config/hypr/scripts".source = ./scripts;
  home.activation.copyHyprConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    ${pkgs.rsync}/bin/rsync -a --no-owner --no-group ${./config}/ $HOME/.config/hypr/config/
    chmod -R u+w $HOME/.config/hypr/config
  '';
  home.activation.copyHyprTemplates = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    ${pkgs.rsync}/bin/rsync -a --no-owner --no-group ${./templates}/ $HOME/.config/hypr/templates/
    chmod -R u+w $HOME/.config/hypr/templates
  '';
}
