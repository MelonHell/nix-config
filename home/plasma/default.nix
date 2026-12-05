{
  inputs,
  lib,
  osConfig,
  pkgs,
  ...
}:

let
  sequoiaTheme = pkgs.callPackage ../../packages/sequoia-theme { inherit (inputs) plasma-manager; };
  xkb = osConfig.services.xserver.xkb;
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
    input.keyboard = {
      layouts = map (layout: { inherit layout; }) (lib.splitString "," xkb.layout);
      options = lib.splitString "," xkb.options;
      switchingPolicy = "global";
    };
    kscreenlocker.appearance.wallpaper = toString sequoiaTheme.wallpaper;
    powerdevil.AC.turnOffDisplay = {
      idleTimeout = 3600;
      idleTimeoutWhenLocked = 60;
    };

    configFile = {
      kdeglobals.KDE = {
        LookAndFeelPackage = sequoiaTheme.lookAndFeelId;
        AutomaticLookAndFeel = false;
      };
      powerdevilrc."AC/Display".TurnOffDisplayWhenIdle = true;

      # A per-user Kvantum selector shadows the system configuration.
      "Kvantum/kvantum.kvconfig".General.theme = sequoiaTheme.kvantumTheme;

      # KDE also writes these files. Merge our keys so its GTK modules and fonts survive.
      "gtk-3.0/settings.ini".Settings = gtkSettings;
      "gtk-4.0/settings.ini".Settings = gtkSettings;
    };
  };

  dconf.settings = sequoiaTheme.gtkDconfSettings;
}
