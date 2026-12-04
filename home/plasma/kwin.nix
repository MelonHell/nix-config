{ lib, ... }:

let
  windowFrame = import ./window-frame.nix;
in
{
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
    configFile = lib.recursiveUpdate {
      kwinrc = {
        "org.kde.kdecoration2".BorderSize = "Tiny";
        DesktopSwitcher.LayoutName = "org.kde.breeze.desktop";
        WindowSwitcher.LayoutName = "org.kde.breeze.desktop";
        Effect-blur = {
          BlurStrength = 15;
          Saturation = 100;
          NoiseStrength = 0;
        };
        Effect-overview.BorderActivate = 9;
      };
    } windowFrame;
  };
}
