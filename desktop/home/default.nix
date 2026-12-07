{ sequoiaTheme }:
{ lib, sequoiaAppearance, ... }:

let
  themeDir = "${sequoiaTheme.gtkTheme}/share/themes/${sequoiaTheme.gtkTheme.themeName}/gtk-4.0";
in
{
  programs.plasma = {
    enable = true;
    fonts = sequoiaTheme.fonts;
    workspace = {
      theme = sequoiaTheme.plasmaStyle;
      inherit (sequoiaTheme) iconTheme;
      cursor.theme = sequoiaTheme.cursorTheme;
      colorScheme = sequoiaTheme.colorScheme;
      splashScreen.theme = sequoiaTheme.lookAndFeelId;
      widgetStyle = sequoiaTheme.widgetStyle;
      windowDecorations = sequoiaTheme.decoration.windowDecoration;
    };
    kscreenlocker.appearance.wallpaper = toString sequoiaTheme.wallpaper;
    kwin.borderlessMaximizedWindows = false;

    configFile = sequoiaTheme.kdeSettings.user;
  };

  dconf.settings = sequoiaTheme.gtkDconfSettings;

  # libadwaita ignores gtk-theme-name, so GTK 4 applications read the theme from the user's config.
  xdg.configFile = {
    "gtk-4.0/gtk.css".source = "${themeDir}/gtk.css";
    # The window button images that gtk.css refers to as buttons/*.svg.
    "gtk-4.0/buttons".source = "${themeDir}/buttons";
  }
  // lib.optionalAttrs sequoiaAppearance.scheme.dark {
    "gtk-4.0/gtk-dark.css".source = "${themeDir}/gtk-dark.css";
  };
}
