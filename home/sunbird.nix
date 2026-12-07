{ lib, pkgs, ... }:

let
  inherit (pkgs) sunbird;
in
{
  home.packages = [ sunbird ];
  # Sunbird enables autostart only for a launcher installed at this path.
  xdg.dataFile."sunbird/sunbird".source = lib.getExe sunbird;
}
