{ lib, osConfig, ... }:

let
  xkb = osConfig.services.xserver.xkb;
in
{
  home.stateVersion = "26.05";

  xdg.userDirs = {
    enable = true;
    createDirectories = true;
  };

  programs.plasma = {
    input.keyboard = {
      layouts = map (layout: { inherit layout; }) (lib.splitString "," xkb.layout);
      options = lib.splitString "," xkb.options;
      switchingPolicy = "global";
    };
    powerdevil.AC.turnOffDisplay = {
      idleTimeout = 3600;
      idleTimeoutWhenLocked = 60;
    };
    configFile = {
      powerdevilrc."AC/Display".TurnOffDisplayWhenIdle = true;
      kwinrc.Effect-overview.BorderActivate = 9;
    };
    window-rules = [
      {
        # The Wayland app ID "orca" also matches the screen reader's desktop file.
        description = "Orca IDE desktop file";
        match.window-class = "orca-ide orca";
        apply.desktopfile = {
          value = "orca-ide";
          apply = "force";
        };
      }
    ];
  };
}
