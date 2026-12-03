{
  den.aspects.docker = _: {
    nixos =
      { pkgs, ... }:
      {
        virtualisation.docker.enable = true;

        users.groups.docker.members = [ "shochraos" ];

        environment.systemPackages = [ pkgs.docker-compose ];
      };
  };
}
