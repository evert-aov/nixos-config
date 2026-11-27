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
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.systemd-boot.configurationLimit = 5;

  boot.kernelPackages = pkgs.linuxPackages_latest;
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
    theme = "simple";
    themePackages = [
      (pkgs.stdenv.mkDerivation {
        pname = "plymouth-theme-simple";
        version = "1.0";
        src = ./config/programs/plymouth/simple;
        installPhase = ''
          mkdir -p $out/share/plymouth/themes/simple
          cp -r * $out/share/plymouth/themes/simple/
          substituteInPlace $out/share/plymouth/themes/simple/simple.plymouth \
            --replace "@out@" "$out"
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
    swappy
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
