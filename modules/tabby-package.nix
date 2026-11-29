{
  appimageTools,
  fetchurl,
  lib,
}:

let
  pname = "tabby";
  version = "1.0.238";
  src = fetchurl {
    url = "https://github.com/Eugeny/tabby/releases/download/v${version}/tabby-${version}-linux-x64.AppImage";
    hash = "sha256-ee+3c/70X5fNO+IApwy53GkPzvjW+qLbwpZ5qo9ofYU=";
  };
  contents = appimageTools.extractType2 { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraInstallCommands = ''
    install -Dm644 ${contents}/tabby.desktop "$out/share/applications/tabby.desktop"
    substituteInPlace "$out/share/applications/tabby.desktop" --replace-fail 'Exec=AppRun ' 'Exec=tabby '
    cp -r ${contents}/usr/share/icons "$out/share/"
  '';

  meta = {
    description = "Customizable terminal emulator and SSH client";
    homepage = "https://tabby.sh/";
    license = lib.licenses.mit;
    mainProgram = "tabby";
    platforms = [ "x86_64-linux" ];
  };
}
