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
      steamvrBin = "${config.users.users.shochraos.home}/.local/share/Steam/steamapps/common/SteamVR/bin";
      vrcompositorLauncher = "${steamvrBin}/linux64/vrcompositor-launcher";

      linkHandler =
        scheme: program:
        pkgs.makeDesktopItem {
          name = "steamvr-${scheme}-handler";
          desktopName = "SteamVR ${scheme} link handler";
          exec = "${lib.getExe config.programs.steam.package.run} ${program} %U";
          noDisplay = true;
          mimeTypes = [ "x-scheme-handler/${scheme}" ];
        };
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

      xdg.mime.defaultApplications = {
        "x-scheme-handler/steamvr" = "steamvr-steamvr-handler.desktop";
        "x-scheme-handler/vrmonitor" = "steamvr-vrmonitor-handler.desktop";
      };

      boot.extraModprobeConfig = "options cfg80211 ieee80211_regdom=DE";

      environment.systemPackages = [
        pkgs.iw
        (linkHandler "steamvr" "${steamvrBin}/linux64/vrurlhandler")
        (linkHandler "vrmonitor" "${steamvrBin}/vrmonitor.sh")
      ];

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
}
