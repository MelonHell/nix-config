{
  config,
  lib,
  osConfig,
  ...
}:

let
  xkb = osConfig.services.xserver.xkb;
in
{
  imports = [ ./keepassxc.nix ];

  home.stateVersion = "26.05";

  xdg.userDirs = {
    enable = true;
    createDirectories = true;
  };

  xdg.configFile."gpu-screen-recorder/config_ui".source =
    config.lib.file.mkOutOfStoreSymlink "${osConfig.programs.nh.flake}/home/gpu-screen-recorder.json";

  xdg.configFile."autostart/gpu-screen-recorder-ui.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=GPU Screen Recorder
    Exec=gsr-ui launch-daemon
  '';

  xdg.configFile."autostart/Happ.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Happ
    Exec=happ --autostart
    Icon=happ
  '';

  xdg.configFile."autostart/com.ayugram.desktop.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Telegram
    Exec=env DESKTOPINTEGRATION=1 AyuGram
    Icon=org.telegram.desktop
  '';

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
