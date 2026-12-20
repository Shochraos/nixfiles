{
  den.aspects.azazel.nixos =
    {
      lib,
      ...
    }:
    let
      lua = lib.generators.mkLuaInline;
    in
    {
      system.stateVersion = "25.05";

      services.scx-loader.config.scheds.scx_bpfland.auto_mode = [ "--primary-domain=performance" ];
      systemd.targets = {
        "suspend".enable = false;
        "hibernate".enable = false;
        "hybrid-sleep".enable = false;
        "suspend-then-hibernate".enable = false;
      };

      host.lact.gpus."10DE:2684-1458:40E4-0000:01:00.0" = {
        fan_control_enabled = true;
        fan_control_settings = {
          mode = "curve";
          static_speed = 0.3;
          temperature_key = "edge";
          interval_ms = 500;
          spindown_delay_ms = 5000;
          change_threshold = 5;
          auto_threshold = 50;
          curve = {
            "40" = 0.3;
            "60" = 0.35;
            "70" = 0.4;
            "80" = 0.6;
            "85" = 1.0;
          };
        };
      };

      boot.kernelParams = [ "nvme_core.default_ps_max_latency_us=0" ];
      networking.networkmanager.settings.connection-enp14s0 = {
        match-device = "interface-name:enp14s0";
        "ethernet.wake-on-lan" = 64;
      };
      services.openssh.enable = true;
      networking.firewall.interfaces."en+".allowedTCPPorts = [ 22 ];
      users.users.shochraos.openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIC71dT73gYzQ5zQz0hAeqC6XccOcBmBxGh9Fk2xztTb6 hermes-gateway"
      ];

      host.autostart = [
        "discord"
        "hermes"
        "jellyfin"
        "spotifast"
        "steam"
      ];

      host.hyprland = {
        input = {
          accel_profile = "flat";
        };
        settings = {
          misc = {
            exit_window_retains_fullscreen = true;
            vrr = 2;
          };
        };
        windowRules = [
          {
            match = {
              class = "^(zen-beta)$";
            };
            workspace = "3 silent";
          }
          {
            match = {
              class = "^(discord)$";
            };
            workspace = "3 silent";
          }
          {
            match = {
              class = "^(hermes)$";
            };
            workspace = "2 silent";
          }
          {
            match = {
              class = "^(spotifast)$";
            };
            workspace = "4 silent";
          }
          {
            match = {
              class = "^(steam)$";
            };
            workspace = "4 silent";
          }
          {
            match = {
              class = "^(steam)$";
              title = "^$";
            };
            workspace = "unset";
          }
          {
            match = {
              class = "^(steam_app_.*|gamescope)$";
            };
            workspace = "1 silent";
            center = true;
            fullscreen = true;
          }
          {
            match = {
              class = "^(steam)$";
              title = "^(Steam Settings)$";
            };
            float = true;
          }
          {
            match = {
              class = "^(steam_app_2996787621)$";
              title = "^$";
            };
            suppress_event = "activate activatefocus fullscreen maximize fullscreenoutput";
            no_focus = true;
            workspace = "special:endfieldghost silent";
          }
          {
            match = {
              class = "^(explorer.exe)$";
              title = "^$";
            };
            suppress_event = "activate activatefocus fullscreen maximize fullscreenoutput";
            no_focus = true;
            workspace = "special:endfieldghost silent";
          }
          {
            match = {
              class = "^(XTerm)$";
            };
            float = true;
          }
        ];
        keybinds = [
          {
            _args = [
              "mouse:276"
              (lua "hl.dsp.focus({ workspace = 'm-1' })")
            ];
          }
          {
            _args = [
              "mouse:275"
              (lua "hl.dsp.focus({ workspace = 'm+1' })")
            ];
          }
        ];
      };

      host.outputs."HDMI-A-1" = {
        primary = true;
        hdr = true;
        bitdepth = 10;
        mode = "3840x2160@143.988";
        position = "0x1440";
        scale = "1";
        workspaces = [
          1
          2
        ];
      };

      host.outputs."DP-1" = {
        bitdepth = 10;
        mode = "3440x1440@144.000";
        position = "201x0";
        scale = "1";
        workspaces = [
          3
          4
        ];
      };

      host.audio.equalizers.dx3 = {
        target = {
          "api.alsa.card.name" = "DX3 Pro+";
        };
        preamp = -5.0;
        default = "arya-organic";
        presets = {
          flat.bands = [ ];
          arya-organic.bands = [
            {
              type = "bq_lowshelf";
              freq = 105.0;
              gain = 4.3;
              q = 0.7;
            }
            {
              type = "bq_peaking";
              freq = 89.0;
              gain = -2.6;
              q = 0.82;
            }
            {
              type = "bq_highshelf";
              freq = 10000.0;
              gain = -4.5;
              q = 0.7;
            }
          ];
        };
      };

      host.dms = {
        barConfigs = [
          {
            transparency = 1;
            barInsetPadding = 15;

            island = true;
            islandNotch = true;
            islandSatelliteBackground = true;
            islandNotificationPopups = true;
            islandHomeLayout = [
              {
                id = "launcherButton";
                enabled = true;
                launcherLogoMode = "os";
                launcherLogoColorOverride = "primary";
              }
              {
                id = "media";
                enabled = true;
              }
              {
                id = "spacer";
                enabled = true;
                size = 5;
              }
              {
                id = "clock";
                enabled = true;
              }
              {
                id = "notificationButton";
                enabled = true;
              }
              {
                id = "clipboard";
                enabled = true;
              }
            ];

            leftWidgets = [
              {
                id = "workspaceSwitcher";
                enabled = true;
              }
              {
                id = "spacer";
                enabled = true;
                size = 5;
              }
              {
                id = "gamechatMix";
                enabled = true;
              }
            ];

            rightWidgets = [
              {
                id = "dankKDEConnect";
                enabled = true;
              }
              {
                id = "spacer";
                enabled = true;
                size = 5;
              }
              {
                id = "systemTray";
                enabled = true;
              }
              {
                id = "controlCenterButton";
                enabled = true;
              }
            ];
          }
        ];

        dashCards = [
          {
            id = "sysmon";
            instanceId = "gpu";
            w = 3;
            h = 1;
            col = 0;
            row = 2;
            config = {
              style = "ring";
              metrics = [
                {
                  device = "gpu:0000:01:00.0";
                  vals = [
                    "usage"
                    "temp"
                    "power"
                  ];
                }
              ];
            };
          }
        ];
      };

      host.keepassxc.settings.Security = {
        LockDatabaseIdle = false;
        LockDatabaseScreenLock = false;
      };
    };

  den.aspects.azazel.provides.to-users.homeManager =
    { lib, pkgs, ... }:
    let
      xwaylandPrimary = pkgs.writeShellApplication {
        name = "xwayland-primary";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.gnugrep
          pkgs.xrandr
        ];
        text = ''
          output="$1"
          for _ in $(seq 20); do
            xrandr --output "$output" --primary 2>/dev/null || true
            state="$(xrandr --query 2>/dev/null)" || state=""
            if grep -q "^$output connected primary " <<<"$state"; then
              exit 0
            fi
            sleep 0.5
          done
          echo "xwayland-primary: output $output did not become primary" >&2
          exit 1
        '';
      };

      setPrimary = ''hl.exec_cmd("${lib.getExe xwaylandPrimary} HDMI-A-1")'';
    in
    {
      home.stateVersion = "25.05";

      wayland.windowManager.hyprland.extraConfig = ''
        hl.on("hyprland.start", function()
          ${setPrimary}
        end)
        hl.on("monitor.layout_changed", function()
          ${setPrimary}
        end)
      '';
    };
}
