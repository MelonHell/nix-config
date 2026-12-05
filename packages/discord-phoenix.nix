{
  appimageTools,
  fetchurl,
  lib,
}:

let
  pname = "discord-phoenix";
  version = "0.1.0.2383";
  src = fetchurl {
    url = "https://dl.redeem.saarland/desktop/gef01fa9/linux-x64.AppImage";
    hash = "sha256-fnaAoyiDIgMgkk+hsIZiS0HeIwP44hjSH4ZyP8kW01k=";
  };
  contents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  # Discord loads the VA-API libraries at runtime.
  extraPkgs = p: [ p.libva ];

  extraInstallCommands = ''
    install -Dm444 ${contents}/usr/share/applications/com.discord.libdiscord.desktop \
      "$out/share/applications/com.discord.libdiscord.desktop"
    cp -r ${contents}/usr/share/icons "$out/share/icons"
  '';

  meta = {
    description = "Discord Phoenix desktop client";
    license = lib.licenses.unfree;
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
  };
}
