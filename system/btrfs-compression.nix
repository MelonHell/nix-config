{
  config,
  lib,
  pkgs,
  ...
}:

lib.mkIf (config.fileSystems."/".fsType == "btrfs") {
  systemd.timers.btrfs-compression = {
    description = "Measure Btrfs root compression periodically";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "10min";
      OnUnitInactiveSec = "6h";
    };
  };

  systemd.services.btrfs-compression = {
    description = "Measure Btrfs root compression for Plasma System Monitor";
    serviceConfig = {
      Type = "oneshot";
      RuntimeDirectory = "btrfs-compression";
      StateDirectory = "btrfs-compression";
      # Include the root filesystem without scanning nested mounts or bind aliases.
      BindReadOnlyPaths = "/:/run/btrfs-compression/root:norbind";
      CapabilityBoundingSet = [
        "CAP_SYS_ADMIN"
        "CAP_DAC_READ_SEARCH"
      ];
      NoNewPrivileges = true;
      ProtectSystem = "strict";
      Nice = 19;
      IOSchedulingClass = "idle";
      TimeoutStartSec = "30min";
    };
    script = ''
      set -o pipefail
      sample=$(mktemp "$STATE_DIRECTORY/.root.XXXXXX")
      trap 'rm -f -- "$sample"' EXIT

      ${lib.getExe pkgs.compsize} --bytes --one-file-system "$RUNTIME_DIRECTORY/root" |
        ${lib.getExe pkgs.gawk} '
          $1 == "TOTAL" && NF == 5 && $3 ~ /^[0-9]+$/ && $4 ~ /^[0-9]+$/ && $3 + 0 <= $4 + 0 {
            print $3, $4
            found++
          }
          END { if (found != 1) exit 1 }
        ' > "$sample"

      # Publish both values together and keep the previous sample if the scan fails.
      chmod 0644 "$sample"
      mv -T -- "$sample" "$STATE_DIRECTORY/root"
    '';
  };
}
