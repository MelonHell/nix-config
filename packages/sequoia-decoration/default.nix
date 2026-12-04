{
  kdePackages,
  lib,
}:

let
  windowDecoration = {
    library = "org.melonhell.sequoia";
    theme = "Sequoia";
  };
in
kdePackages.breeze.overrideAttrs (old: {
  pname = "sequoia-decoration";
  outputs = [ "out" ];
  patches = (old.patches or [ ]) ++ [ ./sequoia-decoration.patch ];
  cmakeFlags =
    builtins.filter (flag: !(lib.hasPrefix "-DQt5" flag || lib.hasPrefix "-DKF5" flag)) old.cmakeFlags
    ++ [
      "-DBUILD_QT5=OFF"
      "-DBUILD_CURSOR=OFF"
      "-DBUILD_TESTING=OFF"
    ];
  postPatch = (old.postPatch or "") + ''
    cp -r ${./assets} kdecoration/sequoia-assets
  '';
  buildPhase = ''
    runHook preBuild
    cmake --build . --target breezedecoration --parallel "$NIX_BUILD_CORES"
    runHook postBuild
  '';
  installPhase = ''
    runHook preInstall
    cmake --install . --component SequoiaDecoration
    install -Dm644 ${./assets/LICENSE} "$out/share/doc/sequoia-decoration/LICENSE"
    install -Dm644 ${./assets/README.md} "$out/share/doc/sequoia-decoration/README.md"
    runHook postInstall
  '';
  postInstall = "";
  dontWrapQtApps = true;
  passthru = (old.passthru or { }) // {
    inherit windowDecoration;
  };
  meta = builtins.removeAttrs old.meta [ "mainProgram" ] // {
    description = "Breeze window decoration with Sequoia titlebar buttons";
  };
})
