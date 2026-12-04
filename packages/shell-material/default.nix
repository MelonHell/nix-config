{
  stdenv,
  cmake,
  qt6,
  kdePackages,
}:
stdenv.mkDerivation {
  pname = "new-ui-shell-material";
  version = "1";
  src = ./.;
  nativeBuildInputs = [ cmake ];
  buildInputs = [
    qt6.qtdeclarative
    kdePackages.kwindowsystem
  ];
  dontWrapQtApps = true;
}
