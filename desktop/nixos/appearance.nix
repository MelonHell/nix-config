{ apple-fonts, sequoiaTheme }:
{ lib, pkgs, ... }:

let
  appearance = import ../appearance.nix { inherit lib; };
  kvantumThemes = pkgs.buildEnv {
    name = "sequoia-kvantum-themes";
    paths = [
      pkgs.qt6Packages.qtstyleplugin-kvantum
      sequoiaTheme
    ];
    pathsToLink = [ "/share/Kvantum" ];
  };
  lockscreen = pkgs.callPackage ../packages/sequoia-lockscreen {
    inherit (sequoiaTheme) sessionArtwork;
  };
  loginScreen = pkgs.callPackage ../packages/sequoia-sddm {
    inherit (sequoiaTheme) sessionArtwork;
  };
  gtkSettings = lib.generators.toINI { } { Settings = sequoiaTheme.gtkSettings; };
  windowFrame = import ../window-frame.nix { inherit appearance; };
  # The upstream flake needs a local macOS font to build. The release ships the Linux TTF.
  appleColorEmoji =
    pkgs.runCommand "apple-color-emoji"
      {
        src = pkgs.fetchurl {
          url = "https://github.com/samuelngs/apple-emoji-ttf/releases/download/macos-26-20260722-484daf4e/AppleColorEmoji-Linux.ttf";
          hash = "sha256-43x69iZaxKCvbVe8ZehhCad22ZZug0MzRVf2PaSCUW8=";
        };
      }
      ''
        install -Dm644 "$src" "$out/share/fonts/truetype/AppleColorEmoji.ttf"
      '';
in
{
  fonts = {
    packages = with apple-fonts.packages.${pkgs.stdenv.hostPlatform.system}; [
      sf-pro
      sf-mono
      appleColorEmoji
    ];
    fontconfig.defaultFonts = {
      sansSerif = lib.mkBefore [ sequoiaTheme.fonts.general.family ];
      monospace = lib.mkBefore [ sequoiaTheme.fonts.fixedWidth.family ];
      emoji = lib.mkBefore [
        "Apple Color Emoji"
        "Noto Color Emoji"
      ];
    };
  };

  environment.systemPackages = [
    sequoiaTheme
    sequoiaTheme.decoration
    sequoiaTheme.gtkTheme
    loginScreen
    pkgs.kdePackages.plasma-nm
    pkgs.apple-cursor
    # Qt5 looks in the plugin’s share directory, which this package links to qt6Kvantum.
    (pkgs.libsForQt5.qtstyleplugin-kvantum.override { qt6Kvantum = kvantumThemes; })
    pkgs.qt6Packages.qtstyleplugin-kvantum
    (pkgs.callPackage ../packages/kde-rounded-corners { })
    (pkgs.whitesur-icon-theme.override { themeVariants = [ "default" ]; })
  ];

  services.displayManager.sddm = {
    theme = loginScreen.themeName;
    extraPackages = [ pkgs.kdePackages.plasma-nm ];
    settings.Theme = {
      CursorTheme = sequoiaTheme.cursorTheme;
      CursorSize = appearance.metrics.cursorSize;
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

  # KScreenLocker checks that the shell's QML resolves inside its package directory.
  environment.etc."xdg/plasma-workspace/env/sequoia-lockscreen.sh".text = ''
    export XDG_DATA_DIRS="${lockscreen}/share''${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"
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
}
