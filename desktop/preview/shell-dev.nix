{ lib, pkgs, ... }:

# Hot reload for the preview: the VM runs the shell from a live copy of the working tree
# (SHARED_DIR mounted at /tmp/shared) instead of the packaged one.
let
  source = "/tmp/shared/quickshell";
  live = "/tmp/sequoia-shell-live";
  sync = pkgs.writeShellApplication {
    name = "sync-quickshell";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.rsync
      pkgs.qt6.qtshadertools
    ];
    text = builtins.readFile ./dev-sync.sh;
  };
  watch = pkgs.writeShellApplication {
    name = "sequoia-shell-dev-sync";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.systemd
    ];
    text = ''
      rm -rf "${live}"
      if [[ ! -f "${source}/shell.qml" ]]; then
        # No working tree mounted: run the packaged shell.
        ln -s "${pkgs.callPackage ../nixos/shell-tree.nix { }}" "${live}"
        systemd-notify --ready
        exec sleep infinity
      fi
      ${sync}/bin/sync-quickshell "${source}" "${live}" || true
      systemd-notify --ready
      # virtiofs gives the guest no inotify events for host-side changes.
      while sleep 0.4; do
        if [[ "$(${sync}/bin/sync-quickshell "${source}" "${live}")" == shaders ]]; then
          echo "shader changed, restarting the shell"
          systemctl --user --no-block restart sequoia-shell.service
        fi
      done
    '';
  };
in
{
  config.virtualisation.vmVariant = {
    # The shell and Plasma's desktop menu both start from /etc/xdg/quickshell/sequoia-shell.
    environment.etc."xdg/quickshell/sequoia-shell".source = lib.mkForce live;

    systemd.user.services.sequoia-shell = {
      requires = [ "sequoia-shell-dev-sync.service" ];
      after = [ "sequoia-shell-dev-sync.service" ];
      # Edits to QML must reach the running shell.
      environment.QS_DISABLE_FILE_WATCHER = lib.mkForce null;
    };

    systemd.user.services.sequoia-shell-dev-sync = {
      description = "Mirror the working tree's shell into the preview";
      partOf = [ "graphical-session.target" ];
      serviceConfig = {
        Type = "notify";
        NotifyAccess = "all";
        ExecStart = lib.getExe watch;
        Restart = "on-failure";
      };
    };
  };
}
