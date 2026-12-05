{
  ayugram-desktop,
  symlinkJoin,
}:

symlinkJoin {
  name = "${ayugram-desktop.name}-telegram-launcher";
  paths = [ ayugram-desktop ];
  inherit (ayugram-desktop) meta;

  postBuild = ''
    desktopFile=share/applications/com.ayugram.desktop.desktop
    rm "$out/$desktopFile"
    substitute "${ayugram-desktop}/$desktopFile" "$out/$desktopFile" \
      --replace-fail 'Name=AyuGram Desktop' 'Name=Telegram' \
      --replace-fail 'Comment=Desktop version of AyuGram - ToS breaking Telegram client' 'Comment=Telegram desktop client' \
      --replace-fail 'Icon=com.ayugram.desktop' 'Icon=org.telegram.desktop' \
      --replace-fail 'Name=Quit AyuGram' 'Name=Quit Telegram'
  '';
}
