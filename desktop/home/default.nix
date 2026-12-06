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
    "gtk-4.0/assets".source = "${themeDir}/assets";
    "gtk-4.0/windows-assets".source = "${themeDir}/windows-assets";
  }
  // lib.optionalAttrs sequoiaAppearance.scheme.dark {
    "gtk-4.0/gtk-dark.css".source = "${themeDir}/gtk-dark.css";
  };
}
