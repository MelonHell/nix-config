{ config, pkgs, ... }:

{
  programs.nh = {
    enable = true;
    clean = {
      enable = true;
      extraArgs = "--keep-since 14d --keep 5";
    };
  };

  environment.systemPackages = [ pkgs.libnotify ];

  environment.variables = {
    EDITOR = "code --wait";
    VISUAL = "code --wait";
  };

  programs.zsh = {
    enable = true;
    shellAliases = {
      nhs = "nh_rebuild switch";
      nhb = "nh_rebuild boot";
      nht = "nh_rebuild test";
    };
    interactiveShellInit = ''
      nh_rebuild() {
        local action=$1 rc=0
        shift
        nh os "$action" "${config.programs.nh.flake}" "$@" || rc=$?
        if (( rc == 0 )); then
          notify-send "NixOS" "nh os $action завершён"
        else
          notify-send -u critical "NixOS" "Ошибка nh os $action (код $rc)"
        fi
        return "$rc"
      }
    '';
  };
}
