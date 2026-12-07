{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:
{
  services.voxtype = {
    enable = true;
    package = pkgs.voxtype-vulkan;
    loadModels = [ "small" ];

    settings = {
      state_file = "auto";
      hotkey.enabled = false;
      osd.frontend = "quickshell";
      whisper = {
        model = "small";
        language = [
          "ru"
          "en"
        ];
      };
      output = {
        mode = "paste";
        paste_keys = "shift+insert";
        restore_clipboard = true;
        driver_order = [ "ydotool" ];
      };
    };

    environment = {
      PATH = lib.makeBinPath [
        pkgs.coreutils
        pkgs.quickshell
        pkgs.which
        pkgs.ydotool
        config.services.voxtype.package
      ];
      inherit (osConfig.environment.variables) YDOTOOL_SOCKET;
    };
  };

  xdg.dataFile."kglobalaccel/org.voxtype.Voxtype.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Voxtype Dictation
    Exec=${lib.getExe config.services.voxtype.package} record toggle
    StartupNotify=false
    X-KDE-Shortcuts=Meta+Alt+V
  '';

  xdg.dataFile."voxtype/quickshell".source = "${config.services.voxtype.package.src}/quickshell";
}
