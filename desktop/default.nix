{ apple-fonts, plasma-manager }:
{ config, lib, ... }:
{
  imports = [
    ./options.nix
    (import ./theme.nix { inherit apple-fonts plasma-manager; })
    ./nixos/quickshell.nix
  ];

  config = lib.mkIf config.sequoia.enable {
    services.desktopManager.plasma6.enable = true;
    services.displayManager.sddm.enable = true;
  };
}
