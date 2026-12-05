{
  callPackage,
  fetchurl,
  kdePackages,
  lib,
  plasma-manager,
  replaceVars,
  runCommand,
}:

let
  lookAndFeelId = (builtins.fromJSON (builtins.readFile ./look-and-feel/metadata.json)).KPlugin.Id;
  plasmaStyle = (builtins.fromJSON (builtins.readFile ./plasma-style/metadata.json)).KPlugin.Id;
  cursorTheme = "macOS";
  iconTheme = "WhiteSur-dark";
  decoration = callPackage ../sequoia-decoration { };
  activeHeader = "363635";
  inactiveHeader = "2A2A28";
  activeTitle = "B6B6B7";
  inactiveTitle = "787878";
  toRgb =
    hex:
    lib.concatMapStringsSep "," (offset: toString (lib.fromHexString (builtins.substring offset 2 hex)))
      [
        0
        2
        4
      ];
  paletteSource = ./color-schemes/MacSequoiaDark.colors;
  colorScheme = lib.removeSuffix ".colors" (builtins.baseNameOf paletteSource);
  palette = replaceVars paletteSource {
    activeHeaderRgb = toRgb activeHeader;
    inactiveHeaderRgb = toRgb inactiveHeader;
    activeTitleRgb = toRgb activeTitle;
    inactiveTitleRgb = toRgb inactiveTitle;
  };
  regularFont = {
    family = "SF Pro Text";
    pointSize = 10;
  };
  fonts = {
    general = regularFont;
    menu = regularFont;
    toolbar = regularFont;
    small = regularFont // {
      pointSize = 8;
    };
    fixedWidth = {
      family = "SF Mono";
      pointSize = 10;
      fixedPitch = true;
    };
    windowTitle = {
      family = "SF Pro Display";
      pixelSize = 14;
      weight = "bold";
    };
  };
  gtkTheme = callPackage ../sequoia-gtk { inherit palette; };
  gtkSettings = {
    gtk-theme-name = gtkTheme.themeName;
    gtk-icon-theme-name = iconTheme;
    gtk-cursor-theme-name = cursorTheme;
    gtk-decoration-layout = ":minimize,maximize,close";
    gtk-font-name = "${fonts.general.family} ${toString fonts.general.pointSize}";
    gtk-application-prefer-dark-theme = true;
  };
  gtkDconfSettings = {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
      cursor-theme = gtkSettings.gtk-cursor-theme-name;
      gtk-theme = gtkSettings.gtk-theme-name;
      icon-theme = gtkSettings.gtk-icon-theme-name;
      font-name = gtkSettings.gtk-font-name;
      monospace-font-name = "${fonts.fixedWidth.family} ${toString fonts.fixedWidth.pointSize}";
    };
    "org/gnome/desktop/wm/preferences".button-layout = gtkSettings.gtk-decoration-layout;
  };
  inherit (import "${plasma-manager}/lib/qfont.nix" { inherit lib; }) fontToString;
  fontConfig = lib.generators.toINI { } {
    General = {
      font = fontToString fonts.general;
      fixed = fontToString fonts.fixedWidth;
      smallestReadableFont = fontToString fonts.small;
      toolBarFont = fontToString fonts.toolbar;
      menuFont = fontToString fonts.menu;
    };
    WM.activeFont = fontToString fonts.windowTitle;
  };
  kvantumConfig = ./kvantum/MacSequoiaDark.kvconfig;
  kvantumTheme = lib.removeSuffix ".kvconfig" (builtins.baseNameOf kvantumConfig);
  kvantumSvg = replaceVars (./kvantum + "/${kvantumTheme}.svg") {
    inherit activeHeader inactiveHeader;
  };
  widgetStyle = "kvantum";
  wallpaperId = (builtins.fromJSON (builtins.readFile ./wallpaper.json)).KPlugin.Id;
  defaults = replaceVars ./look-and-feel/contents/defaults {
    inherit
      colorScheme
      cursorTheme
      iconTheme
      lookAndFeelId
      plasmaStyle
      wallpaperId
      widgetStyle
      ;
    decorationLibrary = decoration.windowDecoration.library;
    decorationTheme = decoration.windowDecoration.theme;
  };
  wallpaper = fetchurl {
    url = "https://media.512pixels.net/downloads/macos-wallpapers-6k/15-Sequoia-Sunrise.png";
    hash = "sha256-E5+AgiNXZzatCQkb4DYVBprtbRtx8AD4okH43nVUZfM=";
  };
  sessionArtwork = runCommand "sequoia-session-artwork" { } ''
    install -Dm644 -t "$out" ${./session}/*.qml
    install -m644 ${../../home/plasma/quickshell/modules/statusbar/StatusIndicators.qml} "$out/StatusIndicators.qml"
    ln -s ${wallpaper} "$out/wallpaper.png"
  '';
  kdeglobals = runCommand "sequoia-kdeglobals" { nativeBuildInputs = [ kdePackages.kconfig ]; } ''
    config="$TMPDIR/kdeglobals"
    install -m644 "${palette}" "$config"
    printf '\n%s' ${lib.escapeShellArg fontConfig} >> "$config"
    kwriteconfig6 --file "$config" --group General --key ColorScheme "${colorScheme}"
    kwriteconfig6 --file "$config" --group Icons --key Theme "${iconTheme}"
    kwriteconfig6 --file "$config" --group KDE --key AutomaticLookAndFeel false
    kwriteconfig6 --file "$config" --group KDE --key LookAndFeelPackage "${lookAndFeelId}"
    kwriteconfig6 --file "$config" --group KDE --key widgetStyle "${widgetStyle}"

    # KConfig rewrites the file without its original copyright header.
    sed '/^\[/,$d' "${palette}" > "$out"
    cat "$config" >> "$out"
  '';
in
runCommand "sequoia-theme"
  {
    passthru = {
      inherit
        colorScheme
        cursorTheme
        decoration
        fonts
        gtkDconfSettings
        gtkSettings
        gtkTheme
        iconTheme
        kdeglobals
        kvantumTheme
        lookAndFeelId
        plasmaStyle
        sessionArtwork
        wallpaper
        widgetStyle
        ;
    };
  }
  ''
    install -Dm644 ${palette} "$out/share/color-schemes/${colorScheme}.colors"
    install -Dm644 ${./color-schemes/LICENSE} "$out/share/doc/sequoia-theme/LICENSE"
    install -Dm644 ${./color-schemes/README.md} "$out/share/doc/sequoia-theme/README.md"

    kvantum="$out/share/Kvantum/${kvantumTheme}"
    install -Dm644 ${kvantumConfig} "$kvantum/${kvantumTheme}.kvconfig"
    install -m644 ${kvantumSvg} "$kvantum/${kvantumTheme}.svg"

    install -d "$out/share/plasma/desktoptheme"
    cp -r ${./plasma-style} "$out/share/plasma/desktoptheme/${plasmaStyle}"

    install -d "$out/share/plasma/look-and-feel"
    look_and_feel="$out/share/plasma/look-and-feel/${lookAndFeelId}"
    cp -r ${./look-and-feel} "$look_and_feel"
    chmod u+w "$look_and_feel/contents"
    install -m644 ${defaults} "$look_and_feel/contents/defaults"
    chmod u+w "$look_and_feel/contents/splash"
    ln -s ${sessionArtwork} "$look_and_feel/contents/splash/session"

    package="$out/share/wallpapers/${wallpaperId}"
    install -Dm644 ${./wallpaper.json} "$package/metadata.json"
    install -d "$package/contents/images"
    ln -s ${wallpaper} "$package/contents/images/3840x2160.png"
  ''
