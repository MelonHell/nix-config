{ lib, ... }:

let
  appearance = import ../appearance.nix { inherit lib; };
  windowFrame = import ../window-frame.nix { inherit appearance; };
  blur = appearance.metrics.blur;
in
{
  programs.plasma = {
    kwin.borderlessMaximizedWindows = false;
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
      };
    } windowFrame;
  };
}
