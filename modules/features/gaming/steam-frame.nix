{ inputs, ... }:
{
  den.aspects.steam-frame.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      framePackages = inputs.frame-shell.packages.${pkgs.stdenv.hostPlatform.system};
    in
    {
      imports = [ inputs.frame-shell.nixosModules.host ];

      services.frame-shell = {
        enable = true;
        inputUsers = [ "shochraos" ];
        steamPackage = config.programs.steam.package;
        settings.openvr-compat-path = "${framePackages.xrizer}/lib/xrizer";
      };

      boot.extraModprobeConfig = "options cfg80211 ieee80211_regdom=DE";

      environment.systemPackages = [ pkgs.iw ];

      services.udev.extraRules = ''
        ACTION=="add", SUBSYSTEM=="net", ATTRS{idVendor}=="28de", ATTRS{idProduct}=="2432", RUN+="${lib.getExe' pkgs.iw "iw"} dev $name set power_save off"
      '';

      security.pam.loginLimits = [
        {
          domain = "shochraos";
          item = "rtprio";
          type = "-";
          value = 95;
        }
      ];
    };
}
