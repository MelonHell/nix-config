{
  config,
  lib,
  pkgs,
  tahoeSource,
  ...
}:

let
  tahoePackages = import "${tahoeSource}/nix/packages.nix" {
    inherit pkgs;
    language = config.i18n.defaultLocale;
  };
  menuStyle = import ./tahoe-menu-style.nix tahoePackages.menu-style;
  maximizedPanel = pkgs.runCommandLocal "tahoe-maximized-panel" { } ''
    mkdir -p "$out/share/kwin/scripts"
    cp -r ${./tahoe-maximized-panel} "$out/share/kwin/scripts/tahoe-maximized-panel"
  '';
  theme = "MacTahoeLiquidKde-Dark";
  colorScheme = "MacTahoeLiquidKdeDark";
  iconTheme = "MacTahoeLiquidKde-Icons-dark";
  cursorTheme = theme;
  lookAndFeel = "org.kde.mac-tahoe-liquid-kde.dark";
  buttonLayout = ":minimize,maximize,close";
  gtkSettings = ''
    [Settings]
    gtk-theme-name=${theme}
    gtk-cursor-theme-name=${cursorTheme}
    gtk-decoration-layout=${buttonLayout}
    gtk-application-prefer-dark-theme=true
  '';
  keyboard = config.services.xserver.xkb;
  # The Tahoe edition applies its Classic preset with the per-component values.
  acrylicPresets = builtins.fromJSON (
    builtins.readFile "${tahoeSource}/src/offline/kwin-effects/acrylic-glass/src/presets.json"
  );
  acrylicPreset = lib.findFirst (preset: preset.choice == "classic") (
    throw "Tahoe Acrylic Glass Classic preset is missing"
  ) acrylicPresets;
  acrylicMaterials = { general = acrylicPreset.values; } // builtins.mapAttrs (
    _: overrides: acrylicPreset.values // overrides
  ) acrylicPreset.components;
  acrylicSettings = lib.concatStringsSep "\n" (
    lib.mapAttrsToList (
      key: value: "${key}=${if builtins.isBool value then lib.boolToString value else toString value}"
    ) acrylicPreset.values
  );
  themeAssets = tahoePackages.theme-assets.overrideAttrs (old: {
    # KPackage validates that resources resolve inside their package root.
    postInstall = (old.postInstall or "") + ''
      globalTheme="$out/share/plasma/look-and-feel/${lookAndFeel}/contents"
      layout="$globalTheme/layouts/org.kde.plasma.desktop-layout.js"
      install -Dm644 ${tahoeSource}/src/offline/layouts/mac-tahoe.js "$layout"
      ${pkgs.patch}/bin/patch --batch "$layout" < ${./plasma-panels-tahoe.patch}

      # Use the wallpaper shipped by the upstream Nix assets.
      chmod u+w "$globalTheme/defaults"
      cat >> "$globalTheme/defaults" <<'WALLPAPER'

      [Wallpaper]
      Image=MacExuma
      WALLPAPER

      # The Tahoe launcher retains Kicker's favorites code but omits its schema.
      launcherConfig=share/plasma/plasmoids/org.kde.mac-tahoe-liquid-kde.launcher/contents/config/main.xml
      substituteInPlace "$out/$launcherConfig" \
        --replace-fail '<group name="General">' \
          $'<group name="General">\n    <entry name="favoriteApps" type="StringList"><default></default></entry>\n    <entry name="favoriteSystemActions" type="StringList"><default></default></entry>\n    <entry name="favoritesPortedToKAstats" type="Bool"><default>false</default></entry>\n    <entry name="recentOrdering" type="Int"><default>1</default></entry>'
    '';
  });
  aboutInfo = pkgs.writeScriptBin "mac-tahoe-about-info" (
    lib.replaceStrings
      [ "#!/usr/bin/env python3" "@THEME_VERSION@" ]
      [ "#!${pkgs.python3}/bin/python3" tahoePackages.global-menu.version ]
      (builtins.readFile "${tahoeSource}/src/scripts/about_info.py")
  );
  kdeglobals = pkgs.runCommandLocal "tahoe-kdeglobals" { } ''
    substitute ${themeAssets}/share/color-schemes/${colorScheme}.colors "$out" \
      --replace-fail '[KDE]' $'[KDE]\nLookAndFeelPackage=${lookAndFeel}\nAutomaticLookAndFeel=false\nwidgetStyle=MacTahoe'
    cat >> "$out" <<'CAT'

    [Icons]
    Theme=${iconTheme}

    [MacTahoeLiquidKde]
    SystemMenuPreset=tahoe
    CAT
  '';
