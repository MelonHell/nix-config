{
  inputs,
  pkgs,
}:

let
  inherit (pkgs) lib;
  username = "smoke";
  home = "/home/${username}";
  legacyFlake = "${home}/old-flake";
  oldHome = inputs.home-manager.lib.homeManagerConfiguration {
    inherit pkgs;
    modules = [
      (
        { config, ... }:
        {
          home.username = username;
          home.homeDirectory = home;
          home.stateVersion = "26.05";
          xdg.configFile."gpu-screen-recorder/config_ui".source =
            config.lib.file.mkOutOfStoreSymlink "${legacyFlake}/home/gpu-screen-recorder.json";
        }
      )
    ];
  };
  originalConfig = pkgs.writeText "legacy-gsr-fixture.json" ''
    { "main": { "notification_speed": "slow", "local_setting": true },
      "streaming": { "custom": { "token": "synthetic-fixture" } },
      "replay": { "time": 123 } }
  '';
  existingStarter = pkgs.writeText "legacy-happ.desktop" ''
    [Desktop Entry]
    Type=Application
    Name=First legacy Happ
    Exec=happ --autostart
  '';
  starterBackup = pkgs.writeText "legacy-happ.desktop.before-home-manager" ''
    [Desktop Entry]
    Type=Application
    Name=Second legacy Happ
    Exec=happ --autostart
  '';
  prepare = pkgs.writeShellScript "home-session-fixtures" ''
    set -eu
    mkdir -p "${legacyFlake}/home" "${home}/.config/autostart"
    install -m 0600 ${originalConfig} "${legacyFlake}/home/gpu-screen-recorder.json"
    install -m 0600 ${existingStarter} "${home}/.config/autostart/Happ.desktop"
    install -m 0600 ${starterBackup} "${home}/.config/autostart/Happ.desktop.before-home-manager"
    ${oldHome.activationPackage}/activate
    test -L "${home}/.config/gpu-screen-recorder/config_ui"
    touch "${home}/fixtures-ready"
  '';
in
pkgs.testers.runNixOSTest {
  name = "home-session-integration";
  node.pkgsReadOnly = false;

  nodes.machine =
    { pkgs, ... }:
    {
      imports = [
        inputs.home-manager.nixosModules.home-manager
        ./nixos.nix
        ../system/keyboard.nix
      ];

      virtualisation.memorySize = 3072;
      virtualisation.cores = 4;
      nix.enable = true;
      services.xserver.enable = true;
      services.desktopManager.plasma6.enable = true;
      users.users.${username} = {
        isNormalUser = true;
        uid = 1000;
        initialPassword = "smoke";
      };
      services.displayManager = {
        defaultSession = "plasma";
        autoLogin = {
          enable = true;
          user = username;
        };
        sddm = {
          enable = true;
          autoLogin.relogin = true;
        };
      };

      environment.systemPackages = [
        pkgs.jq
        (pkgs.writeShellScriptBin "happ" ''
          test "$1" = --autostart || exit 1
          printf '%s\n' "$$" >> "$HOME/happ-logins"
          exec ${lib.getExe' pkgs.coreutils "sleep"} infinity
        '')
        (pkgs.writeShellScriptBin "gsr-ui" "exit 0")
        (pkgs.writeShellScriptBin "AyuGram" "exit 0")
      ];

      programs.nh.flake = legacyFlake;
      programs.gpu-screen-recorder.ui.enable = true;
      home-manager.sharedModules = [
        inputs.nix-sequoia.inputs.plasma-manager.homeModules.plasma-manager
        { programs.plasma.enable = true; }
      ];
      home-manager.users.${username} = ./session.nix;
      systemd.services.home-session-test-fixtures = {
        before = [ "home-manager-${username}.service" ];
        after = [
          "nix-daemon.socket"
          "register-nix-paths.service"
        ];
        requiredBy = [ "home-manager-${username}.service" ];
        path = [ pkgs.nix ];
        unitConfig.ConditionPathExists = "!${home}/fixtures-ready";
        serviceConfig = {
          Type = "oneshot";
          User = username;
          ExecStart = prepare;
        };
      };
    };

  testScript = { ... }: ''
    original_config = "${originalConfig}"
    existing_starter = "${existingStarter}"
    starter_backup = "${starterBackup}"
    ${builtins.readFile ./session-check.py}
  '';
}
