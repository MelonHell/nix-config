{ lib, pkgs, ... }:

{
  home.packages = [ pkgs.sunbird ];
  # Sunbird enables autostart only for a launcher installed at this path.
  xdg.dataFile."sunbird/sunbird".source = lib.getExe pkgs.sunbird;
}
