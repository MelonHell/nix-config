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
      hotkey = {
        enabled = true;
        key = "RIGHTALT";
        mode = "push_to_talk";
      };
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

  xdg.dataFile."voxtype/quickshell".source = "${config.services.voxtype.package.src}/quickshell";
}
