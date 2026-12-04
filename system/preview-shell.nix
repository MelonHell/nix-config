{ pkgs, inputs, ... }:

let
  shellPython = pkgs.python3.withPackages (ps: [ ps.dbus-next ]);
  syncShell = pkgs.writeShellApplication {
    name = "sync-preview-shell";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.rsync
      pkgs.qt6.qtshadertools
    ];
    text = builtins.readFile ./preview-shell-assets.sh;
  };
in
{
  fonts.packages = [ inputs.apple-fonts.packages.${pkgs.stdenv.hostPlatform.system}.sf-pro ];

  environment.systemPackages = [
    (pkgs.callPackage ../packages/shell-material { })
    (pkgs.writeShellScriptBin "shell-appmenu" ''
      exec ${shellPython}/bin/python3 ${../home/plasma/quickshell/services/appmenu.py}
    '')
    (pkgs.writeShellScriptBin "dock-indicators" ''
      exec ${shellPython}/bin/python3 ${../home/plasma/quickshell/services/indicators.py}
    '')
    pkgs.quickshell
  ];

  environment.etc."xdg/quickshell/new-ui".source = pkgs.runCommand "new-ui-quickshell" { } ''
    ${syncShell}/bin/sync-preview-shell ${../home/plasma/quickshell} "$out"
  '';

  systemd.user.services.new-ui-dock = {
    description = "Quickshell desktop shell";
    # KDE resolves launchers with TryExec against the graphical session's PATH.
    enableDefaultPath = false;
    environment.NEW_UI_PREVIEW_DISPLAY = "${pkgs.writeShellScript "sequoia-display" ''
      exec ${pkgs.python3}/bin/python3 ${./preview-display.py} "$@"
    ''}";
    partOf = [ "graphical-session.target" ];
    after = [ "plasma-plasmashell.service" ];
    wantedBy = [ "plasma-workspace-wayland.target" ];
    script = ''
      packaged=/etc/xdg/quickshell/new-ui
      source_dir=/tmp/shared/quickshell
      if [[ ! -f "$source_dir/shell.qml" ]]; then
        ${pkgs.coreutils}/bin/ln -sfnT "$packaged" "$XDG_RUNTIME_DIR/new-ui-shell"
        exec ${pkgs.quickshell}/bin/qs -p "$packaged"
      fi

      live="$XDG_RUNTIME_DIR/new-ui-dock"
      ${syncShell}/bin/sync-preview-shell "$source_dir" "$live"
      ${pkgs.coreutils}/bin/ln -sfnT "$live" "$XDG_RUNTIME_DIR/new-ui-shell"
      (
        while ${pkgs.coreutils}/bin/sleep 0.4; do
          if [[ "$(${syncShell}/bin/sync-preview-shell "$source_dir" "$live")" == shaders ]]; then
            ${pkgs.systemd}/bin/systemctl --user --no-block restart new-ui-dock.service
          fi
        done
      ) &
      exec ${pkgs.quickshell}/bin/qs -p "$live"
    '';
    serviceConfig = {
      Restart = "on-failure";
    };
  };
}
