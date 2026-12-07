{
  config,
  pkgs,
  lib,
  ...
}:

let
  # vivaldi-ffmpeg-codecs de nixpkgs está pinnado a Chromium 123 (123075), pero Vivaldi 8.1
  # es Chromium 150 y crashea con "undefined symbol: av_dynamic_hdr_smpte2094_app5_to_t35".
  # Usamos el libffmpeg.so oficial para Vivaldi 8.1 (8.1-150-S-20260618, el snap que instala update-ffmpeg).
  vivaldi-ffmpeg-codecs = pkgs.stdenv.mkDerivation {
    pname = "vivaldi-ffmpeg-codecs";
    version = "8.1-150-S-20260618";
    src = pkgs.fetchurl {
      url = "https://api.snapcraft.io/api/v1/snaps/download/XXzVIXswXKHqlUATPqGCj2w2l7BxosS8_117.snap";
      hash = "sha256-YEE7oF8NLGDCQ3gpY5z6B+7xDxcOumjOzwUztJUM+/s=";
    };
    nativeBuildInputs = [ pkgs.squashfsTools ];
    unpackPhase = ''
      unsquashfs -dest . $src
    '';
    installPhase = ''
      install -vD chromium-ffmpeg-git-2026-05-18/chromium-ffmpeg/libffmpeg.so $out/lib/libffmpeg.so
    '';
  };

  # Fondos 1920x1080 rotativos compartidos entre Limine y Plymouth
  mkBootWallpaper =
    name: src: tint:
    pkgs.runCommand "boot-wallpaper-${name}.png"
      {
        nativeBuildInputs = [ pkgs.imagemagick ];
      }
      ''
        magick ${src} \
          -filter Lanczos -resize 1920x1080^ -gravity center -extent 1920x1080 \
          -unsharp 0x0.6+0.4+0.02 \
          -fill '#100d1e' -colorize ${tint} \
          -strip PNG24:$out
      '';

  bootWallpapers = [
    (mkBootWallpaper "01-tbate-aether-armor" ./wallpapers/boot/01-tbate-aether-armor.jpg "18%")
    (mkBootWallpaper "02-tbate-realmheart" ./wallpapers/boot/02-tbate-realmheart.jpg "15%")
    (mkBootWallpaper "03-tbate-convergence" ./wallpapers/boot/03-tbate-convergence.jpg "14%")
  ];
