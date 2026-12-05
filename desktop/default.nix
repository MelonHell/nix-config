{ apple-fonts, plasma-manager }:
{
  lib,
  options,
  pkgs,
  ...
}:

let
  sequoiaTheme = pkgs.callPackage ./packages/sequoia-theme { inherit plasma-manager; };
in
{
  imports = [
    ./nixos/quickshell.nix
    (import ./nixos/appearance.nix { inherit apple-fonts sequoiaTheme; })
  ];

  config = {
    services.desktopManager.plasma6.enable = true;
    services.displayManager.sddm.enable = true;
  }
  // lib.optionalAttrs (options ? home-manager) {
    home-manager.sharedModules = [
      plasma-manager.homeModules.plasma-manager
      (import ./home { inherit sequoiaTheme; })
    ];
  };
}
