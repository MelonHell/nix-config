{ apple-fonts, plasma-manager }:
{
  config,
  lib,
  options,
  pkgs,
  ...
}:

let
  appearance = import ./appearance.nix { inherit lib; };
  sequoiaTheme = pkgs.callPackage ./packages/sequoia-theme { inherit appearance; };
in
{
  imports = [
    ./options.nix
    ./apps/firefox
    ./nixos/dolphin.nix
    (import ./nixos/appearance.nix { inherit apple-fonts sequoiaTheme; })
  ];

  options.sequoia.apps.telegram.enable = lib.mkEnableOption "the Sequoia theme for AyuGram Telegram";

  config = lib.mkMerge [
    {
      # The submodules take this as an argument, so it exists even when the desktop is disabled.
      _module.args.sequoiaAppearance = appearance;
    }
    # Host home modules (keepassxc, window rules) write programs.plasma.*, so plasma-manager stays imported with the desktop off.
    (lib.optionalAttrs (options ? home-manager) {
      home-manager.sharedModules = [ plasma-manager.homeModules.plasma-manager ];
    })
    (lib.mkIf config.sequoia.enable (
      {
        environment.systemPackages = lib.optional config.sequoia.apps.telegram.enable (
          pkgs.callPackage ./apps/telegram/theme.nix { inherit appearance; }
        );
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
          { _module.args.sequoiaAppearance = appearance; }
          (import ./home { inherit sequoiaTheme; })
        ];
      }
    ))
  ];
}
