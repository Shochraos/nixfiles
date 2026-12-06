{
  autoPatchelfHook,
  fetchFromGitHub,
  fetchurl,
  installShellFiles,
  lib,
  libGL,
  libx11,
  libxcb,
  libxcursor,
  libxi,
  libxkbcommon,
  libxrandr,
  pcsclite,
  stdenv,
  wayland,
}:
let
  version = "0.17.0";
  releases = "https://github.com/framefilter/keyroost/releases";
  repoSrc = fetchFromGitHub {
    owner = "framefilter";
    repo = "keyroost";
    tag = "v${version}";
    hash = "sha256-M9pyk33ovB3+zURWjW+zec9PMBMy/jpN/VDXEU/LL24=";
  };
in
stdenv.mkDerivation (finalAttrs: {
  pname = "keyroost";
  inherit version;

  src = fetchurl {
    url = "${releases}/download/v${finalAttrs.version}/keyroost-v${finalAttrs.version}-linux-x86_64.tar.gz";
    hash = "sha256-3oL2WMkOfUbVs/umhVqGmeNLeKPFapdrsspah2bm+zU=";
  };

  sourceRoot = ".";

  strictDeps = true;
  nativeBuildInputs = [
    autoPatchelfHook
    installShellFiles
  ];
  buildInputs = [
    pcsclite
    stdenv.cc.cc.lib
  ];
  runtimeDependencies = [
    libGL
    libx11
    libxcb
    libxcursor
    libxi
    libxkbcommon
    libxrandr
    wayland
  ];

  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 keyroost keyroostctl -t "$out/bin"
    install -Dm644 "${repoSrc}/packaging/flatpak/io.github.framefilter.keyroost.desktop" -t "$out/share/applications"
    mkdir -p "$out/share/icons"
    cp -r "${repoSrc}/packaging/icons/hicolor" "$out/share/icons/hicolor"
    install -Dm644 "${repoSrc}/udev/70-keyroost-fido.rules" "$out/lib/udev/rules.d/70-keyroost-fido.rules"
    substituteInPlace "$out/lib/udev/rules.d/70-keyroost-fido.rules" --replace-fail ', GROUP="plugdev"' ""
    runHook postInstall
  '';

  postPhases = [ "installDocsPhase" ];
  installDocsPhase = ''
    installShellCompletion --cmd keyroostctl \
      --bash <("$out/bin/keyroostctl" completions bash) \
      --fish <("$out/bin/keyroostctl" completions fish)
    "$out/bin/keyroostctl" manpage "$TMPDIR/man"
    installManPage "$TMPDIR"/man/*.1
  '';

  meta = {
    description = "Vendor-neutral GUI and CLI for managing hardware security keys";
    homepage = "https://github.com/framefilter/keyroost";
    changelog = "${releases}/tag/v${finalAttrs.version}";
    license = with lib.licenses; [
      asl20
      mit
    ];
    mainProgram = "keyroost";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