in
{
  # ============================================================================
  # IMPORTS
  # ============================================================================
  imports = [
    ./hardware-configuration.nix
    ./config/services/database-backups.nix
    ./config/login/gdm.nix
  ];

  # ============================================================================
  # BOOT & KERNEL
  # ============================================================================
  boot.loader.systemd-boot.enable = false;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.timeout = 5;

  boot.loader.limine = {
    enable = true;
    efiSupport = true;
    maxGenerations = 5;
    resolution = "1920x1080x32";
    style = {
      wallpapers = bootWallpapers;
      wallpaperStyle = "stretched";
      backdrop = "0e0b1a";
      interface = {
        resolution = "1920x1080";
        branding = "TBATE  //  AETHER CORE  ·  NixOS";
        brandingColor = "c084fc";
        helpColor = "c4b5fd";
        helpColorBright = "f5c97a";
      };
      graphicalTerminal = {
        font.scale = "2x2";
        font.spacing = 0;
        palette = "0e0b1a;f38ba8;a6e3a1;f5c97a;89b4fa;c084fc;94e2d5;f3e8ff";
        brightPalette = "3b3355;f38ba8;a6e3a1;fde09b;a5b4fc;d8b4fe;a5f3fc;ffffff";
        foreground = "f3e8ff";
        background = "6c0e0b1a";
        brightForeground = "0e0b1a";
        brightBackground = "c084fc";
        margin = 56;
        marginGradient = 14;
      };
    };
  };

  # Kernel LTS estable de NixOS (evita regresiones en amdgpu/ttm como el bug de Linux 7.1.8)
  boot.kernelPackages = pkgs.linuxPackages;
  hardware.cpu.amd.updateMicrocode = true;

  # Compresión de memoria en RAM (evita usar el SSD como Swap y estira tus 10GB)
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };

  boot.kernelModules = [ "tcp_bbr" ];
  boot.kernel.sysctl = {
    # --------------------------------------------------------------------------
    # 1. GESTIÓN DE MEMORIA Y SSD
    # --------------------------------------------------------------------------
    # Mantener los valores predeterminados de swappiness y vfs_cache_pressure:
    # la caché de /nix/store es útil y el swap combina zram con almacenamiento.
    # Explícitos para restablecerlos también al hacer switch, sin reiniciar.
    "vm.vfs_cache_pressure" = 100;
    "vm.swappiness" = 60;

    # Evita tirones (micro-freezes) al escribir archivos grandes en el SSD
    "vm.dirty_background_ratio" = 5;
    "vm.dirty_ratio" = 10;

    # Aumenta el límite de mapeos de memoria (vital para navegadores, IDEs, Docker y juegos)
    "vm.max_map_count" = 1048576;

    # --------------------------------------------------------------------------
    # 2. RED Y CONGESTIÓN TCP (BBR + Búferes de 16 MB)
    # --------------------------------------------------------------------------
    "net.ipv4.tcp_congestion_control" = "bbr";
    "net.core.default_qdisc" = "fq";

    # Límite de 16 MB por socket (Suficiente para saturar 1 Gbps sin comer tu RAM)
    "net.core.wmem_max" = 16777216;
    "net.core.rmem_max" = 16777216;
    "net.ipv4.tcp_rmem" = "4096 87380 16777216";
    "net.ipv4.tcp_wmem" = "4096 87380 16777216";

    # Reutilización rápida de conexiones y apertura rápida de sockets TCP
    "net.ipv4.tcp_fastopen" = 3;
    "net.ipv4.tcp_tw_reuse" = 1;
  };

  boot.consoleLogLevel = 0;
  boot.initrd.verbose = false;
  boot.kernelParams = [
    "quiet"
    "splash"
    "boot.shell_on_fail"
    "loglevel=3"
    "rd.systemd.show_status=false"
    "rd.udev.log_level=3"
    "udev.log_priority=3"
    "amd_pstate=active"
    "tsc=reliable"
  ];

  boot.plymouth = {
    enable = true;
    theme = "nixos-boot";
    themePackages = [
      (pkgs.stdenv.mkDerivation {
        pname = "plymouth-theme-nixos-boot";
        version = "1.0";
        src = ./config/programs/plymouth/nixos-boot;
        nativeBuildInputs = [
          pkgs.librsvg
          pkgs.imagemagick
        ];
        installPhase = ''
          outDir="$out/share/plymouth/themes/nixos-boot"
          mkdir -p "$outDir"
          cp nixos-boot.plymouth nixos-boot.script "$outDir/"
          substituteInPlace "$outDir/nixos-boot.plymouth" \
            --replace-fail "@out@" "$out"

          # Mismos 3 fondos rotativos que el bootloader Limine
          ${lib.concatImapStringsSep "\n          " (
            idx: wp: "cp ${wp} \"$outDir/background-${toString (idx - 1)}.png\""
          ) bootWallpapers}

          # Halo radial de Éter (amatista + núcleo dorado sutil, estética Aether Core TBATE)
          magick -size 480x480 radial-gradient:'rgba(14,11,26,0.82)-rgba(14,11,26,0.0)' \
            \( -size 480x480 radial-gradient:'rgba(168,85,247,0.42)-rgba(168,85,247,0.0)' \) \
            -compose Screen -composite \
            \( -size 260x260 radial-gradient:'rgba(245,201,122,0.22)-rgba(245,201,122,0.0)' \) \
            -gravity center -compose Screen -composite \
            PNG32:"$outDir/glow.png"

          # Renderizar logo oficial de NixOS con sobremuestreo y generar 40 cuadros de rotación (0..117°)
          rsvg-convert -w 520 -h 520 \
            ${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg \
            -o nix-base.png
          magick nix-base.png -background none -gravity center -extent 640x640 nix-padded.png

          for i in $(seq 0 39); do
            angle=$((i * 3))
            magick nix-padded.png \
              -background none -virtual-pixel transparent \
              -distort SRT "$angle" \
              -resize 280x280 \
              PNG32:"$outDir/frame-$i.png"
          done
        '';
      })
    ];
  };

  # ============================================================================
  # NETWORKING
  # ============================================================================
  networking.hostName = "nixos";
  networking.networkmanager.enable = true;
  networking.networkmanager.wifi.powersave = false;

  # ============================================================================
  # TIME ZONE & LOCALE
  # ============================================================================
  time.timeZone = "America/La_Paz";
  i18n.defaultLocale = "en_US.UTF-8";

  # ============================================================================
  # GRAPHICS & DISPLAY
  # ============================================================================
  services.xserver.enable = true;

  # Sesión GNOME mínima (Wayland con portal RemoteDesktop) para soporte remoto con TeamViewer
  services.desktopManager.gnome.enable = true;
  services.gnome.core-apps.enable = false;
  services.gnome.core-developer-tools.enable = false;
  services.gnome.games.enable = false;
  services.displayManager.defaultSession = "hyprland";

  programs.hyprland.enable = true;
  programs.gpu-screen-recorder.enable = true;

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
    ];
  };

  services.libinput.enable = true;
  services.udisks2.enable = true;

  # ============================================================================
  # AUDIO (PipeWire)
  # ============================================================================
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # ============================================================================
  # BLUETOOTH
  # ============================================================================
  hardware.bluetooth.enable = true;
  services.blueman.enable = true;

  # ============================================================================
  # INPUT (Keyboard)
  # ============================================================================
  services.xserver.xkb = {
    layout = "us,latam";
    variant = "";
    options = "grp:alt_shift_toggle";
  };

  # ============================================================================
  # SERVICES
  # ============================================================================
  services.printing.enable = true;
  services.openssh.enable = true;
  services.flatpak.enable = true;
  services.power-profiles-daemon.enable = true;

  # UPower: nunca usar HybridSleep/hibernación (sin boot.resumeDevice);
  # Quickshell gestiona alerta al 15% y cuenta atrás de 60s para suspender al 5%.
  # Si aun así baja al 2%, apaga limpiamente como respaldo seguro.
  services.upower = {
    enable = true;
    usePercentageForPolicy = true;
    percentageLow = 15;
    percentageCritical = 5;
    percentageAction = 2;
    criticalPowerAction = "PowerOff";
  };

  # ThinkPad E14: permisos en umbrales de carga BAT0 + cambio automático de perfil AC/Batería
  services.udev.extraRules = ''
    ACTION=="add|change", SUBSYSTEM=="power_supply", KERNEL=="BAT0", RUN+="${pkgs.coreutils}/bin/chgrp wheel /sys/class/power_supply/BAT0/charge_control_start_threshold /sys/class/power_supply/BAT0/charge_control_end_threshold", RUN+="${pkgs.coreutils}/bin/chmod 0664 /sys/class/power_supply/BAT0/charge_control_start_threshold /sys/class/power_supply/BAT0/charge_control_end_threshold"
    SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ATTR{online}=="0", RUN+="${pkgs.power-profiles-daemon}/bin/powerprofilesctl set power-saver"
    SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ATTR{online}=="1", RUN+="${pkgs.power-profiles-daemon}/bin/powerprofilesctl set balanced"
  '';

  # Puente Android (portapapeles, archivos, notificaciones y puertos 1714-1764)
  programs.kdeconnect.enable = true;

  programs.firefox.enable = true;
  programs.vscode.enable = true;
  programs.dconf.enable = true;

  services.logind.settings.Login = {
    HandlePowerKey = "ignore";
  };
  programs.thunderbird.enable = true;

  # mongodb
  services.mongodb = {
    enable = true;
    package = pkgs.mongodb-ce;
  };

  services.teamviewer.enable = true;

  # ============================================================================
  # GAMING
  # ============================================================================
  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = true;
  };
  programs.gamemode.enable = true;
  programs.gamescope.enable = true;

  # ============================================================================
  # SHELL (ZSH)
  # ============================================================================
  programs.zsh.enable = true;

  # ============================================================================
  # USER ACCOUNT
  # ============================================================================
  users.users.evert = {
    isNormalUser = true;
    description = "evert";
    shell = pkgs.zsh;
    extraGroups = [
      "networkmanager"
      "wheel"
      "video"
      "adbusers"
      "libvirtd"
      "docker"
      "vboxusers"
      "input"
    ];
  };

  users.defaultUserShell = pkgs.zsh;
  system.userActivationScripts.zshrc = "touch .zshrc";

  security.sudo.extraRules = [
    {
      users = [ "evert" ];
      commands = [
        {
          command = "ALL";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];

  # ============================================================================
  # NIX CONFIGURATION
  # ============================================================================
  nixpkgs.config.allowUnfree = true;

  nixpkgs.overlays = [
    (final: prev: {
      teamviewer = prev.teamviewer.overrideAttrs (old: {
        version = "15.83.3";
        src = prev.fetchurl {
          url = "https://dl.teamviewer.com/download/linux/version_15x/teamviewer_15.83.3_amd64.deb";
          hash = "sha256-8xMNJO2+JZ71ukalQ8bVqCOuoqFPUzg08uSEv9ymiQk=";
        };
        makeWrapperArgs = (old.makeWrapperArgs or [ ]) ++ [
          "--set"
          "QT_QPA_PLATFORM"
          "xcb"
          "--prefix"
          "LD_LIBRARY_PATH"
          ":"
          "${prev.lib.makeLibraryPath [ prev.pipewire ]}"
        ];
      });
    })
  ];

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  nix.gc = {
    automatic = true;
    dates = "daily";
    options = "--delete-older-than 14d";
  };

  nix.optimise = {
    automatic = true;
    dates = [ "Sun 05:30" ];
  };
  services.fstrim = {
    enable = true;
    interval = "weekly";
  };

  # ============================================================================
  # NIX-LD (For running generic Linux binaries)
  # ============================================================================
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    libX11
    libXext
    libXi
    libXrender
    libXrandr
    libXcursor
    libXinerama
    libXtst
    libXScrnSaver
    libxkbcommon
    fontconfig
    freetype
    gtk3
    glib
    zlib
    alsa-lib
    mesa
    libGL
    unixodbc
    icu
    openssl
    stdenv.cc.cc.lib
    libice
    libsm
  ];

  # ============================================================================
  # VIRTUALIZATION
  # ============================================================================
  virtualisation.libvirtd.enable = true;
  programs.virt-manager.enable = true;
  virtualisation.docker.enable = true;
  virtualisation.virtualbox.host = {
    enable = true;
    enableExtensionPack = true;
  };

  # ============================================================================
  # FONTS
  # ============================================================================
  fonts.packages = with pkgs; [
    udev-gothic-nf
    noto-fonts
    liberation_ttf
    nerd-fonts.jetbrains-mono
    nerd-fonts.caskaydia-cove
    corefonts
    vista-fonts
  ];

  fonts.fontconfig = {
    enable = true;
    hinting.style = "slight";
    subpixel.rgba = "rgb";
  };

  environment.pathsToLink = [ "/share/gsettings-schemas" ];

  # ============================================================================
  # POWER MANAGEMENT
  # ============================================================================
  # Disponible con acpi-cpufreq en este equipo; adapta frecuencia a la carga.
  powerManagement.cpuFreqGovernor = "schedutil";

  # ============================================================================
  # SYSTEM PACKAGES
  # ============================================================================
  environment.systemPackages = with pkgs; [

    # ---- Base & Essentials ----
    wget
    git
    nvd
    killall
    fastfetch
    jq
    yq-go
    p7zip
    unrar
    unzip
    zip
    rar
    neovim
    fzf
    fd
    ripgrep
    tree
    zenity
    file
    glib
    gsettings-desktop-schemas
    ffmpeg
    mpv
    mission-center
    onlyoffice-desktopeditors
    scrcpy
    kdePackages.kdenlive

    # ---- Terminal & Apps ----
    kitty
    # (wrapFirefox (pkgs.firefox-unwrapped.override { pipewireSupport = true; }) { })
    (vivaldi.override {
      proprietaryCodecs = true;
      enableWidevine = true;
      inherit vivaldi-ffmpeg-codecs;
    })
    obsidian
    (bottles.override { removeWarningPopup = true; })

    # ---- Development ----
    (python3.withPackages (
      ps: with ps; [
        markdown
        weasyprint
        pygments
      ]
    ))
    nodejs_latest
    vite
    typescript
    typescript-language-server
    eslint
    prettier
    jdk25
    maven
    gradle_9
    gcc
    gnumake
    (flutter.overrideAttrs (old: {
      postInstall = (old.postInstall or "") + ''
        # Eliminamos la versión KTS del archivo interno de gradle de flutter
        # para obligarlo a usar settings.gradle (que tiene el parche de Nixpkgs).
        rm -f $out/packages/flutter_tools/gradle/settings.gradle.kts
      '';
    }))
    dart
    dart-sass
    android-tools
    dotnet-sdk
    jetbrains-toolbox
    vscode
    postgresql
    postman
    insomnia
    google-cloud-sdk
    awscli2
    zed-editor
    mongosh
    mongodb-tools
    mongodb-compass
    unityhub
    qgis-ltr
    rustdesk
    teamviewer

    # ---- Desktop ----
    quickshell
    awww
    mpvpaper
    matugen
    eww
    grim
    slurp
    satty
    playerctl
    wl-clipboard
    cliphist
    nautilus
    yazi
    htop

    # ---- Customization ----
    pipes
    #krita
    #glaxnimate
    clock-rs
    cbonsai
    lavat
    taskwarrior3
    inotify-tools
    direnv
    zbar
    hunspell
    hunspellDicts.en_US
    obs-studio
    #inkscape
    #  rofi
    networkmanagerapplet
    xdg-desktop-portal-gtk

    # ---- GTK/Qt Theming ----
    gtk3
    libsForQt5.qt5ct
    qt6Packages.qt6ct
    libsForQt5.qtstyleplugin-kvantum
    kdePackages.qtstyleplugin-kvantum
    nwg-look

    # ---- Gaming ----
    steam-run
    (heroic.override {
      extraPkgs =
        pkgs': with pkgs'; [
          gamescope
          gamemode
        ];
    })
    # support both 32- and 64-bit applications
    wineWow64Packages.stable

    # support 32-bit only (read above!)
    wine

    # support 64-bit only
    (wine.override { wineBuild = "wine64"; })

    # support 64-bit only
    wine64

    # wine-staging (version with experimental features)
    wineWow64Packages.staging

    # winetricks (all versions)
    winetricks

    # native wayland support (unstable)
    wineWow64Packages.waylandFull

    # ---- Cross-compilation ----
    pkgsCross.mingwW64.stdenv.cc
    power-profiles-daemon
    wmctrl
  ];

  # ============================================================================
  # FILESYSTEMS (Mounts)
  # ============================================================================
  fileSystems."/mnt/datos" = {
    device = "/dev/disk/by-uuid/bfcecd32-0eef-43df-afe9-3adb96680981";
    fsType = "ext4";
    options = [
      "defaults"
      "noatime"
    ];
  };

  # ============================================================================
  # DATABASES
  # ============================================================================
  services.postgresql = {
    enable = true;
    ensureDatabases = [ "evert" ];
    ensureUsers = [
      {
        name = "evert";
        ensureDBOwnership = true;
      }
    ];
  };

  # ============================================================================
  # SYSTEM STATE VERSION
  # ============================================================================
  system.stateVersion = "25.11";
}
