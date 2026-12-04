{
  callPackage,
  fetchurl,
  kdePackages,
  lib,
  replaceVars,
  runCommand,
}:

let
  lookAndFeelId = (builtins.fromJSON (builtins.readFile ./look-and-feel/metadata.json)).KPlugin.Id;
  decoration = callPackage ../sequoia-decoration { };
  palette = ./color-schemes/MacSequoiaDark.colors;
  colorScheme = lib.removeSuffix ".colors" (builtins.baseNameOf palette);
  defaults = replaceVars ./look-and-feel/contents/defaults {
    inherit colorScheme;
    decorationLibrary = decoration.windowDecoration.library;
    decorationTheme = decoration.windowDecoration.theme;
  };
  wallpaper = fetchurl {
    url = "https://media.512pixels.net/downloads/macos-wallpapers-6k/15-Sequoia-Sunrise.png";
    hash = "sha256-E5+AgiNXZzatCQkb4DYVBprtbRtx8AD4okH43nVUZfM=";
  };
  kdeglobals = runCommand "sequoia-kdeglobals" { nativeBuildInputs = [ kdePackages.kconfig ]; } ''
    iconTheme=$(kreadconfig6 --file "${defaults}" --group kdeglobals --group Icons --key Theme)
    test -n "$iconTheme"

    config="$TMPDIR/kdeglobals"
    install -m644 "${palette}" "$config"
    kwriteconfig6 --file "$config" --group General --key ColorScheme "${colorScheme}"
    kwriteconfig6 --file "$config" --group Icons --key Theme "$iconTheme"
    kwriteconfig6 --file "$config" --group KDE --key AutomaticLookAndFeel false
    kwriteconfig6 --file "$config" --group KDE --key LookAndFeelPackage "${lookAndFeelId}"

    # KConfig rewrites the file without its original copyright header.
    sed '/^\[/,$d' "${palette}" > "$out"
    cat "$config" >> "$out"
  '';
in
runCommand "sequoia-theme" { passthru = { inherit colorScheme decoration kdeglobals; }; } ''
  install -Dm644 ${palette} "$out/share/color-schemes/${colorScheme}.colors"
  install -Dm644 ${./color-schemes/LICENSE} "$out/share/doc/sequoia-theme/LICENSE"
  install -Dm644 ${./color-schemes/README.md} "$out/share/doc/sequoia-theme/README.md"

  install -d "$out/share/plasma/look-and-feel"
  look_and_feel="$out/share/plasma/look-and-feel/${lookAndFeelId}"
  cp -r ${./look-and-feel} "$look_and_feel"
  chmod u+w "$look_and_feel/contents"
  install -m644 ${defaults} "$look_and_feel/contents/defaults"

  package="$out/share/wallpapers/SequoiaSunrise"
  install -Dm644 ${./wallpaper.json} "$package/metadata.json"
  install -d "$package/contents/images"
  ln -s ${wallpaper} "$package/contents/images/3840x2160.png"
''
