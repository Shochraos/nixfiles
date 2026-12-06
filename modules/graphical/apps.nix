{ config, ... }:
let
  inherit (config) packageSources;
in
{
  den.aspects.apps = {
    nixos =
      { pkgs, ... }:
      {
        services.pcscd.enable = true;
        services.udev.packages = [ (pkgs.callPackage packageSources.keyroost { }) ];
      };

    provides.to-users.homeManager =
      {
        pkgs,
        osConfig,
        ...
      }:
      let
        spotifastPkg = pkgs.spotifast;
      in
      {
        home.packages = [
          spotifastPkg
          #pkgs.libreoffice-qt-stable
          pkgs.apostrophe
          pkgs.pdfarranger
          pkgs.kdePackages.filelight
          pkgs.gnome-text-editor
          pkgs.loupe
          pkgs.evince
          pkgs.otpclient
          (pkgs.callPackage packageSources.keyroost { })
          (pkgs.callPackage packageSources.token2KeyManager { })
        ];

        home.file = {
          ".local/share/fonts/NotoSansCJK-Regular.ttc".source = "${
            pkgs.noto-fonts-cjk-sans.override { static = true; }
          }/share/fonts/opentype/noto-cjk/NotoSansCJK-Regular.ttc";
        };

        xdg.autostart.entries =
          let
            desktopEntries = {
              spotifast = "${spotifastPkg}/share/applications/spotifast.desktop";
            };
          in
          map (name: desktopEntries.${name}) (
            builtins.filter (name: desktopEntries ? ${name}) osConfig.host.autostart
          );

      };
  };
}
