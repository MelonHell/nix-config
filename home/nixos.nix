{ lib, pkgs, ... }:

let
  backup = pkgs.writeShellApplication {
    name = "home-manager-backup";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      umask 077
      source=$1
      state_dir="''${2:-''${XDG_STATE_HOME:-$HOME/.local/state}}/home-manager/backups"
      relative="''${source#"$HOME/"}"
      if [[ "$relative" == "$source" ]]; then
        echo 'Home Manager backup source is outside the home directory' >&2
        exit 1
      fi
      mkdir -p -- "$state_dir"
      backup_dir=$(mktemp -d -- "$state_dir/backup.XXXXXXXX")
      mkdir -p -- "$backup_dir/$(dirname -- "$relative")"
      mv -T -- "$source" "$backup_dir/$relative"
    '';
  };
in
{
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupCommand = lib.getExe backup;
    sharedModules = [
      (
        { config, lib, ... }:
        let
          autostart = "${config.xdg.configHome}/autostart";
          relative = lib.removePrefix "${config.home.homeDirectory}/" autostart;
          archiveAutostart = pkgs.writeShellApplication {
            name = "archive-home-manager-autostart";
            runtimeInputs = [ backup ];
            text = ''
              shopt -s nullglob
              autostart=${lib.escapeShellArg autostart}
              for file in "$autostart"/*.desktop.before-home-manager; do
                home-manager-backup "$file" ${lib.escapeShellArg config.xdg.stateHome}
              done
              # Abort before linking if a new collision cannot be archived.
              for new_file in "$1"/*.desktop; do
                file="$autostart/''${new_file##*/}"
                if [[ -f "$file" && ! -L "$file" ]]; then
                  home-manager-backup "$file" ${lib.escapeShellArg config.xdg.stateHome}
                fi
              done
            '';
          };
        in
        {
          home.activation.archiveAutostart =
            lib.hm.dag.entryBetween [ "linkGeneration" ] [ "writeBoundary" ]
              ''
                run ${lib.getExe archiveAutostart} "$newGenPath/home-files"/${lib.escapeShellArg relative}
              '';
        }
      )
    ];
  };
}
