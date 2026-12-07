{ lib, pkgs, ... }:

let
  group = "mission-center";
in
{
  users.groups.${group}.members = [ "melonhell" ];

  security.wrappers.nethogs = {
    source = lib.getExe pkgs.nethogs;
    owner = "root";
    inherit group;
    permissions = "u=rx,g=x,o=";
    capabilities = "cap_net_admin,cap_net_raw,cap_dac_read_search,cap_sys_ptrace+ep";
  };

  services.udev.extraRules = ''
    ACTION=="add|change", SUBSYSTEM=="powercap", KERNEL=="intel-rapl:*", TEST=="energy_uj", RUN+="${pkgs.coreutils}/bin/chgrp ${group} /sys%p/energy_uj", RUN+="${pkgs.coreutils}/bin/chmod g+r /sys%p/energy_uj"
  '';

  boot.kernelModules = [ "nct6775" ];
}
