{ lib, pkgs, ... }:
{
  services.xserver.xkb = {
    layout = "us,ru";
    options = "grp:caps_toggle";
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
}
