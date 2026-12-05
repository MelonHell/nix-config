{
  appearance,
  lib,
  sassc,
  stdenvNoCC,
  whitesur-gtk-theme,
  writeText,
}:

let
  inherit (appearance) scheme;
  inherit (scheme) desktop;
  themeName = scheme.assets.gtkTheme;
  variant = if scheme.dark then "Dark" else "Light";
  sassColor =
    color:
    let
      rgb = appearance.kconfigRgb color;
    in
    if builtins.stringLength color == 9 then
      "rgba(${rgb},${toString (appearance.colorAlpha color / 255.0)})"
    else
      "rgb(${rgb})";
  palette = writeText "sequoia-palette.scss" (
    lib.concatStrings (
      lib.mapAttrsToList (name: color: "$sequoia_${name}: ${sassColor color};\n") {
        window_background = desktop.windowBackground;
        window_text = desktop.windowText;
        view_background = desktop.viewBackground;
        view_text = desktop.viewText;
        view_muted = desktop.viewMutedText;
        warning = desktop.warning;
        error = desktop.error;
        success = desktop.success;
        link = desktop.link;
        link_visited = desktop.visitedLink;
        selection_background = desktop.selectionBackground;
        selection_text = desktop.selectionText;
        focus = desktop.focus;
        header_background = desktop.headerBackground;
        header_text = desktop.headerText;
        inactive_header_background = desktop.inactiveHeaderBackground;
        inactive_header_text = desktop.inactiveHeaderText;
      }
    )
  );
in
stdenvNoCC.mkDerivation {
  pname = "sequoia-gtk";
  inherit (whitesur-gtk-theme) src version;
  passthru = { inherit themeName; };

  patches = [ ./palette.patch ];
  nativeBuildInputs = [ sassc ];
  dontConfigure = true;
  dontWrapQtApps = true;

  buildPhase = ''
    runHook preBuild

    cp src/sass/_theme-options{,-temp}.scss
    cp src/sass/_gtk-base{,-temp}.scss
    substituteInPlace src/sass/_gtk-base-temp.scss \
      --replace-fail "\$trans: 'true';" "\$trans: 'false';" \
      --replace-fail "\$accent_type: 'default';" "\$accent_type: 'fixed';"

    cp ${palette} src/sass/_sequoia-palette.scss

    for version in 3 4; do
      sassc -t expanded "src/main/gtk-$version.0/gtk-${variant}.scss" "gtk-$version.css"
    done

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    theme="$out/share/themes/${themeName}"
    assets=src/assets/gtk
    for version in 3 4; do
      gtk="$theme/gtk-$version.0"
      install -Dm644 "gtk-$version.css" "$gtk/gtk.css"
      ${lib.optionalString scheme.dark ''ln -s gtk.css "$gtk/gtk-dark.css"''}
      cp -r "$assets/common-assets/assets" "$gtk/"
      cp "$assets"/common-assets/sidebar-assets/*.png "$gtk/assets/"
      cp -r "$assets/scalable" "$gtk/assets/"
      cp -r "$assets/windows-assets/titlebutton" "$gtk/windows-assets"
    done

    install -Dm644 COPYING "$out/share/licenses/sequoia-gtk/COPYING"

    runHook postInstall
  '';

  meta = {
    description = "GTK 3 and GTK 4 style based on WhiteSur with the Sequoia palette";
    inherit (whitesur-gtk-theme.meta) homepage license platforms;
  };
}
