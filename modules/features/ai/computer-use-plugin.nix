{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (config) packageSources;

  supportedHyprlandVersion = "0.57.2";
  supportedDriverVersion = "0.52.0";

  driverVersion =
    pkgs: inputs.hermes-agent.packages.${pkgs.stdenv.hostPlatform.system}.pm-cua-driver.version;

  supported =
    pkgs:
    pkgs.hyprland.version == supportedHyprlandVersion && driverVersion pkgs == supportedDriverVersion;

  pluginFile = "hyprland/plugins/cua-hyprland-plugin.so";
in
{
  den.aspects.computer-use-plugin.nixos =
    { pkgs, ... }:
    {
      host.hyprland.settings = lib.mkIf (supported pkgs) {
        plugin.cua.enabled = true;
      };

      warnings =
        lib.optional (!supported pkgs)
          "computer-use-plugin: the cua Hyprland plugin is left out because it supports only Hyprland ${supportedHyprlandVersion} with cua-driver ${supportedDriverVersion}, but this host has Hyprland ${pkgs.hyprland.version} and cua-driver ${driverVersion pkgs}. Move the plugin source to the cua tag of the Hermes driver pin and requalify it on the new Hyprland.";
    };

  den.aspects.computer-use-plugin.provides.to-users.homeManager =
    {
      config,
      pkgs,
      ...
    }:
    let
      plugin = pkgs.callPackage packageSources.cuaHyprlandPlugin { };
    in
    lib.mkIf (config.home.username == "shochraos" && supported pkgs) {
      xdg.dataFile.${pluginFile}.source = "${plugin}/lib/lib${plugin.pname}.so";

      wayland.windowManager.hyprland.plugins = [ "${config.xdg.dataHome}/${pluginFile}" ];
    };
}
