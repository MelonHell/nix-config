{
  lib,
  osConfig,
  pkgs,
  ...
}:

let
  theme = "MacTahoeLiquidKde-Dark";
  icons = "WhiteSur-dark";
  buttons = ":minimize,maximize,close";
  xkb = osConfig.services.xserver.xkb;
  gtkSettings.Settings = {
    gtk-theme-name = theme;
    gtk-icon-theme-name = icons;
    gtk-cursor-theme-name = theme;
    gtk-decoration-layout = buttons;
    gtk-application-prefer-dark-theme = true;
  };
in
{
  imports = [ ./kwin.nix ];

  home.packages = [
    (pkgs.callPackage ../../packages/whitesur-decoration.nix { })
    (pkgs.whitesur-icon-theme.override {
      alternativeIcons = true;
      themeVariants = [ "default" ];
    })
  ];

  programs.plasma = {
    enable = true;
    workspace = {
      theme = theme;
      iconTheme = icons;
      cursor.theme = theme;
      colorScheme = "MacTahoeLiquidKdeDark";
      windowDecorations = {
        library = "org.kde.kwin.aurorae.v2";
        theme = "__aurorae__svg__WhiteSur-dark-sharp-Tahoe";
      };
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
        LookAndFeelPackage = "org.kde.mac-tahoe-liquid-kde.dark";
        AutomaticLookAndFeel = false;
        widgetStyle = "MacTahoe";
      };
      kdeglobals.MacTahoeLiquidKde.SystemMenuPreset = "tahoe";
      "Kvantum/kvantum.kvconfig".General.theme = "mac-tahoe-liquid-kdeDark";
      powerdevilrc."AC/Display".TurnOffDisplayWhenIdle = true;

      # KDE also writes these files. Merge our keys so its GTK modules and fonts survive.
      "gtk-3.0/settings.ini" = gtkSettings;
      "gtk-4.0/settings.ini" = gtkSettings;
    };
    startup.desktopScript.tahoe-panels.text = builtins.readFile ./panels.js;
  };

  dconf.settings = {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
      cursor-theme = theme;
      gtk-theme = theme;
      icon-theme = icons;
    };
    "org/gnome/desktop/wm/preferences".button-layout = buttons;
  };
}
