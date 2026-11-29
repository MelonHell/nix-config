{ config, pkgs, ... }:

{
  programs.nh = {
    enable = true;
    flake = "/home/melonhell/config";
  };

  environment.systemPackages = [ pkgs.libnotify ];

  programs.zsh = {
    enable = true;
    shellAliases = {
      nhs = "nh_rebuild switch";
      nhb = "nh_rebuild boot";
      nht = "nh_rebuild test";
    };
    interactiveShellInit = ''
      source ${pkgs.zsh-fzf-tab}/share/fzf-tab/fzf-tab.plugin.zsh
      if [[ -o zle ]]; then
        source ${pkgs.fzf}/share/fzf/key-bindings.zsh
        source ${pkgs.fzf}/share/fzf/completion.zsh
      fi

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