in
{
  services.desktopManager.plasma6.enable = true;
  services.displayManager.sddm.enable = true;

  services.xserver.xkb = {
    layout = "us,ru";
    options = "grp:caps_toggle";
  };

  hardware.bluetooth.enable = true;
  security.rtkit.enable = true;
  services.pipewire.pulse.enable = true;
  services.pipewire.extraConfig.pipewire = {
    "10-fix-popping" = {
      #? https://ventureo.codeberg.page/source/sound.html#choppy-audio
      "context.properties" = {
        "default.clock.min-quantum" = 2048;
        "default.clock.quantum" = 4096;
        "default.clock.max-quantum" = 8192;
      };
    };
  };

  environment.systemPackages = [
    themeAssets
    aboutInfo
    menuStyle
    maximizedPanel
    tahoePackages.global-menu
    tahoePackages.task-manager
    tahoePackages.acrylic-glass
    pkgs.kdePackages.kitemmodels
    pkgs.kdePackages.plasma5support
    pkgs.kdePackages.qtstyleplugin-kvantum
    tahoePackages.rounded-corners
  ];

  environment.pathsToLink = [
    "/${pkgs.kdePackages.qtbase.qtPluginPrefix}"
    "/${pkgs.kdePackages.qtbase.qtQmlPrefix}"
  ];

  xdg.icons.fallbackCursorThemes = [ cursorTheme ];

  programs.dconf.profiles.user.databases = [
    {
      settings = {
        "org/gnome/desktop/interface" = {
          color-scheme = "prefer-dark";
          cursor-theme = cursorTheme;
          gtk-theme = theme;
          icon-theme = iconTheme;
        };
        "org/gnome/desktop/wm/preferences".button-layout = buttonLayout;
      };
    }
  ];

  environment.etc = {
    "xdg/kdeglobals".source = kdeglobals;
    "xdg/gtk-3.0/settings.ini".text = gtkSettings;
    "xdg/gtk-4.0/settings.ini".text = gtkSettings;
    "xdg/kscreenlockerrc".text = ''
      [Greeter]
      WallpaperPlugin=org.kde.color

      [Greeter][Wallpaper][org.kde.color][General]
      Color=0,0,0
    '';
    "xdg/powerdevilrc".text = ''
      [AC][Display]
      TurnOffDisplayWhenIdle=true
      TurnOffDisplayIdleTimeoutSec=3600
      TurnOffDisplayIdleTimeoutWhenLockedSec=60
    '';
    "xdg/Kvantum/kvantum.kvconfig".text = ''
      [General]
      theme=mac-tahoe-liquid-kdeDark
    '';
    "xdg/kcminputrc".text = ''
      [Mouse]
      cursorTheme=${cursorTheme}
    '';
    "xdg/kxkbrc".text = ''
      [Layout]
      LayoutList=${keyboard.layout}
      Options=${keyboard.options}
      ResetOldOptions=true
      SwitchMode=Global
      Use=true
    '';
    "xdg/kwinrc".text = ''
      [org.kde.kdecoration2]
      BorderSize=Tiny
      ButtonsOnLeft=
      ButtonsOnRight=IAX
      library=org.kde.kwin.aurorae
      theme=__aurorae__svg__${theme}

      [DesktopSwitcher]
      LayoutName=org.kde.breeze.desktop

      [WindowSwitcher]
      LayoutName=org.kde.breeze.desktop

      [Windows]
      BorderlessMaximizedWindows=true

      [Plugins]
      blurEnabled=false
      liquidglassEnabled=true
      mttkde_controlcenter_transitionEnabled=true
      kwin4_effect_shapecornersEnabled=true
      tahoe-maximized-panelEnabled=true

      [Effect-liquidglass]
      ${acrylicSettings}
      MaterialPreset=${toString acrylicPreset.value}
      BackingTint=${toString acrylicPreset.variant}
      ComponentMaterials=${builtins.toJSON acrylicMaterials}
      WindowCornerRadius=22
      DockCornerRadius=20
      PopupCornerRadius=6

      [Effect-overview]
      BorderActivate=9

      [Round-Corners]
      Size=28
      InactiveCornerRadius=28
      OutlineThickness=0
      InactiveOutlineThickness=0
      SecondOutlineThickness=0
      InactiveSecondOutlineThickness=0
    '';
    "xdg/plasmarc".text = ''
      [Theme]
      name=${theme}
    '';
  };
}
