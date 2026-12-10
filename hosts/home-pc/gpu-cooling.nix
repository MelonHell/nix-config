{ pkgs, ... }:

let
  # LACT expects integer YAML keys for temperatures.
  lactConfig = pkgs.writeText "lact-config.yaml" ''
    version: 7
    daemon:
      log_level: info
      admin_group: wheel
    gpus:
      "1002:731F-1462:3811-0000:12:00.0":
        fan_control_enabled: true
        fan_control_settings:
          mode: curve
          temperature_key: mem
          interval_ms: 500
          spindown_delay_ms: 5000
          curve:
            40: 0.30
            55: 0.45
            65: 0.65
            72: 0.85
            76: 1.0
  '';
in
{
  # Preserve the driver feature mask and enable the OverDrive bit.
  hardware.amdgpu.overdrive = {
    enable = true;
    ppfeaturemask = "0xfff7ffff";
  };

  services.lact.enable = true;
  environment.etc."lact/config.yaml".source = lactConfig;
  systemd.services.lactd.restartTriggers = [ lactConfig ];
}
