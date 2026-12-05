{ sequoiaTheme }:
{ ... }:

let
  inherit (sequoiaTheme) gtkSettings;
in
{
  imports = [ ./kwin.nix ];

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

    configFile = {
      kdeglobals.KDE = {
        LookAndFeelPackage = sequoiaTheme.lookAndFeelId;
        AutomaticLookAndFeel = false;
      };

      # A per-user Kvantum selector shadows the system configuration.
      "Kvantum/kvantum.kvconfig".General.theme = sequoiaTheme.kvantumTheme;

      # KDE also writes these files. Merge our keys so its GTK modules and fonts survive.
      "gtk-3.0/settings.ini".Settings = gtkSettings;
      "gtk-4.0/settings.ini".Settings = gtkSettings;

      # Plasma's packaged defaults take precedence over /etc/xdg.
      plasmanotifyrc."Applications/@other".ShowInHistory = true;
    };
  };

  dconf.settings = sequoiaTheme.gtkDconfSettings;
}
