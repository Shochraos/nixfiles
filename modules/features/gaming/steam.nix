{ inputs, config, ... }:
let
  inherit (config) assets;
in
{
  den.aspects.gaming.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      protonPackages = inputs.custom-proton-nix.packages.${pkgs.stdenv.hostPlatform.system};
    in
    {
      nixpkgs.overlays = [
        (_: prev: {
          steam-unwrapped = prev.steam-unwrapped.overrideAttrs (_: {
            installTargets = [
              "install-bin"
              "install-docs"
              "install-icons"
              "install-bootstrap"
              "install-desktop"
              "install-appdata"
            ];
          });
        })
      ];

      boot.kernelModules = [ "ntsync" ];

      programs.steam = {
        enable = true;
        package = pkgs.steamWithMillennium.override {
          extraArgs = lib.concatStringsSep " " ([ "-pipewire" ] ++ config.host.steam.launchArgs);
        };
        remotePlay.openFirewall = true;
        extraCompatPackages = [
          protonPackages.proton-cachyos-v3
          protonPackages.dw-proton
        ];
      };
      programs.gamescope = {
        enable = true;
        capSysNice = false;
      };
    };

  den.aspects.gaming.provides.to-users.nixos =
    { lib, pkgs, ... }:
    let
      millenniumColorReseed = pkgs.writeShellApplication {
        name = "millennium-colors-reseed";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.jq
        ];
        text = ''
          config="''${MILLENNIUM_CONFIG:-$HOME/.config/millennium/config.json}"
          theme="simply-dark"

          if [ ! -f "$config" ]; then
            exit 0
          fi

          if ! merged="$(jq --arg theme "$theme" 'if ((.themes.themeColors // {}) | has($theme)) then del(.themes.themeColors[$theme]) else empty end' "$config" 2>/dev/null)"; then
            echo "millennium-colors-reseed: $config is not valid JSON, leaving it untouched" >&2
            exit 0
          fi

          if [ -z "$merged" ]; then
            exit 0
          fi

          scratch="$(mktemp "$config.XXXXXX")"
          printf '%s\n' "$merged" > "$scratch"
          chmod --reference="$config" "$scratch"
          mv "$scratch" "$config"
        '';
      };
    in
    {
      host.matugen.templates.steam = {
        input_path = assets.steamTemplate;
        output_path = "~/.steam/steam/millennium/themes/simply-dark/colors.css";
        post_hook = lib.getExe millenniumColorReseed;
      };

      host.matugen.templates.steam-accents = {
        input_path = assets.steamAccentsTemplate;
        output_path = "~/.steam/steam/millennium/themes/simply-dark/accents.css";
      };
    };

  den.aspects.gaming.provides.to-users.homeManager =
    {
      lib,
      osConfig,
      pkgs,
      ...
    }:
    let
      drsSettings = lib.concatStringsSep "," [
        "ngx_dlss_sr_override=on"
        "ngx_dlss_sr_override_render_preset_selection=render_preset_m"
        "ngx_dlss_rr_override=on"
        "ngx_dlss_rr_override_render_preset_selection=render_preset_f"
      ];

      remotePlayWrapper = pkgs.writeShellApplication {
        name = "remote";
        runtimeInputs = [ pkgs.hyprland ];
        text = ''
          hyprctl dispatch "hl.dsp.focus({ workspace = 1 })" >/dev/null || true
          PROTON_ENABLE_WAYLAND=0 exec "$@"
        '';
      };

    in
    {
      home.packages = [
        remotePlayWrapper
      ];

      home.sessionVariables = {
        PROTON_ENABLE_WAYLAND = "1";
        PROTON_DLSS_UPGRADE = "1";
        PROTON_VKD3D_LOWLATENCY = "1";
        PROTON_DXVK_LOWLATENCY = "1";
        DXVK_FRAME_PACE = "low-latency-vrr";
        VKD3D_FRAME_RATE = "137";
        DXVK_NVAPI_DRS_SETTINGS = drsSettings;
        VKD3D_CONFIG = "descriptor_heap";
      };

      xdg.autostart = {
        entries = lib.optional (builtins.elem "steam" osConfig.host.autostart) "${osConfig.programs.steam.package}/share/applications/steam.desktop";
      };
    };
}
