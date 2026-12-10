{ pkgs, ... }:

let
  device = "/sys/bus/pci/devices/0000:12:00.0";
  sampler = pkgs.writeShellApplication {
    name = "gpu-temperature";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      read_temperature() {
        local value
        if [[ -n $hwmon ]] &&
          IFS= read -r value 2>/dev/null < "$hwmon/$1" &&
          [[ $value =~ ^(-?)([0-9]+)$ ]]; then
          local magnitude="''${BASH_REMATCH[2]}"
          printf '%s%d.%03d°C' "''${BASH_REMATCH[1]}" "$((10#$magnitude / 1000))" "$((10#$magnitude % 1000))"
        else
          printf 'unavailable'
        fi
      }

      while true; do
        hwmon=
        for directory in ${device}/hwmon/hwmon*; do
          if [[ -d $directory ]]; then
            hwmon=$directory
            break
          fi
        done

        printf 'edge=%s junction=%s memory=%s\n' \
          "$(read_temperature temp1_input)" \
          "$(read_temperature temp2_input)" \
          "$(read_temperature temp3_input)"
        sleep 5
      done
    '';
  };
in
{
  systemd.services.gpu-temperature = {
    description = "Log Radeon GPU temperatures";
    wantedBy = [ "multi-user.target" ];
    unitConfig.ConditionPathExists = device;
    serviceConfig = {
      ExecStart = "${sampler}/bin/gpu-temperature";
      DynamicUser = true;
      LogNamespace = "gpu-temperature";
      ProtectKernelTunables = true;
      Restart = "on-failure";
    };
  };

  environment.etc."systemd/journald@gpu-temperature.conf.d/10-persistent.conf".text = ''
    [Journal]
    Storage=persistent
    SyncIntervalSec=1s
    SystemMaxUse=32M
    SystemMaxFileSize=4M
  '';
}
