{
  lib,
  osConfig,
  pkgs,
  ...
}:

let
  python = pkgs.python3.withPackages (ps: [ ps.dbus-next ]);
  busName = "org.melonhell.System76SchedulerFocus";
  serviceName = "system76-scheduler-focus";
  exec = "${python}/bin/python3 ${./system76-scheduler/bridge.py}";
in
lib.mkIf osConfig.services.system76-scheduler.enable {
  xdg.dataFile = {
    "kwin/scripts/${serviceName}".source = ./system76-scheduler/kwin;
    "dbus-1/services/${busName}.service".text = ''
      [D-BUS Service]
      Name=${busName}
      Exec=${exec}
      SystemdService=${serviceName}.service
    '';
  };

  programs.plasma.configFile.kwinrc.Plugins."${serviceName}Enabled" = true;

  systemd.user.services.${serviceName} = {
    Unit = {
      Description = "Forward KWin window focus to System76 Scheduler";
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      Type = "dbus";
      BusName = busName;
      ExecStart = exec;
      Restart = "on-failure";
    };
  };
}
