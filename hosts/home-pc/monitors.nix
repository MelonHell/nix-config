{ pkgs, ... }:

let
  monitorLayout = pkgs.writeShellApplication {
    name = "monitor-layout";
    runtimeInputs = [
      pkgs.jq
      pkgs.kdePackages.libkscreen
    ];
    text = ''
      oled_position=0,0
      dell_position=2560,360
      dell_priority=1
      layout=$(kscreen-doctor -j)
      needs_update=$(jq -c \
        --arg oled_position "$oled_position" \
        --arg dell_position "$dell_position" \
        --argjson dell_priority "$dell_priority" '
        def position: .pos | "\(.x),\(.y)";
        [ .outputs[] | select(.connected and .enabled) ] | INDEX(.name) |
        (."DP-2" != null and ."DP-3" != null) and
        ((."DP-2" | position) != $oled_position or
         (."DP-3" | position) != $dell_position or ."DP-3".priority != $dell_priority)
      ' <<< "$layout")
      if [[ "$needs_update" == true ]]; then
        exec kscreen-doctor \
          "output.DP-2.position.$oled_position" \
          "output.DP-3.position.$dell_position" \
          "output.DP-3.priority.$dell_priority"
      fi
    '';
  };
  monitorWake = pkgs.writeShellApplication {
    name = "monitor-wake";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.kdePackages.libkscreen
    ];
    text = ''
      sleep 1
      if dpms_state=$(timeout 3s kscreen-doctor --dpms show) && [[ $dpms_state == *": off"* ]]; then
        echo "Display is still off after input, requesting DPMS on"
        exec timeout 5s kscreen-doctor --dpms on
      fi
    '';
  };
in
{
  home-manager.users.melonhell.systemd.user.services.monitor-layout = {
    Unit = {
      Description = "Set the home-pc monitor layout";
      After = [ "plasma-kwin_wayland.service" ];
      Requisite = [ "plasma-kwin_wayland.service" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      Type = "oneshot";
      ExecStart = "${monitorLayout}/bin/monitor-layout";
      TimeoutStartSec = 10;
    };
    Install.WantedBy = [ "plasma-workspace-wayland.target" ];
  };
  home-manager.users.melonhell.systemd.user.services.monitor-wake = {
    Unit = {
      Description = "Wake displays after input";
      After = [ "plasma-kwin_wayland.service" ];
      Requisite = [ "plasma-kwin_wayland.service" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${pkgs.swayidle}/bin/swayidle -C /dev/null -S seat0 -w timeout 5 : resume ${monitorWake}/bin/monitor-wake";
      Restart = "always";
      RestartSec = 2;
      # swayidle runs resume hooks on SIGTERM.
      KillSignal = "SIGKILL";
    };
    Install.WantedBy = [ "plasma-workspace-wayland.target" ];
  };
}
