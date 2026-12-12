{
  den.aspects.home-assistant.nixos =
    { config, pkgs, ... }:
    let
      inherit (config.services.home-assistant) configDir;
    in
    {
      sops.secrets = {
        "mac/azazel" = { };
        "mac/lgtv" = { };
      };

      sops.templates."home-assistant-secrets.yaml" = {
        owner = "hass";
        group = "hass";
        mode = "0400";
        restartUnits = [ "home-assistant.service" ];
        content = ''
          azazel_mac: ${config.sops.placeholder."mac/azazel"}
          lgtv_mac: ${config.sops.placeholder."mac/lgtv"}
        '';
      };

      systemd.tmpfiles.rules = [
        "L+ ${configDir}/secrets.yaml - - - - ${config.sops.templates."home-assistant-secrets.yaml".path}"
        "f ${configDir}/scripts.yaml 0640 hass hass - {}"
      ];

      services.home-assistant = {
        enable = true;

        extraComponents = [
          "default_config"
          "met"
          "wake_on_lan"
        ];

        customLovelaceModules = with pkgs.home-assistant-custom-lovelace-modules; [
          mushroom
        ];

        config = {
          default_config = { };
          wake_on_lan = { };

          "script nixos" = {
            wake_azazel_and_lgtv = {
              alias = "Wake Azazel & LGTV";
              icon = "mdi:power";
              sequence = [
                {
                  action = "wake_on_lan.send_magic_packet";
                  data = {
                    mac = "!secret azazel_mac";
                    broadcast_address = "192.168.20.2";
                  };
                }
                {
                  action = "wake_on_lan.send_magic_packet";
                  data = {
                    mac = "!secret lgtv_mac";
                    broadcast_address = "192.168.30.6";
                  };
                }
              ];
            };
          };
          "script ui" = "!include scripts.yaml";

          lovelace.dashboards.nixos-lovelace = {
            mode = "yaml";
            filename = "ui-lovelace.yaml";
            title = "Home";
            icon = "mdi:view-dashboard";
            show_in_sidebar = true;
          };

          frontend.themes.obsidian_dark = {
            primary-color = "#7aa2f7";
            accent-color = "#bb9af7";
            primary-background-color = "#0f1117";
            secondary-background-color = "#161922";
            card-background-color = "#1a1e29";
            ha-card-background = "#1a1e29";
            ha-card-border-radius = "14px";
            ha-card-border-width = "1px";
            ha-card-border-color = "#282e3e";
            primary-text-color = "#e5e9f0";
            secondary-text-color = "#9aa5ce";
            disabled-text-color = "#565f89";
            divider-color = "#282e3e";
            sidebar-background-color = "#0f1117";
            sidebar-text-color = "#c0caf5";
            sidebar-selected-icon-color = "#7aa2f7";
            sidebar-selected-text-color = "#7aa2f7";
            app-header-background-color = "#0f1117";
            app-header-text-color = "#e5e9f0";
            mush-rgb-blue = "122, 162, 247";
            mush-rgb-green = "158, 206, 106";
            mush-rgb-red = "247, 118, 142";
            mush-card-primary-font-weight = "600";
          };
        };

        lovelaceConfig = {
          title = "Home";
          views = [
            {
              title = "Main";
              type = "sections";
              max_columns = 3;
              sections = [
                {
                  type = "grid";
                  cards = [
                    {
                      type = "custom:mushroom-title-card";
                      title = "Desktop";
                      subtitle = "Wake-on-LAN";
                    }
                    {
                      type = "custom:mushroom-template-card";
                      primary = "Wake Azazel & LGTV";
                      secondary = "Send Wake-on-LAN packets";
                      icon = "mdi:power";
                      icon_color = "blue";
                      tap_action = {
                        action = "perform-action";
                        perform_action = "script.wake_azazel_and_lgtv";
                      };
                    }
                  ];
                }
              ];
            }
          ];
        };
      };
    };
}
