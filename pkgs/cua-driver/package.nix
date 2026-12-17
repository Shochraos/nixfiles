{
  compatiblePatchelf,
  libx11,
  libxi,
  libxkbcommon,
  pmCuaDriver,
}:
pmCuaDriver.overrideAttrs (previous: {
  nativeBuildInputs = map compatiblePatchelf (previous.nativeBuildInputs or [ ]);
  buildInputs = (previous.buildInputs or [ ]) ++ [
    libx11
    libxi
    libxkbcommon
  ];
})
