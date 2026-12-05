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
    ./apps/firefox
    ./nixos/dolphin.nix
    ./nixos/quickshell.nix
    (import ./nixos/appearance.nix { inherit apple-fonts sequoiaTheme; })
  ];

  config = {
    environment.systemPackages = [ (pkgs.callPackage ./apps/telegram/theme.nix { }) ];
    services.desktopManager.plasma6.enable = true;
    services.displayManager.sddm.enable = true;
    nixpkgs.overlays = [
      (final: prev: {
        kdePackages = prev.kdePackages.overrideScope (
          _: kprev: {
            plasma-desktop = final.callPackage ./packages/plasma-desktop {
              inherit (kprev) plasma-desktop;
            };
          }
        );
      })
    ];
  }
  // lib.optionalAttrs (options ? home-manager) {
    home-manager.sharedModules = [
      plasma-manager.homeModules.plasma-manager
      (import ./home { inherit sequoiaTheme; })
    ];
  };
}
