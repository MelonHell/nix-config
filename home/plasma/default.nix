{
  lib,
  osConfig,
  pkgs,
  ...
}:

let
  sequoiaTheme = pkgs.callPackage ../../packages/sequoia-theme { };
  gtkTheme = "Breeze-Dark";
  cursor = "macOS";
  icons = "WhiteSur-dark";
  buttons = ":minimize,maximize,close";
  xkb = osConfig.services.xserver.xkb;
  gtkSettings.Settings = {
    gtk-theme-name = gtkTheme;
    gtk-icon-theme-name = icons;
    gtk-cursor-theme-name = cursor;
    gtk-decoration-layout = buttons;
    gtk-application-prefer-dark-theme = true;
  };
in
{
  imports = [ ./kwin.nix ];

  home.packages = [ pkgs.apple-cursor ];

  programs.plasma = {
    enable = true;
    workspace = {
      theme = sequoiaTheme.plasmaStyle;
      iconTheme = icons;
      cursor.theme = cursor;
      colorScheme = sequoiaTheme.colorScheme;
      widgetStyle = sequoiaTheme.widgetStyle;
      windowDecorations = sequoiaTheme.decoration.windowDecoration;
    };
    input.keyboard = {
      layouts = map (layout: { inherit layout; }) (lib.splitString "," xkb.layout);
      options = lib.splitString "," xkb.options;
      switchingPolicy = "global";
    };
    kscreenlocker.appearance.wallpaperPlainColor = "0,0,0";
    powerdevil.AC.turnOffDisplay = {
      idleTimeout = 3600;
      idleTimeoutWhenLocked = 60;
    };

    configFile = {
      kdeglobals.KDE = {
        LookAndFeelPackage = "org.melonhell.sequoia.desktop";
        AutomaticLookAndFeel = false;
      };
      powerdevilrc."AC/Display".TurnOffDisplayWhenIdle = true;

      # KDE also writes these files. Merge our keys so its GTK modules and fonts survive.
      "gtk-3.0/settings.ini" = gtkSettings;
      "gtk-4.0/settings.ini" = gtkSettings;
    };
  };

  dconf.settings = {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
      cursor-theme = cursor;
      gtk-theme = gtkTheme;
      icon-theme = icons;
    };
    "org/gnome/desktop/wm/preferences".button-layout = buttons;
  };
}
