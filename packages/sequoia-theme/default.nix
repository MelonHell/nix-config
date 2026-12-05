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
  appearance = import ../../home/plasma/appearance.nix { inherit lib; };
  inherit (appearance) scheme;
  inherit (scheme) desktop;
  inherit (scheme.assets)
    colorScheme
    cursorTheme
    iconTheme
    kvantumTheme
    ;
  lookAndFeelId = (builtins.fromJSON (builtins.readFile ./look-and-feel/metadata.json)).KPlugin.Id;
  plasmaStyleSource = ./. + "/${scheme.assets.plasmaStyleDirectory}";
  plasmaStyle =
    (builtins.fromJSON (builtins.readFile (plasmaStyleSource + "/metadata.json"))).KPlugin.Id;
  decoration = callPackage ../sequoia-decoration { };
  renderPalette =
    template: values:
    let
      parts = builtins.split "@([A-Za-z][A-Za-z0-9]*)@" (builtins.readFile template);
      placeholders = map builtins.head (builtins.filter builtins.isList parts);
    in
    replaceVars template (lib.getAttrs placeholders values);
  colorForKde =
    color:
    appearance.kconfigRgb color
    + lib.optionalString (
      builtins.stringLength color == 9
    ) ",${toString (appearance.colorAlpha color)}";
  colorForKvantum =
    color:
    lib.toLower (
      if builtins.stringLength color == 9 then
        "#${builtins.substring 3 6 color}${builtins.substring 1 2 color}"
      else
        color
    );
  palette = renderPalette ./color-schemes/Sequoia.colors (
    lib.mapAttrs (_: colorForKde) desktop // { inherit colorScheme; }
  );
  regularFont = {
    family = appearance.fonts.text;
    pointSize = appearance.fonts.regularPointSize;
  };
  fonts = {
    general = regularFont;
    menu = regularFont;
    toolbar = regularFont;
    small = regularFont // {
      pointSize = appearance.fonts.smallPointSize;
    };
    fixedWidth = regularFont // {
      family = appearance.fonts.mono;
      fixedPitch = true;
    };
    windowTitle = {
      family = appearance.fonts.display;
      pixelSize = appearance.fonts.titlePixelSize;
      weight = "bold";
    };
  };
  gtkTheme = callPackage ../sequoia-gtk { inherit appearance; };
  gtkSettings = {
    gtk-theme-name = gtkTheme.themeName;
    gtk-icon-theme-name = iconTheme;
    gtk-cursor-theme-name = cursorTheme;
    gtk-decoration-layout = ":minimize,maximize,close";
    gtk-font-name = "${fonts.general.family} ${toString fonts.general.pointSize}";
    gtk-application-prefer-dark-theme = scheme.dark;
  };
  gtkDconfSettings = {
    "org/gnome/desktop/interface" = {
      color-scheme = if scheme.dark then "prefer-dark" else "prefer-light";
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
  kvantumConfig = renderPalette ./kvantum/Sequoia.kvconfig (
    lib.mapAttrs (_: colorForKvantum) desktop
    // {
      themeTone = if scheme.dark then "dark" else "light";
      darkTitlebar = lib.boolToString scheme.dark;
    }
  );
  svgRgb = color: lib.toUpper (builtins.substring (builtins.stringLength color - 6) 6 color);
  svgOpacity =
    color:
    let
      alpha = appearance.colorAlpha color;
    in
    if alpha == 255 then "1" else toString (alpha / 255.0);
  kvantumSvg = renderPalette (./kvantum + "/${scheme.assets.kvantumSvg}") (
    lib.mapAttrs (_: color: lib.toLower (svgRgb color)) {
      inherit (desktop)
        complementaryBackground
        focus
        selectionBackground
        kvantumButtonBackground
        kvantumControlGlyph
        kvantumPressedComboBackground
        kvantumInputBackground
        kvantumInputFocus
        ;
    }
    // {
      activeHeader = svgRgb desktop.headerBackground;
      activeHeaderOpacity = svgOpacity desktop.headerBackground;
      inactiveHeader = svgRgb desktop.inactiveHeaderBackground;
      inactiveHeaderOpacity = svgOpacity desktop.inactiveHeaderBackground;
    }
  );
  widgetStyle = "kvantum";
  wallpaperMetadata = ./. + "/${scheme.assets.wallpaper.metadata}";
  wallpaperId = (builtins.fromJSON (builtins.readFile wallpaperMetadata)).KPlugin.Id;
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
  wallpaper = fetchurl { inherit (scheme.assets.wallpaper) url hash; };
  sessionArtwork = runCommand "sequoia-session-artwork" { } ''
    install -Dm644 -t "$out" ${./session}/*.qml ${./session}/qmldir
    install -m644 ${../../home/plasma/quickshell/design/Appearance.mjs} "$out/Appearance.mjs"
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
    cp -r ${plasmaStyleSource} "$out/share/plasma/desktoptheme/${plasmaStyle}"

    install -d "$out/share/plasma/look-and-feel"
    look_and_feel="$out/share/plasma/look-and-feel/${lookAndFeelId}"
    cp -r ${./look-and-feel} "$look_and_feel"
    chmod u+w "$look_and_feel/contents"
    install -m644 ${defaults} "$look_and_feel/contents/defaults"
    chmod u+w "$look_and_feel/contents/splash"
    ln -s ${sessionArtwork} "$look_and_feel/contents/splash/session"

    package="$out/share/wallpapers/${wallpaperId}"
    install -Dm644 ${wallpaperMetadata} "$package/metadata.json"
    install -d "$package/contents/images"
    ln -s ${wallpaper} "$package/contents/images/3840x2160.png"
  ''
