{
  kdePackages,
  lib,
  replaceVars,
}:

let
  appearance = import ../../home/plasma/appearance.nix { inherit lib; };
  inherit (appearance.metrics) windowFrame;
  buttonAssets = ./. + "/${appearance.scheme.assets.decorationButtons}";
  decorationPatch = replaceVars ./sequoia-decoration.patch {
    titlebarPadding = toString windowFrame.titlebarPadding;
    titlebarButtonDiameter = toString windowFrame.titlebarButtonDiameter;
    titlebarButtonSize = toString windowFrame.titlebarButtonSize;
    titlebarButtonSpacing = toString windowFrame.titlebarButtonSpacing;
  };
  windowDecoration = {
    library = "org.melonhell.sequoia";
    theme = "Sequoia";
  };
in
kdePackages.breeze.overrideAttrs (old: {
  pname = "sequoia-decoration";
  outputs = [ "out" ];
  patches = (old.patches or [ ]) ++ [ decorationPatch ];
  cmakeFlags =
    builtins.filter (flag: !(lib.hasPrefix "-DQt5" flag || lib.hasPrefix "-DKF5" flag)) old.cmakeFlags
    ++ [
      "-DBUILD_QT5=OFF"
      "-DBUILD_CURSOR=OFF"
      "-DBUILD_TESTING=OFF"
    ];
  postPatch = (old.postPatch or "") + ''
    install -Dm644 -t kdecoration/sequoia-assets ${buttonAssets}/{close,minimize,maximize,restore}.svg
  '';
  buildPhase = ''
    runHook preBuild
    cmake --build . --target breezedecoration --parallel "$NIX_BUILD_CORES"
    runHook postBuild
  '';
  installPhase = ''
    runHook preInstall
    cmake --install . --component SequoiaDecoration
    install -Dm644 ${buttonAssets}/LICENSE "$out/share/doc/sequoia-decoration/LICENSE"
    install -Dm644 ${buttonAssets}/README.md "$out/share/doc/sequoia-decoration/README.md"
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
