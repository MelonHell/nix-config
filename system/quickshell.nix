{
  inputs,
  lib,
  pkgs,
  ...
}:

let
  desktopMenus = pkgs.callPackage ../packages/plasma-desktop { };
  sequoiaTheme = pkgs.callPackage ../packages/sequoia-theme { inherit (inputs) plasma-manager; };
  lockscreen = pkgs.callPackage ../packages/sequoia-lockscreen {
    inherit (sequoiaTheme) sessionArtwork;
  };
  loginScreen = pkgs.callPackage ../packages/sequoia-sddm {
    inherit (sequoiaTheme) sessionArtwork;
  };
  gtkSettings = lib.generators.toINI { } { Settings = sequoiaTheme.gtkSettings; };
  windowFrame = import ../home/plasma/window-frame.nix;
  shellPython = pkgs.python3.withPackages (ps: [ ps.dbus-next ]);
  spotlightDesktopId = "org.melonhell.new-ui-spotlight.desktop";
  spotlight = pkgs.writeShellScript "toggle-spotlight-apps" ''
    config="$(${pkgs.coreutils}/bin/readlink "$XDG_RUNTIME_DIR/new-ui-shell")" || exit 1
    exec ${pkgs.quickshell}/bin/qs ipc -p "$config" --any-display call spotlight toggleApps
  '';
  syncShell = pkgs.writeShellApplication {
    name = "sync-quickshell";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.rsync
      pkgs.qt6.qtshadertools
    ];
    text = builtins.readFile ./quickshell-assets.sh;
  };
