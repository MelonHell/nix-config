{
  fetchurl,
  kdePackages,
  runCommand,
}:

let
  lookAndFeelId = (builtins.fromJSON (builtins.readFile ./look-and-feel/metadata.json)).KPlugin.Id;
  wallpaper = fetchurl {
    url = "https://media.512pixels.net/downloads/macos-wallpapers-6k/15-Sequoia-Sunrise.png";
    hash = "sha256-E5+AgiNXZzatCQkb4DYVBprtbRtx8AD4okH43nVUZfM=";
  };
  kdeglobals = runCommand "sequoia-kdeglobals" { nativeBuildInputs = [ kdePackages.kconfig ]; } ''
    defaults=${./look-and-feel/contents/defaults}
    colorScheme=$(kreadconfig6 --file "$defaults" --group kdeglobals --group General --key ColorScheme)
    iconTheme=$(kreadconfig6 --file "$defaults" --group kdeglobals --group Icons --key Theme)
    test -n "$iconTheme"

    palette="${kdePackages.breeze}/share/color-schemes/$colorScheme.colors"
    config="$TMPDIR/kdeglobals"
    install -m644 "$palette" "$config"
    kwriteconfig6 --file "$config" --group Icons --key Theme "$iconTheme"
    kwriteconfig6 --file "$config" --group KDE --key AutomaticLookAndFeel false
    kwriteconfig6 --file "$config" --group KDE --key LookAndFeelPackage "${lookAndFeelId}"

    # KConfig rewrites the file without its original copyright header.
    sed '/^\[/,$d' "$palette" > "$out"
    cat "$config" >> "$out"
  '';
in
runCommand "sequoia-theme" { passthru = { inherit kdeglobals; }; } ''
  install -d "$out/share/plasma/look-and-feel"
  cp -r ${./look-and-feel} "$out/share/plasma/look-and-feel/${lookAndFeelId}"

  package="$out/share/wallpapers/SequoiaSunrise"
  install -Dm644 ${./wallpaper.json} "$package/metadata.json"
  install -d "$package/contents/images"
  ln -s ${wallpaper} "$package/contents/images/3840x2160.png"
''
