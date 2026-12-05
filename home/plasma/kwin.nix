{ lib, ... }:

let
  appearance = import ./appearance.nix { inherit lib; };
  windowFrame = import ./window-frame.nix { inherit appearance; };
  blur = appearance.metrics.blur;
in
{
  programs.plasma = {
    kwin.borderlessMaximizedWindows = false;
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
          BlurStrength = blur.strength;
          Saturation = blur.saturation;
          NoiseStrength = blur.noise;
        };
        Effect-overview.BorderActivate = 9;
      };
    } windowFrame;
  };
}
