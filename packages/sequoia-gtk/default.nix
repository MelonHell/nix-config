{
  kdePackages,
  lib,
  palette,
  sassc,
  stdenvNoCC,
  whitesur-gtk-theme,
}:

let
  themeName = "Sequoia-Dark";
in
stdenvNoCC.mkDerivation {
  pname = "sequoia-gtk";
  inherit (whitesur-gtk-theme) src version;
  passthru = { inherit themeName; };

  patches = [ ./palette.patch ];
  nativeBuildInputs = [
    kdePackages.kconfig
    sassc
  ];
  dontConfigure = true;
  dontWrapQtApps = true;

  buildPhase = ''
    runHook preBuild

    cp src/sass/_theme-options{,-temp}.scss
    cp src/sass/_gtk-base{,-temp}.scss
    substituteInPlace src/sass/_gtk-base-temp.scss \
      --replace-fail "\$trans: 'true';" "\$trans: 'false';" \
      --replace-fail "\$accent_type: 'default';" "\$accent_type: 'fixed';"

    # Read the installed KDE scheme, including its active and inactive header groups.
    color() {
      local name=$1 rgb
      shift
      rgb=$(kreadconfig6 --file ${lib.escapeShellArg (toString palette)} "$@")
      [[ "$rgb" =~ ^[0-9]{1,3},[0-9]{1,3},[0-9]{1,3}$ ]] || {
        printf 'Missing or invalid KDE color for %s: %s\n' "$name" "$rgb" >&2
        return 1
      }
      printf '$sequoia_%s: rgb(%s);\n' "$name" "$rgb"
    }
    {
      color window_background --group Colors:Window --key BackgroundNormal
      color window_text --group Colors:Window --key ForegroundNormal
      color view_background --group Colors:View --key BackgroundNormal
      color view_text --group Colors:View --key ForegroundNormal
      color view_muted --group Colors:View --key ForegroundInactive
      color warning --group Colors:View --key ForegroundNeutral
      color error --group Colors:View --key ForegroundNegative
      color success --group Colors:View --key ForegroundPositive
      color link --group Colors:View --key ForegroundLink
      color link_visited --group Colors:View --key ForegroundVisited
      color selection_background --group Colors:Selection --key BackgroundNormal
      color selection_text --group Colors:Selection --key ForegroundNormal
      color focus --group Colors:Window --key DecorationFocus
      color header_background --group Colors:Header --key BackgroundNormal
      color header_text --group Colors:Header --key ForegroundNormal
      color inactive_header_background --group Colors:Header --group Inactive --key BackgroundNormal
      color inactive_header_text --group Colors:Header --group Inactive --key ForegroundNormal
    } > src/sass/_sequoia-palette.scss

    for version in 3 4; do
      sassc -t expanded "src/main/gtk-$version.0/gtk-Dark.scss" "gtk-$version.css"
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
      ln -s gtk.css "$gtk/gtk-dark.css"
      cp -r "$assets/common-assets/assets" "$gtk/"
      cp "$assets"/common-assets/sidebar-assets/*.png "$gtk/assets/"
      cp -r "$assets/scalable" "$gtk/assets/"
      cp -r "$assets/windows-assets/titlebutton" "$gtk/windows-assets"
    done

    install -Dm644 COPYING "$out/share/licenses/sequoia-gtk/COPYING"

    runHook postInstall
  '';

  meta = {
    description = "Dark GTK 3 and GTK 4 style based on WhiteSur with the Sequoia KDE palette";
    inherit (whitesur-gtk-theme.meta) homepage license platforms;
  };
}
