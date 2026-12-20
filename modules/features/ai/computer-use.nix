{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (config) assets packageSources;
  compatiblePatchelf = import packageSources.compatiblePatchelf { inherit lib; };

  supportedHyprlandVersion = "0.57.2";
  supportedDriverVersion = "0.76.3";

  pmCuaDriver = pkgs: inputs.hermes-agent.packages.${pkgs.stdenv.hostPlatform.system}.pm-cua-driver;

  pluginSupported =
    pkgs:
    pkgs.hyprland.version == supportedHyprlandVersion
    && (pmCuaDriver pkgs).version == supportedDriverVersion;

  pluginFile = "hyprland/plugins/cua-hyprland-plugin.so";
in
{
  den.aspects.ai-computer-use.nixos =
    { pkgs, ... }:
    {
      services.gnome.at-spi2-core.enable = true;

      host.hyprland.settings = lib.mkIf (pluginSupported pkgs) {
        plugin.cua.enabled = true;
      };

      warnings =
        lib.optional (!pluginSupported pkgs)
          "ai-computer-use: the cua Hyprland plugin is left out because it supports only Hyprland ${supportedHyprlandVersion} with cua-driver ${supportedDriverVersion}, but this host has Hyprland ${pkgs.hyprland.version} and cua-driver ${(pmCuaDriver pkgs).version}. Move the plugin source to the cua tag of the Hermes driver pin and requalify it on the new Hyprland.";
    };

  den.aspects.ai-computer-use.provides.to-users.homeManager =
    {
      config,
      pkgs,
      ...
    }:
    let
      cuaDriver = pkgs.callPackage packageSources.cuaDriver {
        inherit compatiblePatchelf;
        pmCuaDriver = pmCuaDriver pkgs;
      };
      plugin = pkgs.callPackage packageSources.cuaHyprlandPlugin { };
    in
    lib.mkIf (config.home.username == "shochraos") (
      lib.mkMerge [
        {
          home.packages = [ cuaDriver ];

          home.sessionVariables = {
            CUA_DRIVER_RS_ENABLE_WAYLAND = "1";
            CUA_DRIVER_RS_TELEMETRY_ENABLED = "0";
          };
        }
        (lib.mkIf (pluginSupported pkgs) {
          xdg.dataFile.${pluginFile}.source = "${plugin}/lib/lib${plugin.pname}.so";

          wayland.windowManager.hyprland.plugins = [ "${config.xdg.dataHome}/${pluginFile}" ];

          programs.zed-editor.package = pkgs.zed-editor.overrideAttrs (old: {
            patches = (old.patches or [ ]) ++ [ assets.zedWaylandFirstSeatPatch ];
          });
        })
      ]
    );
}
