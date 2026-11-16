{ config, pkgs, ... }:

{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    # ./synapse.nix
  ];

  boot = {
    # Set the Wi-Fi country before the hotspot starts, even without an uplink.
    extraModprobeConfig = ''
      options cfg80211 ieee80211_regdom=CZ
    '';
    extraModulePackages = with config.boot.kernelPackages; [
      # hid-t150
      # zenpower
    ];
    initrd.kernelModules = [
      "amdgpu"
      "ntsync"
      # "zenpower"
    ];
    kernel.sysctl."kernel.core_pattern" = "/dev/null";
    kernelModules = [
      # "hid-t150"
    ];
    kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest-lto-zen4;
    kernelParams = [
      "amd_pstate=active"
      "amdgpu.sg_display=0"
      "mitigations=off"
      "nowatchdog"
      "preempt=full"
      "transparent_hugepage=madvise"
      "iommu=pt"
    ];
    loader = {
      efi.canTouchEfiVariables = true;
      systemd-boot.enable = true;
    };
  };

  console = {
    font = "ter-118b";
    packages = [
      pkgs.terminus_font
    ];
    useXkbConfig = true;
  };

  documentation = {
    man.cache.enable = false;
    nixos.enable = false;
  };

  environment = {
    binsh = "${pkgs.dash}/bin/dash";
    etc = {
      "xdg/gtk-3.0/settings.ini".text = ''
        [Settings]
        gtk-application-prefer-dark-theme=1
        gtk-theme-name=Adwaita-dark
      '';
      "xdg/gtk-4.0/settings.ini".text = ''
        [Settings]
        gtk-application-prefer-dark-theme=1
        gtk-theme-name=Adwaita-dark
      '';
    };
    sessionVariables = {
      __GL_GSYNC_ALLOWED = "1";
      __GL_VRR_ALLOWED = "1";
      AMD_VULKAN_ICD = "RADV";
      ENABLE_HDR_WSI = "1";
      DXVK_HDR = "1";
      MESA_SHADER_CACHE_MAX_SIZE = "16G";
      NIXOS_OZONE_WL = "1";
      PROTON_ENABLE_HDR = "1";
      PROTON_ENABLE_WAYLAND = "1";
      PROTON_FSR4_UPGRADE = "1";
      PROTON_USE_NTSYNC = "1";
      PROTON_XESS_UPGRADE = "1";
    };
    systemPackages = with pkgs; [
      alacritty
      amdgpu_top
      # android-studio
      android-tools
      # ani-cli
      # antares
      apfs-fuse
      # asmfmt
      # bacon
      # bash
      bc
      btop
      # cargo-outdated
      (cava.override {
        withSDL2 = true;
      })
      cbonsai
      # clang
      # clang-tools
      claude-code
      # cmake
      cmatrix
      # davinci-resolve
      # discord
      dust
      dualsensectl
      # element-desktop
      # eww
      eza
      fastfetch
      fd
      ffmpeg
      # flameshot
      fzf
      gh
      # gimp
      glab
      gnome-podcasts
      gnome-themes-extra
      # gnumake
      gparted
      # grim
      # handbrake
      # heroic
      # htop-vim
      hyprpaper
      jq
      # kdePackages.xwaylandvideobridge
      killall
      # libnotify
      # libreoffice
      lmstudio
      lsfg-vk
      lsfg-vk-ui
      lutris
      # mako
      # mangohud
      # mangojuice
      mission-center
      mpv
      # nasm
      # neofetch
      nethogs
      # ninja
      nixfmt
      # nodejs_20
      ntfs3g
      nur.repos.Adamekka.alvr-git
      nur.repos.Adamekka.chatgpt
      nur.repos.Adamekka.curseforge
      nur.repos.Adamekka.etterna
      nur.repos.Adamekka.gdstash
      nur.repos.Adamekka.github-desktop
      nur.repos.Adamekka.linux-wallpaperengine-git
      nur.repos.Adamekka.lunar-tear
      (nur.repos.Adamekka.rpcs3-git.override {
        enableDiscordRpc = true;
      })
      nur.repos.Adamekka.wondershaper
      # nur.repos.nltch.spotify-adblock
      onefetch
      (osu-lazer-bin.override {
        nativeWayland = true;
      })
      p7zip
      pavucontrol
      # pfetch
      prismlauncher
      protonup-qt
      python3Minimal
      qbittorrent
      ripgrep
      rofi
      # rustup
      # sccache
      shadps4-qtlauncher
      (signal-desktop.override {
        withAppleEmojis = true;
      })
      # slurp
      spotify
      starship
      # stoat-desktop
      sway-contrib.grimshot
      (t3code.override {
        enableClaude = true;
        enableCodex = true;
      })
      telegram-desktop
      tldr
      tokei
      unrar
      unzip
      (vesktop.override {
        withMiddleClickScroll = true;
      })
      # vim
      (vivaldi.override {
        proprietaryCodecs = true;
        vivaldi-ffmpeg-codecs = pkgs.vivaldi-ffmpeg-codecs;
      })
      # vlc
      vscode-fhs
      # webcord
      wget2
      # wine-staging
      # witr
      # zellij
      zip
    ];
  };

  fonts = {
    packages = with pkgs; [
      font-awesome
      nerd-fonts._0xproto
      nerd-fonts.droid-sans-mono
      nerd-fonts.ubuntu-mono
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-color-emoji
      ubuntu-classic
    ];
  };

  hardware = {
    bluetooth = {
      enable = true;
      package = pkgs.bluez.overrideAttrs (old: {
        configureFlags = old.configureFlags ++ [
          "--enable-sixaxis"
        ];
      });
      powerOnBoot = true;
      input.General.ClassicBondedOnly = false;
    };
    graphics = {
      enable = true;
      enable32Bit = true;
      extraPackages = with pkgs; [ ];
    };
    uinput.enable = true;
  };

  networking = {
    extraHosts = "0.0.0.0 paradise-s1.battleye.com\n0.0.0.0 test-s1.battleye.com\n0.0.0.0 paradiseenhanced-s1.battleye.com"; # GTA V Multiplayer fix
    firewall = {
      allowedTCPPorts = [
        22 # SSH
        80 # HTTP
        443 # HTTPS
        8188 # ComfyUI
        8448 # Matrix federation
      ];
      enable = false;
    };
    hostName = "nixos";
    networkmanager = {
      enable = true;
      ensureProfiles.profiles.nixos-hotspot = {
        connection = {
          autoconnect = true;
          autoconnect-priority = 100;
          # Retry indefinitely so a temporary radio failure does not disable the hotspot.
          autoconnect-retries = 0;
          id = "nixos";
          interface-name = "nixos";
          type = "wifi";
          uuid = "36c18a99-6b1b-4bea-be0b-7701b42f5755";
        };
        ipv4.method = "shared";
        ipv6.method = "disabled";
        wifi = {
          band = "a";
          # The card supports one channel for AP + client; match the existing 5 GHz uplink.
          channel = 36;
          mode = "ap";
          ssid = "nixos";
        };
        wifi-security = {
          # WPA3-only with AES and required management-frame protection avoids legacy WPA/TKIP.
          group = "ccmp;";
          key-mgmt = "sae";
          pairwise = "ccmp;";
          pmf = 3;
          proto = "rsn;";
          psk = "nixos123";
        };
      };
    };
    wireless.userControlled = true;
    # Retain the client interface while creating a separate interface for the hotspot at boot.
    wlanInterfaces = {
      nixos = {
        device = "wlp15s0";
        # Give the hotspot its own locally administered MAC on the shared radio.
        mac = "2e:9c:58:6e:d6:ed";
      };
      wlp15s0.device = "wlp15s0";
    };
  };

  nix.settings = {
    auto-optimise-store = true;
    experimental-features = [
      "flakes"
      "nix-command"
    ];
    substituters = [
      "https://cache.lantian.pub/lantian"
    ];
    trusted-public-keys = [
      "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
    ];
    warn-dirty = false;
  };

  nixpkgs.config = {
    allowUnfree = true;
    permittedInsecurePackages = [ ];
    rocmSupport = true;
  };

  programs = {
    bat.enable = true;
    dconf = {
      enable = true;
      profiles.user.databases = [
        {
          lockAll = true;
          settings = {
            "org/gnome/desktop/interface" = {
              accent-color = "teal";
              color-scheme = "prefer-dark";
              gtk-application-prefer-dark-theme = true;
              gtk-theme = "Adwaita-dark";
            };
            "org/gnome/mutter" = {
              experimental-features = [
                "scale-monitor-framebuffer"
                "variable-refresh-rate"
                "xwayland-native-scaling"
              ];
            };
          };
        }
      ];
    };
    fish.enable = true;
    gamemode.enable = true;
    git = {
      enable = true;
      lfs.enable = true;
    };
    hyprland = {
      enable = true;
      withUWSM = true;
      xwayland.enable = true;
    };
    nano.enable = false;
    neovim = {
      enable = true;
      viAlias = true;
      vimAlias = true;
    };
    nh = {
      clean = {
        enable = true;
        extraArgs = "--keep-since 7d --keep 20";
      };
      enable = true;
      flake = "/etc/nixos";
    };
    nix-ld = {
      enable = true;
      libraries = with pkgs; [ ];
    };
    obs-studio = {
      enable = true;
      plugins = with pkgs.obs-studio-plugins; [
        obs-vaapi
        obs-vkcapture
        wlrobs
      ];
    };
    steam = {
      dedicatedServer.openFirewall = true;
      enable = true;
      extest.enable = true;
      extraCompatPackages = with pkgs; [
        nur.repos.forkprince.proton-cachyos-v3-bin # v4 was removed
        proton-ge-bin
      ];
      gamescopeSession.enable = true;
      package = pkgs.steam.override {
        # All those libs for ALVR
        extraLibraries =
          pkgs: with pkgs; [
            libice
            libsm
            nspr
            nss
            SDL2
          ];
      };
      protontricks.enable = true;
      remotePlay.openFirewall = true;
    };
    thunar = {
      enable = true;
      plugins = with pkgs; [ ];
    };
    # virt-manager.enable = true;
    waybar.enable = true;
  };

  qt = {
    enable = true;
    platformTheme = "qt5ct";
    style = "adwaita-dark";
  };

  security = {
    pam.loginLimits = [
      {
        domain = "*";
        type = "soft";
        item = "core";
        value = "0";
      }
      {
        domain = "*";
        type = "hard";
        item = "core";
        value = "0";
      }
    ];
    polkit.enable = true;
    rtkit.enable = true;
    sudo.enable = false;
    sudo-rs = {
      enable = true;
      execWheelOnly = true;
      wheelNeedsPassword = true;
    };
  };

  services = {
    accounts-daemon.enable = true;
    blueman.enable = true;
    dbus.enable = true;
    displayManager = {
      sessionPackages = with pkgs; [
        hyprland
      ];
      sddm.enable = true;
    };
    flatpak.enable = true;
    fstrim.enable = true;
    fwupd.enable = true;
    gnome.gnome-keyring.enable = true;
    irqbalance.enable = true;
    lact.enable = true;
    libinput.enable = true;
    # openssh = {
    #   enable = true;
    #   settings.PasswordAuthentication = true;
    # };
    pipewire = {
      alsa = {
        enable = true;
        support32Bit = true;
      };
      enable = true;
      jack.enable = true;
      pulse.enable = true;
    };
    playerctld.enable = true;
    # printing.enable = true;
    pulseaudio.support32Bit = true;
    sunshine = {
      autoStart = true;
      capSysAdmin = true;
      enable = true;
      openFirewall = true;
    };
    syncthing = {
      # Keep the existing device identity and GUI-configured shares.
      dataDir = "/var/lib/syncthing";
      enable = true;
      group = "users";
      user = "adamekka";
    };
    tailscale.enable = true;
    tumbler.enable = true;
    xserver = {
      enable = true;
      videoDrivers = [ "amdgpu" ];
      windowManager.awesome.enable = true;
      xkb.layout = "us";
    };
  };

  system = {
    copySystemConfiguration = false;
    stateVersion = "23.05";
  };

  systemd = {
    coredump.enable = false;
    services.NetworkManager-ensure-profiles = {
      after = [ "sys-subsystem-net-devices-nixos.device" ];
      # Activate the declared hotspot even if the old saved profile connected first.
      postStart = ''
        ${pkgs.networkmanager}/bin/nmcli connection up nixos
      '';
      requires = [ "sys-subsystem-net-devices-nixos.device" ];
      # The interface can appear before the supplicant is ready; retry activation failures.
      serviceConfig = {
        Restart = "on-failure";
        RestartSec = 5;
      };
      unitConfig.StartLimitIntervalSec = 0;
    };
    tmpfiles.rules = [
      "L+ /bin/bash - - - - ${pkgs.bash}/bin/bash"
      # Transfer existing state ownership when changing the Syncthing service user.
      "Z ${config.services.syncthing.dataDir} - ${config.services.syncthing.user} ${config.services.syncthing.group} - -"
      "d ${config.services.syncthing.dataDir} 0700 ${config.services.syncthing.user} ${config.services.syncthing.group} - -"
    ];
    user.services.polkit-gnome-authentication-agent-1 = {
      after = [ "graphical-session.target" ];
      description = "polkit-gnome-authentication-agent-1";
      serviceConfig = {
        ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
        Restart = "on-failure";
        RestartSec = 1;
        TimeoutStopSec = 10;
        Type = "simple";
      };
      wantedBy = [ "graphical-session.target" ];
      wants = [ "graphical-session.target" ];
    };
  };

  time.timeZone = "Europe/Prague";

  users.users.adamekka = {
    extraGroups = [
      "adbusers"
      "docker"
      "libvirtd"
      "uinput"
      "wheel"
    ];
    isNormalUser = true;
    shell = pkgs.fish;
  };

  # virtualisation = {
  #   docker.enable = true;
  #   libvirtd.enable = true;
  # };

  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-hyprland
    ];
  };

  zramSwap = {
    algorithm = "lz4"; # lz4 is fastest; zstd has better compression ratio, but is a bit slower
    enable = true;
    memoryPercent = 200;
  };
}
