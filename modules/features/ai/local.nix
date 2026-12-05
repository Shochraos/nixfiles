{ den, ... }:
let
  dataDir = "/var/lib/strata";
  apiKeySecret = "strata/api-key";
  containerKeyPath = "/run/strata-api-key";
in
{
  den.aspects.ai-local = {
    includes = [ den.aspects.docker ];

    nixos =
      { config, lib, ... }:
      let
        hostKeyPath = config.sops.secrets.${apiKeySecret}.path;
      in
      {
        hardware.nvidia-container-toolkit.enable = true;

        sops.secrets.${apiKeySecret} = {
          group = "docker";
          mode = "0440";
        };

        systemd.tmpfiles.rules = [ "d ${dataDir} 0750 root root -" ];

        systemd.services.strata = {
          after = [ "nvidia-container-toolkit-cdi-generator.service" ];
          serviceConfig.Restart = lib.mkForce "no";
        };

        virtualisation.oci-containers = {
          backend = "docker";

          containers.strata = {
            image = "ghcr.io/niko1221/strata:0.2.27-cuda13@sha256:4a887b3c4c39554aa92cea5318de58a15acd87a6743bdb59e5d4733d072ccf34";
            serviceName = "strata";
            autoStart = false;
            ports = [ "127.0.0.1:8080:8080" ];
            volumes = [ "${dataDir}:/data" ];
            devices = [ "nvidia.com/gpu=all" ];
            environment = {
              FAMILY = "qwen4-35b-a3b";
              MODEL = "Balanced";
              CONTEXT = "256k";
              KV = "int8";
              VISION = "off";
              STRATA_SET = "vram-reserve=2048";
              API_KEY_FILE = containerKeyPath;
            };
            extraOptions = [
              "--ulimit=memlock=-1:-1"
              "--shm-size=2g"
              "--stop-timeout=100"
              "--mount=type=bind,source=${hostKeyPath},target=${containerKeyPath},readonly"
            ];
          };
        };

        security.polkit.extraConfig = ''
          polkit.addRule(function (action, subject) {
            if (action.id == "org.freedesktop.systemd1.manage-units" &&
                action.lookup("unit") == "strata.service" &&
                ["start", "stop", "restart"].indexOf(action.lookup("verb")) >= 0 &&
                subject.isInGroup("docker")) {
              return polkit.Result.YES;
            }
          });
        '';
      };
  };
}
