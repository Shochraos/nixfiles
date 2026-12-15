{ config, lib, ... }:
let
  inherit (config) assets;
  lua = lib.generators.mkLuaInline;

  gameInputFor =
    pkgs:
    pkgs.writeShellApplication {
      name = "game-input";
      runtimeInputs = [
        pkgs.coreutils
        pkgs.dotool
        pkgs.hyprland
        pkgs.jq
        pkgs.systemd
      ];
      text = builtins.readFile assets.gameInputScript;
    };
in
{
  den.aspects.ai-game-input.nixos =
    { pkgs, ... }:
    let
      gameInput = gameInputFor pkgs;
      systemctl = lib.getExe' pkgs.systemd "systemctl";
    in
    {
      host.hyprland.keybinds = [
        {
          _args = [
            "SUPER + SHIFT + Escape"
            (lua "hl.dsp.exec_cmd('${lib.getExe gameInput} release-all; ${systemctl} --user stop dotoold.service')")
            {
              locked = true;
              dont_inhibit = true;
            }
          ];
        }
      ];
    };

  den.aspects.ai-game-input.provides.to-users.homeManager =
    {
      config,
      osConfig,
      pkgs,
      ...
    }:
    lib.mkIf (config.home.username == "shochraos") {
      home.packages = [ (gameInputFor pkgs) ];

      systemd.user.services.dotoold = {
        Unit = {
          Description = "dotool input daemon for game-input";
          PartOf = [ "graphical-session.target" ];
        };

        Service = {
          Type = "simple";
          ExecStart = lib.getExe' pkgs.dotool "dotoold";
          Environment = [
            "DOTOOL_PIPE=%t/dotool-pipe"
            "DOTOOL_XKB_LAYOUT=${osConfig.services.xserver.xkb.layout}"
            "DOTOOL_XKB_VARIANT=${osConfig.services.xserver.xkb.variant}"
            "PATH=${
              lib.makeBinPath [
                pkgs.coreutils
                pkgs.procps
              ]
            }"
          ];
          Restart = "on-failure";
        };

        Install = {
          WantedBy = [ "graphical-session.target" ];
        };
      };
    };
}
