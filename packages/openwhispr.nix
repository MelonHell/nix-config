{
  lib,
  appimageTools,
  obtainium,
}:

let
  pname = "openwhispr";
  inherit (obtainium.openwhispr) src version;
  contents = appimageTools.extract { inherit pname src version; };
in
appimageTools.wrapType2 {
  inherit pname src version;

  extraPkgs =
    p: with p; [
      kdotool
      wl-clipboard
      wtype
      xdotool
      xclip
      playerctl
      libnotify
      pipewire
      stdenv.cc.cc.lib
    ];

  extraInstallCommands = ''
    install -Dm444 ${contents}/open-whispr.desktop "$out/share/applications/open-whispr.desktop"
    substituteInPlace "$out/share/applications/open-whispr.desktop" \
      --replace-fail 'Exec=AppRun --no-sandbox' 'Exec=openwhispr'
    cp -r ${contents}/usr/share/icons "$out/share/icons"
  '';

  meta = {
    description = "Voice dictation and meeting transcription with local and cloud models";
    homepage = "https://github.com/OpenWhispr/openwhispr";
    license = lib.licenses.mit;
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
  };
}
