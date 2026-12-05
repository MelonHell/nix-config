{
  lib,
  stdenv,
  obtainium,
  autoPatchelfHook,
  dpkg,
  makeWrapper,
  cacert,
  e2fsprogs,
  fontconfig,
  freetype,
  libGL,
  libICE,
  libSM,
  libX11,
  libXext,
  libXi,
  libXtst,
  libgpg-error,
  libxkbcommon,
  qt6,
  openssl,
  coreutils,
  iproute2,
  iptables,
  lsb-release,
  net-tools,
  procps,
}:

let
  runtimeTools = [
    coreutils
    iproute2
    iptables
    lsb-release
    net-tools
    procps
  ];
in
stdenv.mkDerivation {
  pname = "happ";
  inherit (obtainium.happ) src version;
  unpackCmd = ''dpkg-deb -x "$curSrc" source'';

  nativeBuildInputs = [
    autoPatchelfHook
    dpkg
    makeWrapper
  ];
  dontWrapQtApps = true;
  buildInputs = [
    stdenv.cc.cc.lib
    e2fsprogs
    fontconfig
    freetype
    libGL
    libICE
    libSM
    libX11
    libXext
    libXi
    libXtst
    libgpg-error
    libxkbcommon
    qt6.qtwayland
    openssl
  ];

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin"
    mv opt/happ "$out/happ"
    mv usr/share "$out/share"
    substituteInPlace "$out/share/applications/Happ.desktop" \
      --replace-fail 'Exec=/opt/happ/bin/Happ' "Exec=$out/bin/happ"

    for executable in Happ happd; do
      wrapProgram "$out/happ/bin/$executable" \
        --prefix LD_LIBRARY_PATH : "$out/happ/lib:${lib.makeLibraryPath [ openssl ]}" \
        --prefix PATH : "${lib.makeBinPath runtimeTools}" \
        --set QT_PLUGIN_PATH "$out/happ/lib/plugins" \
        --set QT_QPA_PLATFORM_PLUGIN_PATH "$out/happ/lib/plugins/platforms" \
        --set QML_IMPORT_PATH "$out/happ/lib/qml" \
        --set QML2_IMPORT_PATH "$out/happ/lib/qml" \
        --set-default SSL_CERT_FILE "${cacert}/etc/ssl/certs/ca-bundle.crt"
    done
    ln -s ../happ/bin/Happ "$out/bin/happ"
    runHook postInstall
  '';

  preFixup = ''
    addAutoPatchelfSearchPath "$out/happ/lib"
  '';

  meta = {
    description = "Happ Proxy Utility";
    homepage = "https://github.com/Happ-proxy/happ-desktop";
    license = lib.licenses.unfree;
    mainProgram = "happ";
    platforms = [ "x86_64-linux" ];
  };
}
