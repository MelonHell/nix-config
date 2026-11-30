{
  xdg.dataFile = {
    "kwin/scripts/tahoe-maximized-panel/metadata.json".source = ./tahoe-maximized-panel/metadata.json;
    "kwin/scripts/tahoe-maximized-panel/contents/code/main.js".text = ''
      const panelLayout = ${builtins.toJSON (builtins.readFile ./panels.js)};
      ${builtins.readFile ./tahoe-maximized-panel/contents/code/main.js}
    '';
  };
  programs.plasma = {
    kwin = {
      borderlessMaximizedWindows = false;
      titlebarButtons = {
        left = [ ];
        right = [
          "minimize"
          "maximize"
          "close"
        ];
      };
    };
    window-rules = [
      {
        # The Wayland app ID "orca" also matches the screen reader's desktop file.
        description = "Orca IDE desktop file";
        match.window-class = "orca-ide orca";
        apply.desktopfile = {
          value = "orca-ide";
          apply = "force";
        };
      }
    ];
    configFile.kwinrc = {
      "org.kde.kdecoration2".BorderSize = "Tiny";
      DesktopSwitcher.LayoutName = "org.kde.breeze.desktop";
      WindowSwitcher.LayoutName = "org.kde.breeze.desktop";
      Plugins = {
        blurEnabled = true;
        liquidglassEnabled = false;
        mttkde_controlcenter_transitionEnabled = true;
        kwin4_effect_shapecornersEnabled = true;
        tahoe-maximized-panelEnabled = true;
        mttkde-dock-follows-screenEnabled = false;
        mttkde_dock_flushEnabled = false;
      };
      Effect-blur = {
        BlurStrength = 15;
        Saturation = 100;
        NoiseStrength = 0;
      };
      Effect-overview.BorderActivate = 9;
      Round-Corners = rec {
        Size = 10;
        InactiveCornerRadius = Size;
        IncludeNormalWindows = true;
        IncludeDialogs = true;
        DisableRoundTile = false;
        DisableRoundMaximize = false;
        DisableRoundFullScreen = false;
        OutlineThickness = 0;
        InactiveOutlineThickness = 0;
        SecondOutlineThickness = 0;
        InactiveSecondOutlineThickness = 0;
      };
    };
  };
}
