{ pkgs }:

let
  inherit (pkgs) lib;
  runtimeTools = with pkgs; [
    coreutils
    iproute2
    iptables
    lsb-release
    net-tools
    procps
  ];
in
pkgs.stdenv.mkDerivation (finalAttrs: {
  pname = "happ";
  version = "4.8.3";
  src = pkgs.fetchurl {
    name = "Happ-4.8.3-x64.deb";
    url = "https://github.com/Happ-proxy/happ-desktop/releases/download/${finalAttrs.version}/Happ.linux.x64.deb";
    hash = "sha256-fGpPZcgdH+u7AKwDbnn7nVGhdFk39tptTV2F6eYt6e0=";
  };

  nativeBuildInputs = with pkgs; [
    autoPatchelfHook
    dpkg
    makeWrapper
  ];
  dontWrapQtApps = true;
  buildInputs = with pkgs; [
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

  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    dpkg -x "$src" .
    mkdir -p "$out/bin" "$out/happ"
    cp -a opt/happ/. "$out/happ/"
    cp -a usr/share "$out/share"
    substituteInPlace "$out/share/applications/Happ.desktop" \
      --replace-fail 'Exec=/opt/happ/bin/Happ' "Exec=$out/bin/happ"

    for executable in Happ happd; do
      wrapProgram "$out/happ/bin/$executable" \
        --prefix LD_LIBRARY_PATH : "$out/happ/lib:${lib.makeLibraryPath [ pkgs.openssl ]}" \
        --prefix PATH : "${lib.makeBinPath runtimeTools}" \
        --set QT_PLUGIN_PATH "$out/happ/lib/plugins" \
        --set QT_QPA_PLATFORM_PLUGIN_PATH "$out/happ/lib/plugins/platforms" \
        --set QML_IMPORT_PATH "$out/happ/lib/qml" \
        --set QML2_IMPORT_PATH "$out/happ/lib/qml" \
        --set-default SSL_CERT_FILE "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt"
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
})
