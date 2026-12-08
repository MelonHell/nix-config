{
  lib,
  osConfig,
  ...
}:

let
  xkb = osConfig.services.xserver.xkb;
in
{
  imports = [ ./gpu-screen-recorder.nix ];

  xdg.configFile = {
    "autostart/gpu-screen-recorder-ui.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=GPU Screen Recorder
      Exec=gsr-ui launch-daemon
    '';

    "autostart/Happ.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=Happ
      Exec=happ --autostart
      Icon=happ
    '';

    "autostart/com.ayugram.desktop.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=Telegram
      Exec=env DESKTOPINTEGRATION=1 AyuGram
      Icon=org.telegram.desktop
    '';
  };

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
    powerdevil.AC = {
      autoSuspend.action = "nothing";
      turnOffDisplay = {
        idleTimeout = 300;
        idleTimeoutWhenLocked = "immediately";
      };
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
