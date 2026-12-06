{ lib, pkgs, ... }:

let
  sunbird = pkgs.callPackage ../packages/sunbird.nix {
    discord-phoenix = pkgs.callPackage ../packages/discord-phoenix.nix { };
  };
in
{
  home.packages = [ sunbird ];
  # Sunbird enables autostart only for a launcher installed at this path.
  xdg.dataFile."sunbird/sunbird".source = lib.getExe sunbird;
}
