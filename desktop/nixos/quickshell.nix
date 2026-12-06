{ pkgs, ... }:

let
  shellPython = pkgs.python3.withPackages (ps: [ ps.dbus-next ]);
  shellHelpers = ../helpers;
  shellHelper =
    name: script:
    pkgs.writeShellScriptBin name ''
      exec ${shellPython}/bin/python3 ${shellHelpers}/${script}
    '';
  spotlightDesktopId = "org.melonhell.new-ui-spotlight.desktop";
  spotlight = pkgs.writeShellScript "toggle-spotlight-apps" ''
    config="$(${pkgs.coreutils}/bin/readlink "$XDG_RUNTIME_DIR/new-ui-shell")" || exit 1
    exec ${pkgs.quickshell}/bin/qs ipc -p "$config" --any-display call spotlight toggleApps
  '';
  syncShell = pkgs.writeShellApplication {
    name = "sync-quickshell";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.rsync
      pkgs.qt6.qtshadertools
    ];
    text = builtins.readFile ./quickshell-assets.sh;
  };
in
{
  environment.systemPackages = [
    (pkgs.callPackage ../packages/application-launcher { })
    (pkgs.callPackage ../packages/shell-material { })
    (shellHelper "shell-appmenu" "appmenu.py")
    (shellHelper "shell-keep-awake" "keep-awake.py")
    (shellHelper "shell-removable-devices" "removable-devices.py")
    (shellHelper "shell-system-state" "system-state.py")
    (shellHelper "dock-indicators" "indicators.py")
    (pkgs.writeTextDir "share/kglobalaccel/${spotlightDesktopId}" ''
      [Desktop Entry]
      Type=Application
      Name=Spotlight
      Exec=${spotlight}
      Icon=system-search
      StartupNotify=false
      X-KDE-Shortcuts=Meta
    '')
    pkgs.quickshell
  ];

  environment.etc."xdg/quickshell/new-ui".source = pkgs.runCommand "new-ui-quickshell" { } ''
    ${syncShell}/bin/sync-quickshell ${../quickshell} "$out"
  '';

  systemd.user.services.new-ui-dock = {
    description = "Quickshell desktop shell";
    # systemd must release the shell's D-Bus names and helpers before relaunch.
    environment.QS_DISABLE_CRASH_HANDLER = "1";
    # Keep Qt Quick rendering and Wayland popup handling on the same thread.
    environment.QSG_RENDER_LOOP = "basic";
    # KDE resolves launchers with TryExec against the graphical session's PATH.
    enableDefaultPath = false;
    partOf = [ "graphical-session.target" ];
    after = [ "plasma-plasmashell.service" ];
    wantedBy = [ "plasma-workspace-wayland.target" ];
    script = ''
      packaged=/etc/xdg/quickshell/new-ui
      source_dir="''${NEW_UI_SHELL_SOURCE:-}"
      if [[ -z "$source_dir" || ! -f "$source_dir/shell.qml" ]]; then
        ${pkgs.coreutils}/bin/ln -sfnT "$packaged" "$XDG_RUNTIME_DIR/new-ui-shell"
        exec ${pkgs.quickshell}/bin/qs -p "$packaged"
      fi

      live="$XDG_RUNTIME_DIR/new-ui-dock"
      ${syncShell}/bin/sync-quickshell "$source_dir" "$live"
      ${pkgs.coreutils}/bin/ln -sfnT "$live" "$XDG_RUNTIME_DIR/new-ui-shell"
      (
        while ${pkgs.coreutils}/bin/sleep 0.4; do
          if [[ "$(${syncShell}/bin/sync-quickshell "$source_dir" "$live")" == shaders ]]; then
            ${pkgs.systemd}/bin/systemctl --user --no-block restart new-ui-dock.service
          fi
        done
      ) &
      exec ${pkgs.quickshell}/bin/qs -p "$live"
    '';
    serviceConfig.Restart = "on-failure";
  };

  systemd.user.services.new-ui-spotlight-shortcut = {
    description = "Migrate the initial Spotlight keyboard shortcut";
    partOf = [ "graphical-session.target" ];
    after = [ "plasma-plasmashell.service" ];
    wantedBy = [ "plasma-workspace-wayland.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${shellPython}/bin/python3 ${./spotlight-shortcut.py} ${spotlightDesktopId}";
      Restart = "on-failure";
      RestartSec = "5s";
    };
  };
}
