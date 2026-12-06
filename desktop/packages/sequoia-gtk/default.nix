{
  appearance,
  fetchFromGitHub,
  lib,
  sassc,
  stdenvNoCC,
  whitesur-gtk-theme,
  writeText,
}:

let
  inherit (appearance) scheme;
  inherit (scheme.palette)
    system
    surface
    text
    control
    selection
    state
    ;
  themeName = scheme.assets.gtkTheme;
  version = "2026-08-08";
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
        surface_content = surface.content;
        surface_secondary = surface.secondary;
        surface_sidebar = surface.sidebar;
        surface_toolbar = surface.toolbar;
        surface_window = surface.window;
        surface_popover = surface.popover;
        surface_menu = surface.menu;
        surface_control = surface.control;
        surface_pressed_control = surface.pressedControl;
        text_label = text.label;
        text_secondary_label = text.secondaryLabel;
        text_placeholder = text.placeholder;
        text_document = text.document;
        text_link = text.link;
        text_visited_link = text.visitedLink;
        system_orange = system.orange;
        system_red = system.red;
        system_green = system.green;
        control_accent = control.accent;
        control_accent_fill = control.accentFill;
        control_hover_background = appearance.composite state.hover surface.control;
        selection_active_background = selection.activeBackground;
        selection_inactive_background = selection.inactiveBackground;
        selection_text_background = selection.textBackground;
        selection_foreground = selection.foreground;
        state_separator = state.separator;
        state_border = state.border;
        state_strong_border = state.strongBorder;
        state_hover = state.hover;
        state_pressed = state.pressed;
        state_popup_shadow = state.popupShadow;
      }
    )
  );
in
stdenvNoCC.mkDerivation {
  pname = "sequoia-gtk";
  inherit version;
  # palette.patch is written against this release, so a nixpkgs bump must not change the sources.
  src = fetchFromGitHub {
    owner = "vinceliuice";
    repo = "whitesur-gtk-theme";
    tag = version;
    hash = "sha256-L8hDF1P+4q7RqohIzYyAw3c6iQvecfQm6ga+IKG0IZ8=";
  };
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
