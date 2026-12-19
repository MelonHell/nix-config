{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:

let
  xkb = osConfig.services.xserver.xkb;
  enableGsr = osConfig.programs.gpu-screen-recorder.ui.enable;
in
{
  imports = lib.optional enableGsr ./gpu-screen-recorder.nix;

  systemd.user.sessionVariables.SSH_AUTH_SOCK = "${config.home.homeDirectory}/.bitwarden-ssh-agent.sock";

  xdg.autostart.enable = true;

  # KWallet ships D-Bus activation under org.kde.secretservicecompat.
  xdg.dataFile."dbus-1/services/org.freedesktop.secrets.service".text = ''
    [D-BUS Service]
    Name=org.freedesktop.secrets
    Exec=${pkgs.kdePackages.kwallet}/bin/ksecretd
  '';

  xdg.configFile =
    lib.optionalAttrs enableGsr {
      "autostart/gpu-screen-recorder-ui.desktop".text = ''
        [Desktop Entry]
        Type=Application
        Name=GPU Screen Recorder
        Exec=gsr-ui launch-daemon
      '';
    }
    // {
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
    kscreenlocker.autoLock = lib.mkDefault false;
    input.keyboard = {
      layouts = map (layout: { inherit layout; }) (lib.splitString "," xkb.layout);
      options = lib.splitString "," xkb.options;
      switchingPolicy = "global";
    };
    powerdevil.AC = {
      autoSuspend.action = lib.mkDefault "nothing";
      turnOffDisplay = {
        idleTimeout = lib.mkDefault 300;
        idleTimeoutWhenLocked = lib.mkDefault "immediately";
      };
    };
    configFile = {
      kwalletrc = {
        Wallet.Enabled = true;
        "org.freedesktop.secrets".apiEnabled = true;
      };
      powerdevilrc."AC/Display".TurnOffDisplayWhenIdle = lib.mkDefault true;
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
