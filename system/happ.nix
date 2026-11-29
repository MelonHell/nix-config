{ pkgs, ... }:

let
  happ = pkgs.callPackage ../packages/happ.nix { };
in
{
  environment.systemPackages = [ happ ];
  boot.kernelModules = [ "tun" ];
  networking.firewall.checkReversePath = "loose";

  systemd.tmpfiles.rules = [
    "L+ /opt/happ - - - - ${happ}/happ"
    "L /var/lib/dbus/machine-id - - - - /etc/machine-id"
  ];

  systemd.services.happd = {
    description = "Happ Process Control Daemon";
    wantedBy = [ "multi-user.target" ];
    after = [
      "network.target"
      "systemd-tmpfiles-setup.service"
    ];
    serviceConfig = {
      ExecStart = "${happ}/happ/bin/happd";
      Restart = "always";
      RestartSec = "5s";
      TimeoutStopSec = "10s";
      KillMode = "mixed";
    };
  };
}
