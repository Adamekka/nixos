{ config, pkgs, ... }:

let
  # Alerts when a system service fails for good, or after login if it failed before that.
  alertOnFailure =
    {
      logLines,
      name,
      service,
    }:
    {
      systemd = {
        services = {
          ${service}.onFailure = [ "${service}-alert.service" ];
          "${service}-alert" = {
            description = "Desktop alert for a failed ${name}";
            path = [ config.programs.hyprland.package ];
            script = ''
              result=$(systemctl show --property=Result --value ${service}.service)
              invocation=$(systemctl show --property=InvocationID --value ${service}.service)
              cause=$(journalctl --quiet --output=cat --lines=${logLines} _SYSTEMD_INVOCATION_ID="$invocation" | tr '\n' ' ')
              ${notifyDesktop} \
                "${name} failed ($result). $cause To retry, run sudo systemctl reset-failed ${service} && sudo systemctl restart ${service}"
            '';
            serviceConfig = {
              Type = "oneshot";
              User = "adamekka";
            };
          };
        };
        user.services."${service}-alert" = {
          inherit (config.systemd.services."${service}-alert") description path script;
          after = [ "graphical-session.target" ];
          serviceConfig = {
            ExecCondition = "${config.systemd.package}/bin/systemctl is-failed --quiet ${service}.service";
            Type = "oneshot";
          };
          wantedBy = [ "graphical-session.target" ];
        };
      };
    };
  # Needs hyprctl on the caller's PATH.
  notifyDesktop = pkgs.writeShellScript "notify-desktop" ''
    export XDG_RUNTIME_DIR=/run/user/$UID
    if [[ -z $(hyprctl instances) ]]; then
      echo "No Hyprland session yet; the user service shows this failure after login."
      exit 0
    fi
    hyprctl --instance 0 notify 3 300000 "rgb(ff5555)" "$1"
  '';
  proton-cachyos = pkgs.nur.repos.forkprince.proton-cachyos-v3-bin; # v4 was removed
  t3code = pkgs.t3code.override {
    enableClaude = true;
    enableCodex = true;
  };
