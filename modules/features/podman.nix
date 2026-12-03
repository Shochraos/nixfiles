{
  den.aspects.podman = _: {
    nixos =
      { pkgs, ... }:
      {
        virtualisation.podman = {
          enable = true;
          dockerCompat = true;
          dockerSocket.enable = true;
        };

        users.groups.podman.members = [ "shochraos" ];

        environment.systemPackages = [ pkgs.docker-compose ];
      };
  };
}
