{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (config) packageSources;
  compatiblePatchelf = import packageSources.compatiblePatchelf { inherit lib; };
in
{
  den.aspects.computer-use.nixos = {
    services.gnome.at-spi2-core.enable = true;
  };

  den.aspects.computer-use.provides.to-users.homeManager =
    {
      lib,
      config,
      pkgs,
      ...
    }:
    let
      cuaDriver = pkgs.callPackage packageSources.cuaDriver {
        inherit compatiblePatchelf;
        pmCuaDriver = inputs.hermes-agent.packages.${pkgs.stdenv.hostPlatform.system}.pm-cua-driver;
      };
    in
    lib.mkIf (config.home.username == "shochraos") {
      home.packages = [ cuaDriver ];

      home.sessionVariables = {
        CUA_DRIVER_RS_ENABLE_WAYLAND = "1";
        CUA_DRIVER_RS_TELEMETRY_ENABLED = "0";
      };
    };
}
