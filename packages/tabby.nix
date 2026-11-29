{ lib, pkgs }:

pkgs.stdenv.mkDerivation {
  pname = "tabby";
  inherit (pkgs.obtainium.tabby) src version;
  unpackCmd = ''dpkg-deb -x "$curSrc" source'';

  nativeBuildInputs = with pkgs; [
    autoPatchelfHook
    dpkg
  ];

  buildInputs = with pkgs; [
    alsa-lib
    cups
    gtk3
    libgbm
    libsecret
    nss
    stdenv.cc.cc.lib
    systemdLibs
  ];

  runtimeDependencies = with pkgs; [
    libGL
    libpulseaudio
    vulkan-loader
  ];

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin" "$out/lib"
    mv opt/Tabby "$out/lib/tabby"
    mv usr/share "$out/share"
    ln -s "$out/lib/tabby/tabby" "$out/bin/tabby"
    substituteInPlace "$out/share/applications/tabby.desktop" \
      --replace-fail '/opt/Tabby/tabby --no-sandbox' 'tabby'

    # The serial port plugin ships separate glibc and musl bindings.
    rm "$out/lib/tabby/resources/app.asar.unpacked/node_modules/@serialport/bindings-cpp/prebuilds/linux-x64/node.napi.musl.node"
    runHook postInstall
  '';

  meta = {
    description = "Customizable terminal emulator and SSH client";
    homepage = "https://tabby.sh/";
    license = lib.licenses.mit;
    mainProgram = "tabby";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
