{
  kdePackages,
  sessionArtwork,
  stdenvNoCC,
}:

stdenvNoCC.mkDerivation {
  pname = "sequoia-lockscreen";
  inherit (kdePackages.plasma-desktop) version;

  src = "${kdePackages.plasma-desktop}/share/plasma/shells/org.kde.plasma.desktop";
  patches = [ ./lockscreen.patch ];

  installPhase = ''
    runHook preInstall
    shell="$out/share/plasma/shells/org.kde.plasma.desktop"
    mkdir -p "$shell"
    cp -r . "$shell"
    ln -s ${sessionArtwork} "$shell/contents/lockscreen/session"
    runHook postInstall
  '';

  meta = {
    description = "Plasma desktop shell with the Sequoia lock screen artwork";
    inherit (kdePackages.plasma-desktop.meta) license platforms;
  };
}