in
{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    # ./synapse.nix
    (alertOnFailure {
      logLines = "1"; # Docker logs its whole startup, and the reason it stopped comes last.
      name = "Docker daemon";
      service = "docker";
    })
    (alertOnFailure {
      logLines = "all";
      name = "Wi-Fi hotspot";
      service = "nixos-hotspot";
    })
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
      # Lutris can't see Steam's Nix-installed Proton: it searches inside each listed folder, while
      # Steam's list points straight at the tools. Games select this one by its folder name, which
      # must stay the same across updates because Lutris silently downloads GE-Proton for unknown names.
      (symlinkJoin {
        inherit (lutris) name;
        nativeBuildInputs = [ makeWrapper ];
        paths = [ lutris ];
        postBuild = ''
          wrapProgram $out/bin/lutris --set STEAM_EXTRA_COMPAT_TOOLS_PATHS ${
            linkFarm "lutris-compat-tools" { Proton-CachyOS = proton-cachyos.steamcompattool; }
          }
        '';
      })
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
      t3code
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
      # The card supports one channel for AP + client, so the hotspot must follow the uplink.
      dispatcherScripts =
        map
          (type: {
            inherit type;
            source = pkgs.writeShellScript "nixos-hotspot-dispatcher" ''
              systemctl=${config.systemd.package}/bin/systemctl
              case "$1:$2" in
                # NetworkManager waits for pre-down before it switches networks, so block until the
                # radio is free. A lost connection skips pre-down and only sends down.
                wlp15s0:pre-down | wlp15s0:down)
                  "$systemctl" stop nixos-hotspot.service
                  ;;
                # The service skips itself unless the uplink is Cviklovi.
                wlp15s0:up)
                  "$systemctl" restart --no-block nixos-hotspot.service
                  ;;
                # The access point can stop while the uplink stays connected.
                nixos:down)
                  "$systemctl" is-active --quiet nixos-hotspot.service || exit 0
                  device=$(${config.networking.networkmanager.package}/bin/nmcli -g GENERAL.STATE,GENERAL.REASON device show nixos)
                  case "$device" in
                    # Ignore a stale down event if the hotspot has already reconnected.
                    100*) ;;
                    # A manual stop must also release the idle interface until the next uplink.
                    *$'\n39 '*) "$systemctl" stop --no-block nixos-hotspot.service ;;
                    *) "$systemctl" restart --no-block nixos-hotspot.service ;;
                  esac
                  ;;
              esac
            '';
          })
          [
            "basic"
            "pre-down"
          ];
      enable = true;
      ensureProfiles.profiles.nixos-hotspot = {
        connection = {
          # nixos-hotspot.service decides when the hotspot runs.
          autoconnect = false;
          id = "nixos";
          interface-name = "nixos";
          type = "wifi";
          uuid = "36c18a99-6b1b-4bea-be0b-7701b42f5755";
        };
        ipv4.method = "shared";
        ipv6.method = "disabled";
        # nixos-hotspot.service sets the band and channel to match the uplink on every start.
        wifi = {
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
      # Keep NetworkManager from scanning or joining networks on the idle hotspot interface.
      # nmcli can't override the `unmanaged` option, but it can override this setting.
      settings.device-nixos-hotspot = {
        managed = false;
        match-device = "interface-name:nixos";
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
        extraArgs = "--keep-since 7d";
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
        proton-cachyos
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
    services = {
      # Docker restarts itself. The default mode would alert on every crash, not just the final one.
      docker.serviceConfig.RestartMode = "direct";
      nixos-hotspot = {
        # Stopping before NetworkManager matters: it can't answer nmcli while it shuts down.
        after = [
          "NetworkManager-ensure-profiles.service"
          "NetworkManager.service"
          "sys-subsystem-net-devices-nixos.device"
        ];
        description = "Wi-Fi hotspot while connected to Cviklovi";
        # Untranslated nmcli output, because the scripts below compare it.
        environment.LC_ALL = "C";
        path = [
          config.networking.networkmanager.package
          pkgs.iproute2
        ];
        # Runs after every stop, including failed and cancelled starts.
        postStop = ''
          # Unlike `nmcli connection down`, this doesn't wait for the dispatcher, which may be
          # blocked in pre-down waiting for this very command.
          nmcli device set nixos managed down
          # NetworkManager leaves the address behind when it stops managing an interface, and
          # would later mistake it for an external connection.
          ip address flush dev nixos
        '';
        requires = [ "NetworkManager.service" ];
        script = ''
          hotspot=${config.networking.networkmanager.ensureProfiles.profiles.nixos-hotspot.connection.uuid}
          channel=$(nmcli -g ACTIVE,CHAN device wifi list ifname wlp15s0 --rescan no | sed -n 's/^yes://p')
          case "$channel" in
            [1-9] | 1[0-4]) band=bg ;;
            [1-9][0-9] | [1-9][0-9][0-9]) band=a ;;
            *)
              echo "Could not read the Wi-Fi channel of Cviklovi (got '$channel')." >&2
              exit 1
              ;;
          esac
          nmcli connection modify --temporary uuid "$hotspot" \
            802-11-wireless.band "$band" 802-11-wireless.channel "$channel"

          nmcli device set nixos managed up
          # The interface becomes available (state 30) only once the supplicant has claimed it.
          # If it never does, the activation below fails with NetworkManager's own reason.
          for _ in {1..50}; do
            state=$(nmcli -g GENERAL.STATE device show nixos)
            [[ $state == 30* ]] && break
            sleep 0.2
          done
          # Keep stdout out of the journal so failure alerts only quote errors.
          nmcli --wait 30 connection up uuid "$hotspot" ifname nixos >/dev/null
        '';
        serviceConfig = {
          # Exit 1 skips the start without failing. Exit 255 fails it and alerts.
          ExecCondition = pkgs.writeShellScript "nixos-hotspot-condition" ''
            networks=$(nmcli -g ACTIVE,SSID device wifi list ifname wlp15s0 --rescan no) || exit 255
            grep -qxF "yes:Cviklovi" <<<"$networks"
          '';
          RemainAfterExit = true;
          # Leaving Cviklovi during startup cancels it, which is not a failure.
          SuccessExitStatus = "SIGTERM";
          TimeoutStartSec = 60;
          # Bounds how long a stuck release can delay switching networks.
          TimeoutStopSec = 5;
          Type = "oneshot";
        };
        # Bound repeated hotspot failures. Uplink reconnections also count as starts.
        startLimitBurst = 10;
        startLimitIntervalSec = 300;
        # Wait for the interface at boot, but let nmcli report a missing device to the alert.
        wants = [ "sys-subsystem-net-devices-nixos.device" ];
      };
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
    user.services.t3code = {
      description = "T3 Code server";
      onFailure = [ "t3code-alert.service" ];
      # A rebuild started by an agent in T3 Code must not kill that agent.
      restartIfChanged = false;
      serviceConfig = {
        # A login shell gives agents the same environment as a terminal.
        ExecStart = ''${pkgs.fish}/bin/fish --login --command "exec ${t3code}/bin/t3 serve --host 0.0.0.0 --port 3773 --base-dir %h/.t3 %h"'';
        # Let T3 Code shut its agents down itself, and survive one of them running out of memory.
        KillMode = "mixed";
        OOMPolicy = "continue";
        Restart = "always";
        # Another server owns the data folder, so retrying can't help.
        RestartPreventExitStatus = 78;
        RestartSec = 5;
        # Stdout has a pairing token that must stay out of the journal. Errors go to stderr,
        # which would follow stdout to null by default.
        StandardError = "journal";
        StandardOutput = "null";
        # T3 Code exits with 130 on a normal stop, which must not alert.
        SuccessExitStatus = 130;
        # The desktop session exports these guards, which would make fish skip the system environment.
        UnsetEnvironment = "__NIXOS_SET_ENVIRONMENT_DONE __fish_nixos_env_preinit_sourced";
      };
      startLimitBurst = 5;
      startLimitIntervalSec = 300;
      # SDDM's user has its own systemd manager, which would start this too.
      unitConfig.ConditionUser = "adamekka";
      wantedBy = [ "default.target" ];
    };
    # Runs on failure, and again after login for failures from before it.
    user.services.t3code-alert = {
      after = [ "graphical-session.target" ];
      description = "Desktop alert for a failed T3 Code server";
      path = [ config.programs.hyprland.package ];
      script = ''
        status=$(systemctl --user show --property=ExecMainStatus --value t3code.service)
        if [[ $status == 78 ]]; then
          cause="Another T3 Code, probably the desktop app, already uses ~/.t3. Turn off Local environment in the app's connection settings."
        else
          invocation=$(systemctl --user show --property=InvocationID --value t3code.service)
          # Quote only the last error and its cause, without the stack traces around them.
          error=$(journalctl --quiet --output=cat _SYSTEMD_INVOCATION_ID="$invocation" | grep -vE '^ +at ' | grep -A1 ERROR | tail -n 2 | tr '\n' ' ')
          cause="$error For details, run journalctl --user -u t3code."
        fi
        ${notifyDesktop} \
          "T3 Code server failed (exit $status). $cause To retry, run systemctl --user reset-failed t3code && systemctl --user restart t3code"
      '';
      serviceConfig = {
        ExecCondition = "${config.systemd.package}/bin/systemctl --user is-failed --quiet t3code.service";
        Type = "oneshot";
      };
      wantedBy = [ "graphical-session.target" ];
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
    linger = true; # Start the T3 Code user service at boot, before login.
    shell = pkgs.fish;
  };

  virtualisation = {
    # Agents run project tests against databases in containers.
    docker.enable = true;
    # libvirtd.enable = true;
  };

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
