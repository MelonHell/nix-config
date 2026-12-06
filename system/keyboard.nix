{ lib, ... }:

{
  services.xserver.xkb = {
    layout = "us,ru";
    options = "grp:caps_toggle";
  };

  # The SDDM Wayland greeter and Plasma share KWin's startup Num Lock default.
  environment.etc."xdg/kcminputrc".text = lib.generators.toINI { } {
    Keyboard.NumLock = 0;
  };
}
