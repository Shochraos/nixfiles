{ lib, den, ... }:
{
  den.aspects.reverse_proxy.includes = [ den.aspects.certificates ];
  den.aspects.reverse_proxy.nixos =
    { config, ... }:
    let
      sites = {
        # DNS
        dns1 = "http://127.0.0.1:3000";
        dns2 = "http://192.168.10.254:3000";

        # Services
        home = "http://127.0.0.1:8123";

        # Hosts
        fritz = "http://192.168.178.1:80";
        unraid = "http://192.168.10.2:80";
        unifi = "https://192.168.1.1:443";
        glasstop = "http://192.168.30.6:8080";

        # Containers
        attic = "http://192.168.10.2:8085";
        autobrr = "http://192.168.10.2:7474";
        cloud = "http://192.168.10.2:8666";
        fylgja = "http://192.168.10.2:8081";
        hermes = "http://192.168.10.2:9119";
        immich = "http://192.168.10.2:2283";
        jellyfin = "http://192.168.10.2:8096";
        komga = "http://192.168.10.2:25600";
        prowlarr = "http://192.168.10.2:9696";
        qui = "http://192.168.10.2:7476";
        stash = "http://192.168.10.2:9999";
        usenet = "http://192.168.10.2:8080";
      };
      pathSites = {
        radarr = {
          anime = "http://192.168.10.2:7878";
          german = "http://192.168.10.2:7879";
          movies = "http://192.168.10.2:7880";
        };
        sonarr = {
          anime = "http://192.168.10.2:8989";
          german = "http://192.168.10.2:8990";
          tv = "http://192.168.10.2:8991";
        };
      };
      unrestrictedSites = [ "jellyfin" ];
      insecureTlsSites = [ "unifi" ];
      allowedClientRanges = [
        "192.168.2.0/24"
        "192.168.10.0/24"
        "192.168.20.0/24"
        "fdba:457d:2cbe:2::/64"
        "fdba:457d:2cbe:10::/64"
        "fdba:457d:2cbe:20::/64"
      ];
      destinations = lib.attrValues sites ++ lib.concatMap lib.attrValues (lib.attrValues pathSites);
      hasScheme =
        destination: lib.hasPrefix "http://" destination || lib.hasPrefix "https://" destination;
      accessGuard =
        site:
        lib.optionalString (!(builtins.elem site unrestrictedSites)) ''
          @denied not remote_ip ${lib.concatStringsSep " " allowedClientRanges}
          respond @denied "Forbidden" 403
        '';
      reverseProxy =
        site: arguments:
        if builtins.elem site insecureTlsSites then
          ''
            reverse_proxy ${arguments} {
              header_up Host {hostport}
              transport http {
                tls_insecure_skip_verify
              }
            }
          ''
        else
          ''
            reverse_proxy ${arguments}
          '';
      virtualHost = site: extraConfig: {
        hostName = "https://${site}.{$CADDY_HOME_DOMAIN}";
        useACMEHost = "home";
        logFormat = "output discard";
        inherit extraConfig;
      };
    in
    {
      assertions = [
        {
          assertion = lib.all hasScheme destinations;
          message = "reverse_proxy: destinations must start with http:// or https://: ${
            lib.concatStringsSep ", " (lib.filter (destination: !hasScheme destination) destinations)
          }";
        }
      ];
      sops.templates."caddy.env" = {
        content = ''
          CADDY_HOME_DOMAIN=${config.sops.placeholder."network/home-domain"}
        '';
        mode = "0400";
        restartUnits = [ "caddy.service" ];
      };
      services.caddy = {
        enable = true;
        openFirewall = true;
        environmentFile = config.sops.templates."caddy.env".path;
        globalConfig = ''
          auto_https disable_certs
        '';
        virtualHosts =
          lib.mapAttrs (
            site: destination: virtualHost site (accessGuard site + reverseProxy site destination)
          ) sites
          // lib.mapAttrs (
            site: paths:
            virtualHost site ''
              route {
                ${accessGuard site}
                redir / /anime/ 302
                ${lib.concatStrings (
                  lib.mapAttrsToList (path: destination: ''
                    @${path} path /${path} /${path}/*
                    ${reverseProxy site "@${path} ${destination}"}
                  '') paths
                )}
                respond 404
              }
            ''
          ) pathSites;
      };
    };
}
