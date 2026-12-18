{
  lib,
  buildGoModule,
  fetchFromGitHub,
}:
buildGoModule (finalAttrs: {
  pname = "dux-icons";
  version = "0.4.1";

  src = fetchFromGitHub {
    owner = "duxlabs-dev";
    repo = "dux-icons";
    tag = "v${finalAttrs.version}";
    hash = "sha256-pk7xG/0TcMDip2FcEYP6+FY/Q+8uKMUlZ1EWKPE0lpQ=";
  };

  vendorHash = null;

  subPackages = [ "cmd/dux-icons" ];

  ldflags = [
    "-s"
    "-w"
  ];

  meta = {
    description = "Icon theme generated from Material colors, framing every app icon on a themed tile";
    homepage = "https://github.com/duxlabs-dev/dux-icons";
    license = lib.licenses.mit;
    mainProgram = "dux-icons";
    platforms = lib.platforms.linux;
  };
})
