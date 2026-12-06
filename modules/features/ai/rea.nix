{ config, ... }:
{
  den.aspects.ai-rea.provides.to-users.homeManager =
    { pkgs, ... }:
    {
      home.packages = [ (pkgs.callPackage config.packageSources.rea { }) ];
    };
}
