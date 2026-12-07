{
  config,
  lib,
  pkgs,
  ...
}:

let
  shellPython = pkgs.python3.withPackages (ps: [ ps.dbus-next ]);
  shellHelpers = ../helpers;
  shellHelper =
    name: script:
    pkgs.writeShellScriptBin name ''
      exec ${shellPython}/bin/python3 ${shellHelpers}/${script}
    '';
  launcher = pkgs.callPackage ../packages/application-launcher {
    dolphin = pkgs.callPackage ../packages/sequoia-dolphin { };
  };
  material = pkgs.callPackage ../packages/shell-material { };
  helpers = [
    (shellHelper "shell-appmenu" "appmenu.py")
    (shellHelper "shell-removable-devices" "removable-devices.py")
    (shellHelper "shell-system-state" "system-state.py")
    (shellHelper "dock-indicators" "indicators.py")
  ];
  shellTree = pkgs.callPackage ./shell-tree.nix { };
  shellConfig = "/etc/xdg/quickshell/sequoia-shell";
  # The QML runs these by name. They are appended to the session PATH, which KDE
  # still needs for resolving launchers with TryExec.
  qs = pkgs.runCommand "qs-with-tools" { nativeBuildInputs = [ pkgs.makeBinaryWrapper ]; } ''
    makeWrapper ${pkgs.quickshell}/bin/qs "$out/bin/qs" \
      --suffix PATH : ${lib.makeBinPath ([ pkgs.pipewire ] ++ helpers)}
  '';
  # The old id stays: kglobalaccel keeps the shortcut under it, and a new id would leave Meta bound to the stale entry.
  spotlightDesktopId = "org.melonhell.new-ui-spotlight.desktop";
  spotlightEntry = pkgs.writeTextDir "share/kglobalaccel/${spotlightDesktopId}" ''
    [Desktop Entry]
    Type=Application
    Name=Spotlight
    Exec=${pkgs.quickshell}/bin/qs ipc -p ${shellConfig} --any-display call spotlight toggleApps
    Icon=system-search
    StartupNotify=false
    X-KDE-Shortcuts=Meta
  '';
in
{
  imports = [ ../options.nix ];

  config = lib.mkIf config.sequoia.enable {
    environment.systemPackages = [
      launcher
      material
      spotlightEntry
      pkgs.quickshell
    ]
    ++ helpers;

    environment.etc."xdg/quickshell/sequoia-shell".source = shellTree;

    systemd.user.services.sequoia-shell = {
      description = "Quickshell desktop shell";
      # systemd must release the shell's D-Bus names and helpers before relaunch.
      environment.QS_DISABLE_CRASH_HANDLER = "1";
      # Keep Qt Quick rendering and Wayland popup handling on the same thread.
      environment.QSG_RENDER_LOOP = "basic";
      # The tree lives in the Nix store, so there is nothing to watch.
      environment.QS_DISABLE_FILE_WATCHER = "1";
      # KDE resolves launchers with TryExec against the graphical session's PATH.
      enableDefaultPath = false;
      partOf = [ "graphical-session.target" ];
      after = [ "plasma-plasmashell.service" ];
      wantedBy = [ "plasma-workspace-wayland.target" ];
      # An update restarts the shell; plugins load once per process.
      restartTriggers = [
        shellTree
        launcher
        material
      ];
      # The shell must not settle in "failed" after quick crashes.
      unitConfig.StartLimitIntervalSec = 0;
      serviceConfig = {
        ExecStart = "${qs}/bin/qs -p ${shellConfig}";
        Restart = "on-failure";
        RestartSec = 1;
      };
    };

    # kglobalaccel is the only writer of kglobalshortcutsrc; the script talks to it over D-Bus.
    systemd.user.services.sequoia-shell-spotlight-shortcut = {
      description = "Route Meta to the Sequoia Spotlight";
      # kglobalaccel runs inside kwin_wayland (no unit of its own); the script waits for its D-Bus name.
      after = [ "plasma-plasmashell.service" ];
      partOf = [ "graphical-session.target" ];
      wantedBy = [ "plasma-workspace-wayland.target" ];
      enableDefaultPath = false;
      restartTriggers = [ spotlightEntry ];
      unitConfig.StartLimitIntervalSec = 0;
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        # Above the script's own 90 s limit, so a hung D-Bus call still ends the unit.
        TimeoutStartSec = 120;
        ExecStart = "${shellPython}/bin/python3 ${./spotlight-shortcut.py} ${spotlightDesktopId}";
        Restart = "on-failure";
        RestartSec = 2;
      };
    };
  };
}
