{
  ayugram-desktop,
  symlinkJoin,
  telegram-desktop,
}:

symlinkJoin {
  name = "${ayugram-desktop.name}-telegram-launcher";
  paths = [ ayugram-desktop ];
  inherit (ayugram-desktop) meta;

  postBuild = ''
    desktopFile=share/applications/com.ayugram.desktop.desktop
    icon="$out/share/pixmaps/telegram-launcher.png"
    install -Dm644 "${telegram-desktop.unwrapped.src}/Telegram/Resources/art/icon512.png" "$icon"

    rm "$out/$desktopFile"
    substitute "${ayugram-desktop}/$desktopFile" "$out/$desktopFile" \
      --replace-fail 'Name=AyuGram Desktop' 'Name=Telegram' \
      --replace-fail 'Comment=Desktop version of AyuGram - ToS breaking Telegram client' 'Comment=Telegram desktop client' \
      --replace-fail 'Icon=com.ayugram.desktop' "Icon=$icon" \
      --replace-fail 'Name=Quit AyuGram' 'Name=Quit Telegram'
  '';
}
