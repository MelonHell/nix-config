{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:

let
  managed = {
    main = {
      exclude_metadata = false;
      notification_speed = "fast";
      rounded_corners = true;
    };
  };
  seed = {
    main = {
      config_file_version = 3;
      show_tray_icon = true;
    };
    replay = {
      container = "mp4";
      replay_storage = "ram";
      time = 600;
      turn_on_replay_automatically_mode = "turn_on_at_system_startup";
      save_hotkey = {
        key = 76;
        modifiers = 4;
      };
      record_options = {
        codec = "hevc";
        fps = 60;
      };
    };
  };
  settings = pkgs.writeText "gpu-screen-recorder-settings.json" (
    builtins.toJSON {
      inherit managed seed;
    }
  );
  legacyFlake = osConfig.programs.nh.flake;
  legacy =
    if legacyFlake == null || legacyFlake == "" then
      ""
    else
      "${legacyFlake}/home/gpu-screen-recorder.json";
in
{
  home.activation.activateGpuScreenRecorder =
    lib.hm.dag.entryBetween [ "linkGeneration" ] [ "writeBoundary" ]
      ''
        run ${lib.getExe pkgs.python3} ${./gpu-screen-recorder.py} ${settings} \
          ${lib.escapeShellArg "${config.xdg.configHome}/gpu-screen-recorder/config_ui"} \
          ${lib.escapeShellArg "${config.xdg.stateHome}/home-manager/gpu-screen-recorder"} \
          ${lib.escapeShellArg legacy}
      '';
}
