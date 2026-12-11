{ pkgs, ... }:
{
  imports = [ ./keyboard.nix ];

  hardware.bluetooth.enable = true;
  security.pam.services.sddm.kwallet.enable = true;
  programs.ssh = {
    startAgent = true;
    enableAskPassword = true;
    askPassword = "${pkgs.kdePackages.ksshaskpass}/bin/ksshaskpass";
  };
  programs.gpu-screen-recorder.ui.enable = true;
  security.rtkit.enable = true;
  services.pipewire.pulse.enable = true;
}
