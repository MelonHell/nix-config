{
  stdenv,
  cmake,
  qt6,
  kdePackages,
}:
stdenv.mkDerivation {
  pname = "new-ui-application-launcher";
  version = "1";
  src = ./.;
  nativeBuildInputs = [ cmake ];
  buildInputs = [
    qt6.qtdeclarative
    kdePackages.kio
    kdePackages.kservice
  ];
  dontWrapQtApps = true;
}