in
{
  imports = [ ./quickshell-migration.nix ];

  fonts = {
    packages = with inputs.apple-fonts.packages.${pkgs.stdenv.hostPlatform.system}; [
      sf-pro
      sf-mono
    ];
    fontconfig.defaultFonts = {
      sansSerif = lib.mkBefore [ sequoiaTheme.fonts.general.family ];
      monospace = lib.mkBefore [ sequoiaTheme.fonts.fixedWidth.family ];
    };
  };

  environment.systemPackages = [
    sequoiaTheme
    sequoiaTheme.decoration
    sequoiaTheme.gtkTheme
    loginScreen
    pkgs.kdePackages.plasma-nm
    pkgs.apple-cursor
    pkgs.libsForQt5.qtstyleplugin-kvantum
    pkgs.qt6Packages.qtstyleplugin-kvantum
    (pkgs.callPackage ../packages/kde-rounded-corners { })
    (pkgs.callPackage ../packages/shell-material { })
    (pkgs.whitesur-icon-theme.override { themeVariants = [ "default" ]; })
    (pkgs.writeShellScriptBin "shell-appmenu" ''
      exec ${shellPython}/bin/python3 ${../home/plasma/quickshell/services/appmenu.py}
    '')
    (pkgs.writeShellScriptBin "shell-keep-awake" ''
      exec ${shellPython}/bin/python3 ${../home/plasma/quickshell/services/keep-awake.py}
    '')
    (pkgs.writeShellScriptBin "shell-removable-devices" ''
      exec ${shellPython}/bin/python3 ${../home/plasma/quickshell/services/removable-devices.py} ${pkgs.kdePackages.dolphin}/bin/dolphin
    '')
    (pkgs.writeShellScriptBin "dock-indicators" ''
      exec ${shellPython}/bin/python3 ${../home/plasma/quickshell/services/indicators.py}
    '')
    (pkgs.writeTextDir "share/kglobalaccel/${spotlightDesktopId}" ''
      [Desktop Entry]
      Type=Application
      Name=Spotlight
      Exec=${spotlight}
      Icon=system-search
      StartupNotify=false
      X-KDE-Shortcuts=Meta
    '')
    pkgs.quickshell
  ];

  services.displayManager.sddm = {
    theme = loginScreen.themeName;
    extraPackages = [ pkgs.kdePackages.plasma-nm ];
    settings.Theme = {
      CursorTheme = sequoiaTheme.cursorTheme;
      CursorSize = 24;
    };
  };

  environment.etc."xdg/kdeglobals".source = sequoiaTheme.kdeglobals;
  environment.etc."xdg/kcminputrc".text = lib.generators.toINI { } {
    Mouse.cursorTheme = sequoiaTheme.cursorTheme;
  };
  environment.etc."xdg/gtk-3.0/settings.ini".text = gtkSettings;
  environment.etc."xdg/gtk-4.0/settings.ini".text = gtkSettings;
  programs.dconf.profiles.user.databases = [ { settings = sequoiaTheme.gtkDconfSettings; } ];
  environment.etc."xdg/plasmarc".text = lib.generators.toINI { } {
    Theme.name = sequoiaTheme.plasmaStyle;
  };
  environment.etc."xdg/ksplashrc".text = lib.generators.toINI { } {
    KSplash.Theme = sequoiaTheme.lookAndFeelId;
  };
  environment.etc."xdg/kscreenlockerrc".text = ''
    [Greeter]
    WallpaperPlugin=org.kde.image

    [Greeter][Wallpaper][org.kde.image][General]
    Image=${sequoiaTheme.wallpaper}
  '';
  environment.etc."xdg/Kvantum/kvantum.kvconfig".text = lib.generators.toINI { } {
    General.theme = sequoiaTheme.kvantumTheme;
  };

  environment.etc."xdg/new-ui-defaults/plasmanotifyrc".text = ''
    [Applications][@other]
    ShowInHistory=true
  '';

  # KScreenLocker checks that the shell's QML resolves inside its package directory.
  environment.etc."xdg/plasma-workspace/env/sequoia-lockscreen.sh".text = ''
    export XDG_DATA_DIRS="${lockscreen}/share''${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"
  '';

  environment.etc."xdg/plasma-workspace/env/new-ui-notifications.sh".text = ''
    new_ui_config_dirs=:''${XDG_CONFIG_DIRS:-/etc/xdg}:
    while :; do
      case "$new_ui_config_dirs" in
        *:/etc/xdg/new-ui-defaults:*)
          new_ui_config_dirs="''${new_ui_config_dirs%%:/etc/xdg/new-ui-defaults:*}:''${new_ui_config_dirs#*:/etc/xdg/new-ui-defaults:}"
          ;;
        *) break ;;
      esac
    done
    new_ui_config_dirs="''${new_ui_config_dirs#:}"
    new_ui_config_dirs="''${new_ui_config_dirs%:}"
    export XDG_CONFIG_DIRS="/etc/xdg/new-ui-defaults''${new_ui_config_dirs:+:$new_ui_config_dirs}"
    unset new_ui_config_dirs
  '';

  environment.etc."xdg/kwinrc".text = lib.generators.toINI { } (
    lib.recursiveUpdate {
      "org.kde.kdecoration2" = sequoiaTheme.decoration.windowDecoration;
      Plugins = {
        blurEnabled = true;
        magiclampEnabled = true;
        squashEnabled = false;
      };
    } windowFrame.kwinrc
  );

  environment.etc."xdg/breezerc".text = lib.generators.toINI { } windowFrame.breezerc;

  environment.etc."xdg/kwinrulesrc".text = lib.generators.toINI { } {
    # The shadow provides padding for the outer outline.
    chatgpt-shadow = {
      Description = "ChatGPT window shadow";
      wmclass = "chatgpt";
      wmclassmatch = 1;
      wmclasscomplete = false;
      types = 1;
      decorationpolicy = "shadow";
      decorationpolicyrule = 2;
    };
  };

  environment.etc."xdg/quickshell/new-ui".source = pkgs.runCommand "new-ui-quickshell" { } ''
    ${syncShell}/bin/sync-quickshell ${../home/plasma/quickshell} "$out"
  '';

  # Folder View and its patched QML plugin must both take precedence in plasmashell.
  systemd.user.services.plasma-plasmashell = {
    overrideStrategy = "asDropin";
    enableDefaultPath = false;
    serviceConfig.ExecStart = [
      ""
      (pkgs.writeShellScript "start-sequoia-plasmashell" ''
        export XDG_DATA_DIRS="${desktopMenus}/share''${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"
        export QML2_IMPORT_PATH="${desktopMenus}/lib/qt-6/qml''${QML2_IMPORT_PATH:+:$QML2_IMPORT_PATH}"
        exec ${pkgs.kdePackages.plasma-workspace}/bin/plasmashell --no-respawn
      '')
    ];
  };

  systemd.user.services.new-ui-dock = {
    description = "Quickshell desktop shell";
    # KDE resolves launchers with TryExec against the graphical session's PATH.
    enableDefaultPath = false;
    partOf = [ "graphical-session.target" ];
    after = [ "plasma-plasmashell.service" ];
    wantedBy = [ "plasma-workspace-wayland.target" ];
    script = ''
      packaged=/etc/xdg/quickshell/new-ui
      source_dir="''${NEW_UI_SHELL_SOURCE:-}"
      if [[ -z "$source_dir" || ! -f "$source_dir/shell.qml" ]]; then
        ${pkgs.coreutils}/bin/ln -sfnT "$packaged" "$XDG_RUNTIME_DIR/new-ui-shell"
        exec ${pkgs.quickshell}/bin/qs -p "$packaged"
      fi

      live="$XDG_RUNTIME_DIR/new-ui-dock"
      ${syncShell}/bin/sync-quickshell "$source_dir" "$live"
      ${pkgs.coreutils}/bin/ln -sfnT "$live" "$XDG_RUNTIME_DIR/new-ui-shell"
      (
        while ${pkgs.coreutils}/bin/sleep 0.4; do
          if [[ "$(${syncShell}/bin/sync-quickshell "$source_dir" "$live")" == shaders ]]; then
            ${pkgs.systemd}/bin/systemctl --user --no-block restart new-ui-dock.service
          fi
        done
      ) &
      exec ${pkgs.quickshell}/bin/qs -p "$live"
    '';
    serviceConfig = {
      ExecStartPost = "-${shellPython}/bin/python3 ${./spotlight-shortcut.py} ${spotlightDesktopId}";
      Restart = "on-failure";
    };
  };
}
