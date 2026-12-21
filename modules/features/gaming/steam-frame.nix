{ config, ... }:
let
  inherit (config) assets;
in
{
  den.aspects.steam-frame.nixos =
    {
      config,
      lib,
      pkgs,
      utils,
      ...
    }:
    let
      vrcompositorLauncher = "${config.users.users.shochraos.home}/.local/share/Steam/steamapps/common/SteamVR/bin/linux64/vrcompositor-launcher";
    in
    {
      host.steam.launchArgs = [ "-vrlinkforceenable" ];

      # Enable after the first dongle pairing, which needs the SteamVR status window visible.
      # Show the hidden window with: hyprctl dispatch 'hl.dsp.workspace.toggle_special("steamvr")'
      # host.hyprland.windowRules = [
      #   {
      #     match = {
      #       class = "^(vrmonitor)$";
      #       title = "^(SteamVR Status)$";
      #     };
      #     suppress_event = "activate activatefocus";
      #     workspace = "special:steamvr silent";
      #   }
      # ];

      environment.sessionVariables.PRESSURE_VESSEL_IMPORT_OPENXR_1_RUNTIMES = "1";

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

      systemd.services.steamvr-cap-sys-nice = {
        description = "Give SteamVR's vrcompositor-launcher the cap_sys_nice its setup checks for";
        wantedBy = [ "multi-user.target" ];
        serviceConfig.Type = "oneshot";
        serviceConfig.ExecStart = utils.escapeSystemdExecArgs [
          "${pkgs.python3}/bin/python3"
          assets.steamvrCapabilitiesScript
          "--user"
          "shochraos"
          "--libcap"
          "${lib.getLib pkgs.libcap}/lib/libcap.so.2"
          vrcompositorLauncher
        ];
      };
      systemd.paths.steamvr-cap-sys-nice = {
        description = "Restore SteamVR launcher capability after installation or replacement";
        wantedBy = [ "multi-user.target" ];
        pathConfig.PathChanged = vrcompositorLauncher;
      };
    };

  den.aspects.steam-frame.provides.to-users.homeManager =
    {
      lib,
      osConfig,
      pkgs,
      ...
    }:
    let
      steamFrameDongle = pkgs.writeShellApplication {
        name = "steam-frame-dongle";
        runtimeInputs = [
          osConfig.networking.networkmanager.package
          pkgs.coreutils
          pkgs.gnugrep
        ];
        text = builtins.readFile assets.steamFrameDongleScript;
      };
    in
    {
      systemd.user.services.steam-frame-dongle = {
        Unit = {
          Description = "Keep the Steam Frame dongle on only while the headset is awake";
          PartOf = [ "graphical-session.target" ];
        };
        Service = {
          ExecStart = lib.getExe steamFrameDongle;
          Restart = "on-failure";
          RestartSec = 5;
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };
    };
}
