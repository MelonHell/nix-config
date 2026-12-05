{
  inputs,
  lib,
  osConfig,
  pkgs,
  ...
}:

let
  sequoiaTheme = pkgs.callPackage ../../packages/sequoia-theme { inherit (inputs) plasma-manager; };
  gtkTheme = "Breeze-Dark";
  cursor = "macOS";
  icons = "WhiteSur-dark";
  buttons = ":minimize,maximize,close";
  gtkFont = font: "${font.family} ${toString font.pointSize}";
  xkb = osConfig.services.xserver.xkb;
  gtkSettings.Settings = {
    gtk-theme-name = gtkTheme;
    gtk-icon-theme-name = icons;
    gtk-cursor-theme-name = cursor;
    gtk-decoration-layout = buttons;
    gtk-font-name = gtkFont sequoiaTheme.fonts.general;
    gtk-application-prefer-dark-theme = true;
  };
in
{
  imports = [ ./kwin.nix ];

  home.packages = [ pkgs.apple-cursor ];

  programs.plasma = {
    enable = true;
    fonts = sequoiaTheme.fonts;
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
      font-name = gtkFont sequoiaTheme.fonts.general;
      monospace-font-name = gtkFont sequoiaTheme.fonts.fixedWidth;
    };
    "org/gnome/desktop/wm/preferences".button-layout = buttons;
  };
}
