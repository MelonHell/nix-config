{ lib, pkgs, ... }:
{
  services.xserver.xkb = {
    layout = "us,ru";
    options = "grp:caps_toggle";
  };

  # The SDDM Wayland greeter and Plasma share KWin's startup Num Lock default.
  environment.etc."xdg/kcminputrc".text = lib.generators.toINI { } {
    Keyboard.NumLock = 0;
  };

  hardware.bluetooth.enable = true;
  security.pam.services = {
    sddm.kwallet.enable = false;
    login.kwallet.enable = lib.mkForce false;
    kde.kwallet.enable = lib.mkForce false;
  };
  programs.ssh = {
    startAgent = true;
    enableAskPassword = true;
    askPassword = "${pkgs.kdePackages.ksshaskpass}/bin/ksshaskpass";
  };
  programs.gpu-screen-recorder.ui.enable = true;
  security.rtkit.enable = true;
  services.pipewire.pulse.enable = true;
  # Larger buffers prevent audio popping on this host.
  services.pipewire.extraConfig.pipewire."10-fix-popping"."context.properties" = {
    "default.clock.min-quantum" = 2048;
    "default.clock.quantum" = 4096;
    "default.clock.max-quantum" = 8192;
  };
}
