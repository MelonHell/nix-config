{
  pkgs,
  ...
}:

let
  desktopMenus = pkgs.callPackage ../packages/plasma-desktop { };
  shellPython = pkgs.python3.withPackages (ps: [ ps.dbus-next ]);
  shellHelpers = ../home/plasma/helpers;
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
  imports = [ ./plasma-appearance.nix ];

  environment.systemPackages = [
    (pkgs.callPackage ../packages/application-launcher { })
    (pkgs.callPackage ../packages/shell-material { })
    (shellHelper "shell-appmenu" "appmenu.py")
    (shellHelper "shell-keep-awake" "keep-awake.py")
    (shellHelper "shell-removable-devices" "removable-devices.py")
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

  environment.etc."xdg/new-ui-defaults/plasmanotifyrc".text = ''
    [Applications][@other]
    ShowInHistory=true
  '';

  environment.etc."xdg/plasma-workspace/env/new-ui-notifications.sh".text = ''
    new_ui_config_dirs=:''${XDG_CONFIG_DIRS:-/etc/xdg}:
    while :; do
      case "$new_ui_config_dirs" in
        *:/etc/xdg/new-ui-defaults:*)
          new_ui_config_dirs="''${new_ui_config_dirs%%:/etc/xdg/new-ui-defaults:*}:''${new_ui_config_dirs#*:/etc/xdg/new-ui-defaults:}"
          ;;
        *) break ;;
      esac
    done
    new_ui_config_dirs="''${new_ui_config_dirs#:}"
    new_ui_config_dirs="''${new_ui_config_dirs%:}"
    export XDG_CONFIG_DIRS="/etc/xdg/new-ui-defaults''${new_ui_config_dirs:+:$new_ui_config_dirs}"
    unset new_ui_config_dirs
  '';

  environment.etc."xdg/quickshell/new-ui".source = pkgs.runCommand "new-ui-quickshell" { } ''
    ${syncShell}/bin/sync-quickshell ${../home/plasma/quickshell} "$out"
  '';

  # Folder View and its patched QML plugin must both take precedence in plasmashell.
  systemd.user.services.plasma-plasmashell = {
    overrideStrategy = "asDropin";
    enableDefaultPath = false;
    serviceConfig.ExecStart = [
      ""
      (pkgs.writeShellScript "start-sequoia-plasmashell" ''
        export XDG_DATA_DIRS="${desktopMenus}/share''${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"
        export QML2_IMPORT_PATH="${desktopMenus}/lib/qt-6/qml''${QML2_IMPORT_PATH:+:$QML2_IMPORT_PATH}"
        exec ${pkgs.kdePackages.plasma-workspace}/bin/plasmashell --no-respawn
      '')
    ];
  };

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
    serviceConfig = {
      ExecStartPost = "-${shellPython}/bin/python3 ${./spotlight-shortcut.py} ${spotlightDesktopId}";
      Restart = "on-failure";
    };
  };
}
