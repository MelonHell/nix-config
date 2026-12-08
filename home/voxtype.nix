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
    package = pkgs.symlinkJoin {
      name = "voxtype-with-stt";
      paths = [ pkgs.voxtype-vulkan ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      meta.mainProgram = "voxtype";
      passthru.src = pkgs.voxtype-vulkan.src;
      postBuild = ''
        wrapProgram "$out/bin/voxtype" --run ${lib.escapeShellArg ''
          if [ -z "''${VOXTYPE_WHISPER_API_KEY:-}" ]; then
            . "''${XDG_CONFIG_HOME:-$HOME/.config}/stt-service/client.env"
            export VOXTYPE_WHISPER_API_KEY="$STT_API_KEY"
          fi
        ''}
      '';
    };

    settings = {
      state_file = "auto";
      hotkey = {
        enabled = true;
        key = "RIGHTALT";
        mode = "push_to_talk";
      };
      osd.frontend = "quickshell";
      whisper = {
        mode = "remote";
        remote_endpoint = "https://stt.melonhell.ru";
        remote_model = "dictation";
        remote_timeout_secs = 300;
        language = "auto";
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
