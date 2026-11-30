{
  lib,
  osConfig,
  pkgs,
  ...
}:

let
  theme = "WhiteSur-dark";
  gtkTheme = "MacTahoeLiquidKde-Dark";
  icons = "WhiteSur-dark";
  buttons = ":minimize,maximize,close";
  xkb = osConfig.services.xserver.xkb;
  whiteSur = pkgs.whitesur-kde.overrideAttrs (old: {
    # Keep the global theme's default decoration and install its sharp variant.
    installPhase =
      lib.replaceStrings
        [ "name= ./install.sh" ]
        [
          "name= ./install.sh --window default sharp"
        ]
        old.installPhase;
  });
  gtkSettings.Settings = {
    gtk-theme-name = gtkTheme;
    gtk-icon-theme-name = icons;
    gtk-cursor-theme-name = gtkTheme;
    gtk-decoration-layout = buttons;
    gtk-application-prefer-dark-theme = true;
  };
in
{
  imports = [ ./kwin.nix ];

  home.packages = [
    whiteSur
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
      cursor.theme = gtkTheme;
      colorScheme = "WhiteSurDark";
      windowDecorations = {
        library = "org.kde.kwin.aurorae.v2";
        theme = "__aurorae__svg__${theme}-sharp";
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
        LookAndFeelPackage = "com.github.vinceliuice.${theme}";
        AutomaticLookAndFeel = false;
        widgetStyle = "kvantum-dark";
      };
      kdeglobals.MacTahoeLiquidKde.SystemMenuPreset = "tahoe";
      "Kvantum/kvantum.kvconfig".General.theme = "WhiteSurDark";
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
      cursor-theme = gtkTheme;
      gtk-theme = gtkTheme;
      icon-theme = icons;
    };
    "org/gnome/desktop/wm/preferences".button-layout = buttons;
  };
}
