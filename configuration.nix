 # Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, lib, inputs, pkgs, ... }:

{
    imports = [
        ./hardware-configuration.nix
        #inputs.nix-gaming.nixosModules.steamCompat
        inputs.nix-gaming.nixosModules.platformOptimizations
        inputs.nix-gaming.nixosModules.wine
    ];

    hardware = {
        graphics = {
            enable = true;
            enable32Bit = true;
            extraPackages = with pkgs; [
                rocmPackages.clr.icd
            ];
        };
        bluetooth.enable = true;
        steam-hardware.enable = true;
        ckb-next.enable = true;
    };

    boot = {
        loader = {
            systemd-boot.enable = true;
            efi.canTouchEfiVariables = true;
        };
        
        kernelPackages = pkgs.linuxPackages_latest;
        kernelParams = [ 
            # Disable strict recovery or set a massive millisecond threshold for compute/gfx queues
            "amdgpu.lockup_timeout=10000,10000,10000,10000"
            "acpi_enforce_resources=lax"
            "usbcore.quirks=0x0db0:0x7e80:g"
        ];

        extraModulePackages = with config.boot.kernelPackages; [ v4l2loopback ];
        kernelModules = [ "v4l2loopback" "uinput" "i2c-dev" "i2c-piix4"];
        extraModprobeConfig = ''
            options v4l2loopback video_nr=2,3 width=640,2560 max_width=2560 height=480,1440 max_height=1440 format=YU12,YU12 exclusive_caps=1,1 card_label=Phone,Laptop debug=1
        '';
    };

    users.users.erin = {
        isNormalUser = true;
        description = "Erin Lucy Fitton";
        extraGroups = [ "networkmanager" "wheel" "i2c" ];
        shell = pkgs.zsh;

        packages = with pkgs; [
            thunderbird
            gparted
        ];
    };

    security.polkit.enable = true;
    security.rtkit.enable = true;

    networking = {
        hostName = "erin-desktop";
        networkmanager.enable = true;

        nat.enable = true;
        nftables.enable = true;

        firewall = {
            enable = true;
            allowPing = true;
            checkReversePath = "loose";
            allowedTCPPorts = [ 53 30000];
            allowedUDPPorts = [ 53 67 68 ];
            # extraCommands = ''iptables -t raw -A OUTPUT -p udp -m udp --dport 137 -j CT --helper netbios-ns'';
            # Open ports in the firewall.
        };
    };

    systemd.services.NetworkManager-wait-online.enable = false;

    time.timeZone = "Europe/London";

    i18n = {
        defaultLocale = "en_GB.UTF-8";
        extraLocaleSettings = {
            LC_ADDRESS = "en_GB.UTF-8";
            LC_IDENTIFICATION = "en_GB.UTF-8";
            LC_MEASUREMENT = "en_GB.UTF-8";
            LC_MONETARY = "en_GB.UTF-8";
            LC_NAME = "en_GB.UTF-8";
            LC_NUMERIC = "en_GB.UTF-8";
            LC_PAPER = "en_GB.UTF-8";
            LC_TELEPHONE = "en_GB.UTF-8";
            LC_TIME = "en_GB.UTF-8";
        };
    };

    xdg.portal = {
        enable = true;
        xdgOpenUsePortal = true;
        extraPortals = [ 
            pkgs.xdg-desktop-portal-gtk
            pkgs.xdg-desktop-portal-hyprland
        ];
        config = {
            common = {
            default = [ "gtk" ];
            };
            hyprland = {
                default = [ "hyprland" "gtk" ];
            };
        };
    };

    #systemd.tmpfiles.rules = [
    #    "d /var/lib/foundryvtt 0755 1000 1000 - -"
    #];
#
    #virtualisation.podman = {
    #    enable = true;
    #    defaultNetwork.settings.dns_enabled = false;
    #};
#
    #virtualisation.containers.containersConf.settings = {
    #    network = {
    #        dns_bind_port = 1153;
    #    };
    #};
#
    #virtualisation.oci-containers = {
    #    backend = "podman";
    #    containers.foundryvtt = {
    #    image = "ghcr.io/felddy/foundryvtt:14";
    #    ports = [ "30000:30000" ];
    #    extraOptions = [ "--network=host" ];
    #    volumes = [
    #        "/var/lib/foundryvtt:/data"
    #    ];
    #    environment = {
    #        FOUNDRY_USERNAME = "Taggerung559";
    #        FOUNDRY_PASSWORD = "ShareWithBrandon";
    #        FOUNDRY_ADMIN_KEY = "INeedToPee03";
    #    };
    #    };
    #};

    services = {
        desktopManager.plasma6.enable = false;

        dbus.packages = with pkgs; [ pkgs.thunar ];

        pulseaudio.enable = false;
        flatpak.enable = true;
        ratbagd.enable = true;
        openssh.enable = true;
        tumbler.enable = true;

        tailscale.enable = false;

        blueman = {
            enable = true;
        };

        displayManager = {
            autoLogin.enable = true;
            autoLogin.user = "erin";
            sessionPackages = [ inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland ];
            defaultSession = "hyprland";
            ly = {
                enable = true;
                settings = {
                    blank = true;
                    load = true;
                    save = true;
                };
            };
            /*sddm = {
                enable = true;
                wayland.enable = true;
            };*/
        };

        xserver.xkb = {
            layout = "gb";
            variant = "";
        };

        samba = {
            enable = true;
            openFirewall = true;
            settings = {
            global = {
                "workgroup" = "WORKGROUP";
                "server string" = "smbnix";
                "netbios name" = "smbnix";
                "security" = "user";
                #"use sendfile" = "yes";
                #"max protocol" = "smb2";
                # note: localhost is the ipv6 localhost ::1
                "hosts allow" = "192.168.0. 127.0.0.1 localhost";
                "hosts deny" = "0.0.0.0/0";
                "guest account" = "nobody";
                "map to guest" = "bad user";
            };
            "public" = {
                "path" = "/mnt/Shares/Public";
                "browseable" = "yes";
                "read only" = "no";
                "guest ok" = "yes";
                "create mask" = "0644";
                "directory mask" = "0755";
                "force user" = "username";
                "force group" = "groupname";
            };
            "private" = {
                "path" = "/mnt/Shares/Private";
                "browseable" = "yes";
                "read only" = "no";
                "guest ok" = "no";
                "create mask" = "0644";
                "directory mask" = "0755";
                "force user" = "username";
                "force group" = "groupname";
            };
            };
        };

        samba-wsdd = {
            enable = true;
            openFirewall = true;
        };

        avahi = {
            enable = true;
            nssmdns4 = true;
            openFirewall = true;
            publish = {
                enable = true;
                userServices = true;
            };
        };

        dnsmasq.enable = true;
        resolved.enable = false;

        printing = {
            enable = true;
            drivers = with pkgs; [
                cups-filters
                cups-browsed
                gutenprint
            ];

            listenAddresses = [ "*:631" ];
            allowFrom = [ "all" ];
            browsing = true;
            defaultShared = true;
            openFirewall = true;
        };

        pipewire = {
            enable = true;
            alsa.enable = true;
            alsa.support32Bit = true;
            pulse.enable = true;
        };

        gvfs = {
            enable = true;
            package = lib.mkForce pkgs.gnome.gvfs;
        };

        hardware.openrgb = {
            enable = true;
            motherboard = "amd";
        };

        udev.packages = with pkgs; [ game-devices-udev-rules ];
    };

    environment = {
        etc = {
            "jdks/temurin-17".source = pkgs.temurin-bin-17;
            "jdks/temurin-11".source = pkgs.temurin-bin-11;
            "jdks/temurin-8".source = pkgs.temurin-bin-8;

            "xdg/xdg-terminal-exec/config.toml".text = ''
                [[default]]
                command = [ "kitty" ] # Replace with your terminal executable
            '';
        };
        sessionVariables = {
            GTK_USE_PORTAL = "1";
            NIXOS_OZONE_WL = "1";
            
            XDG_CURRENT_DESKTOP = "Hyprland";
            XDG_SESSION_DESKTOP = "Hyprland";
            XDG_SESSION_TYPE = "wayland";

            QT_QPA_PLATFORMTHEME = "qt6ct";
            XDG_MENU_PREFIX = "arch-";
            
            XCURSOR_THEME = "Bibata-Modern-Classic";
            XCURSOR_SIZE = "24";
        };

        systemPackages = with pkgs; [
            pkgs.cifs-utils
            (pkgs.prismlauncher.override {
                jdks = [
                    pkgs.temurin-bin-21
                    pkgs.temurin-bin-17
                    pkgs.temurin-bin-11
                    pkgs.temurin-bin-8
                ];
            })
            zenity
            vulkan-loader
            libX11
            libXcursor
            libXrandr
            samba
            libratbag
            v4l-utils
            blueman
            android-tools
            file-roller
            p7zip
            unzip
            zip
            scrcpy
            libnotify
            glib
            usbutils
            openjdk17
            openjdk25
            openjdk8
            temurin-bin-21
            temurin-bin-17
            temurin-bin-11
            temurin-bin-8
            xrandr
            socat
            nftables
            dnsmasq
            tree
            mangohud
            openrgb-with-all-plugins
            uv
            easyeffects
            rcon-cli
            sqlite
            steamcmd
            filezilla
        ];

        shells = with pkgs; [ 
            zsh 
            bashInteractive
        ];
    };

    fonts = {
        fontDir.enable = true;
        packages = with pkgs; [
            noto-fonts
            noto-fonts-cjk-sans
            noto-fonts-cjk-serif
            noto-fonts-color-emoji
            corefonts
        ];

        fontconfig.defaultFonts = {
            serif = [ "Noto Serif" "Noto Serif CJK JP" ];
            sansSerif = [ "Noto Sans" "Noto Sans CJK JP" ];
            monospace = [ "Noto Sans Mono" "Noto Sans Mono CJK JP" ];
        };
    };

    console.keyMap = "uk";

    #hardware.printers.ensurePrinters = [
    #    {
    #        name = "Dell_1250c";
    #        location = "Home";
    #        deviceUri = "usb://Dell/1250c%20Color%20Printer?serial=YNP023240";
    #        model = "Dell-1250c.ppd.gz";
    #        ppdOptions = {
    #            PageSize = "A4";
    #        };
    #    }
    #];

    programs = {
        #hyprland.enable = true;
        xfconf.enable = true;
	    dconf.enable = true;

        nix-ld.enable = true;
        nix-ld.libraries = with pkgs; [
            zlib
            stdenv.cc.cc.lib
            temurin-bin-21
            temurin-bin-17
            wayland
            libGL
            glfw
            glib
            openal
            flite
            libpulseaudio
            stdenv.cc.cc
            libX11
            libXext
            libXcursor
            libXrandr
            libXxf86vm
            libXi
            libXrender
            libXtst
            libXinerama
            libxkbcommon
            freetype
            fontconfig
            # Wayland support
            glfw3-minecraft 
            libdecor
            vulkan-loader
        ];

        alvr = { 
            enable = true; 
            openFirewall = true;
        };

        nh = {
            enable = true;
            clean.enable = true;
            clean.extraArgs = "--keep-since 4d --keep 3";
            flake = "/home/user/my-nixos-config"; # sets NH_OS_FLAKE variable for you
        };

        thunar = {
            enable = true;
            plugins = with pkgs; [
                thunar-archive-plugin
                thunar-volman
                thunar-vcs-plugin
                thunar-media-tags-plugin
            ];
        };

        gamescope = {
            enable = true;
            capSysNice = false;
        };

        gamemode.enable = true;

        steam = {
            enable = true;
            gamescopeSession.enable = true;
            extest.enable = true;
            platformOptimizations.enable = true;
            remotePlay.openFirewall = true;
            dedicatedServer.openFirewall = true;
            extraCompatPackages = with pkgs; [
                proton-ge-bin
            ];
        };

        zsh = {
            enable = true;

            enableCompletion = true;
            autosuggestions.enable = true;
            syntaxHighlighting.enable = true;

            ohMyZsh = {
                enable = true;
                plugins = ["git" "sudo"];
            };

            histSize = 10000;
        };

        nvf = {
            enable = true;
            settings = {
                vim = {
                    theme = {
                        enable = true;
                        name = "tokyonight";
                        style = "night";
                    };

                    binds = {
                        whichKey.enable = true;
                    };

                    languages = {
                        #enableLSP = true;
                        enableTreesitter = true;
                        enableExtraDiagnostics = true;
                        nix.enable = true;
                        java.enable = true;
                        rust.enable = true;
                        typescript.enable = true;
                        json.enable = true;
                    };

                    lsp = {
                        enable = true;
                        trouble.enable = true;
                    };

                    statusline.lualine.enable = true;
                    telescope.enable = true;
                    lazy.enable = true;
                    ui.noice.enable = true;
                    diagnostics.nvim-lint.enable = true;
                    notes.todo-comments.enable = true;

                    dashboard.startify.sessionPersistence = true;

                    autocomplete.blink-cmp = {
                        enable = true;
                        friendly-snippets.enable = true;
                    };

                    filetree.neo-tree.enable = true;

                    mini = {
                        ai.enable = true;
                        icons.enable = true;
                        pairs.enable = true;
                    };

                    tabline.nvimBufferline.enable = true;

                    utility.motion.flash-nvim.enable = true;

                    clipboard = {
                        enable = true;
                        providers.wl-copy.enable = true;
                    };

                    options = {
                        clipboard = lib.mkForce "unnamedplus";
                    };

                    extraPackages = with pkgs; [
                        wl-clipboard
                    ];
                };
            };
        };
        noisetorch.enable = true;
    };

    nixpkgs.config = {
        allowUnfree = true;
    };

    # In your home-manager or nixos configuration
    nixpkgs.overlays = [
        (final: prev: {
            openldap = prev.openldap.overrideAttrs (oldAttrs: {
                doCheck = false;
            });
        })
    ];


    # This value determines the NixOS release from which the default
    # settings for stateful data, like file locations and database versions
    # on your system were taken. It‘s perfectly fine and recommended to leave
    # this value at the release version of the first install of this system.
    # Before changing this value read the documentation for this option
    # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
    system.stateVersion = "25.05"; # Did you read the comment?

    nix.settings = {
        experimental-features = [ "nix-command" "flakes" ];

        substituters = [
            "https://hyprland.cachix.org"
            "https://nix-gaming.cachix.org"
            "https://nix-citizen.cachix.org"
        ];

        trusted-substituters = [
            "https://hyprland.cachix.org"
            "https://nix-gaming.cachix.org"
            "https://nix-citizen.cachix.org"
        ];

        trusted-public-keys = [
            "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
            "nix-gaming.cachix.org-1:nbjlureqMbRAxR1gJ/f3hxemL9svXaZF/Ees8vCUUs4="
            "nix-citizen.cachix.org-1:lPMkWc2X8XD4/7YPEEwXKKBg+SVbYTVrAaLA2wQTKCo="
        ];
    };
}
