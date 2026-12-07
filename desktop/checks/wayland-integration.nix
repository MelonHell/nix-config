{
  inputs,
  pkgs,
  shellConfig,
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
  shellWithProbe = pkgs.runCommand "sequoia-wayland-smoke-scene" { } ''
    cp -R ${shellConfig}/. "$out"
    chmod -R u+w "$out"
    ${lib.getExe pkgs.python3} ${./wayland-smoke-shell.py} "$out"
  '';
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
  # Settings of the shell before config.json and dock.json: the shell imports them on its first start.
  legacyShellIni = pkgs.writeText "legacy-shell.ini" ''
    [General]
    language=en
  '';
  legacyDockIni = pkgs.writeText "legacy-dock.ini" ''
    [General]
    iconSize=64
    stackView=2
    launchers=applications:org.kde.konsole.desktop, applications:org.kde.dolphin.desktop
    launchersSaved=true
  '';
  prepare = pkgs.writeShellScript "sequoia-integration-fixtures" ''
    set -eu
    mkdir -p "${legacyFlake}/home" "${home}/.config/autostart"
    install -m 0600 ${originalConfig} "${legacyFlake}/home/gpu-screen-recorder.json"
    install -m 0600 ${existingStarter} "${home}/.config/autostart/Happ.desktop"
    install -m 0600 ${starterBackup} "${home}/.config/autostart/Happ.desktop.before-home-manager"
    mkdir -p "${home}/.config/quickshell/new-ui"
    install -m 0600 ${legacyShellIni} "${home}/.config/quickshell/new-ui/shell.ini"
    install -m 0600 ${legacyDockIni} "${home}/.config/quickshell/new-ui/dock.ini"
    ${oldHome.activationPackage}/activate
    test -L "${home}/.config/gpu-screen-recorder/config_ui"
    touch "${home}/fixtures-ready"
  '';
in
pkgs.testers.runNixOSTest {
  name = "sequoia-wayland-integration";
  node.pkgsReadOnly = false;

  nodes.machine =
    { lib, pkgs, ... }:
    let
      appearance = import ../appearance.nix { inherit lib; };
      sequoiaTheme = pkgs.callPackage ../packages/sequoia-theme { inherit appearance; };
      smokeBus = "unix:path=%t/sequoia-smoke/bus";
      smokeDisplay = "wayland-sequoia-smoke";
      waitForSocket = pkgs.writeShellScript "sequoia-wait-for-socket" ''
        for attempt in {1..100}; do
          [[ ! -S "$1" ]] || exit 0
          sleep 0.1
        done
        echo "Timed out waiting for $1" >&2
        exit 1
      '';
    in
    {
      imports = [
        inputs.self.nixosModules.sequoiaShell
        inputs.home-manager.nixosModules.home-manager
        ../../home/nixos.nix
        ../../system/keyboard.nix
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

      # Keep the login compositor on its real seat. The shell uses two deterministic virtual outputs.
      systemd.user.services = {
        sequoia-smoke-bus = {
          partOf = [ "graphical-session.target" ];
          environment.WAYLAND_DISPLAY = smokeDisplay;
          serviceConfig = {
            RuntimeDirectory = "sequoia-smoke";
            ExecStart = "${pkgs.dbus}/bin/dbus-daemon --session --nofork --address=${smokeBus}";
          };
        };
        sequoia-smoke-compositor = {
          partOf = [ "graphical-session.target" ];
          requires = [ "sequoia-smoke-bus.service" ];
          after = [ "sequoia-smoke-bus.service" ];
          environment.DBUS_SESSION_BUS_ADDRESS = smokeBus;
          serviceConfig = {
            ExecStartPre = "${waitForSocket} %t/sequoia-smoke/bus";
            ExecStart = "${pkgs.kdePackages.kwin}/bin/kwin_wayland --virtual --socket ${smokeDisplay} --width 1280 --height 800 --output-count 2 --no-lockscreen";
          };
        };
        sequoia-shell = {
          requires = [ "sequoia-smoke-compositor.service" ];
          after = [ "sequoia-smoke-compositor.service" ];
          environment = {
            DBUS_SESSION_BUS_ADDRESS = smokeBus;
            WAYLAND_DISPLAY = smokeDisplay;
          };
          serviceConfig.ExecStartPre = "${waitForSocket} %t/${smokeDisplay}";
        };
      };
      environment.etc."xdg/quickshell/sequoia-shell".source = lib.mkForce shellWithProbe;
      environment.systemPackages = [
        sequoiaTheme
        sequoiaTheme.decoration
        pkgs.kdePackages.kate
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
      home-manager.sharedModules = [
        { _module.args.sequoiaAppearance = appearance; }
        inputs.plasma-manager.homeModules.plasma-manager
        (import ../home { inherit sequoiaTheme; })
      ];
      home-manager.users.${username} = {
        imports = [ ../../home/session.nix ];
        home.stateVersion = "26.05";
      };
      systemd.services.sequoia-test-fixtures = {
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
    ${builtins.readFile ./wayland-integration.py}
  '';
}
