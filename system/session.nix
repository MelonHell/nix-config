{ lib, pkgs, ... }:
{
  imports = [ ./keyboard.nix ];

  hardware.bluetooth.enable = true;
  security.pam.services.sddm.kwallet.enable = true;
  programs.ssh = {
    enableAskPassword = true;
    askPassword = "${pkgs.kdePackages.ksshaskpass}/bin/ksshaskpass";
  };
  environment.extraInit = ''
    if [ -z "$SSH_AUTH_SOCK" -a -n "$XDG_RUNTIME_DIR" ]; then
      export SSH_AUTH_SOCK="$HOME/.bitwarden-ssh-agent.sock"
    fi
  '';
  programs.gpu-screen-recorder.ui.enable = lib.mkDefault true;
  security.rtkit.enable = true;
  services.pipewire.pulse.enable = true;
}
