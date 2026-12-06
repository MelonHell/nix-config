{ apple-fonts, sequoiaTheme }:
{
  config,
  lib,
  pkgs,
  sequoiaAppearance,
  ...
}:

let
  appearance = sequoiaAppearance;
  loginScreen = pkgs.callPackage ../packages/sequoia-sddm {
    inherit (sequoiaTheme) sessionArtwork;
  };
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
  config = lib.mkIf config.sequoia.enable {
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

    programs.dconf.profiles.user.databases = [ { settings = sequoiaTheme.gtkDconfSettings; } ];

    environment.etc =
      lib.mapAttrs' (
        file: groups:
        lib.nameValuePair "xdg/${file}" {
          # kscreenlockerrc nests groups as [A][B], which the default section escaping would break.
          text = lib.generators.toINI { mkSectionName = name: name; } groups;
        }
      ) (removeAttrs sequoiaTheme.kdeSettings.system [ "kdeglobals" ])
      // {
        # The generated file also carries the palette and fonts.
        "xdg/kdeglobals".source = sequoiaTheme.kdeglobals;
        # The patched Plasma lock screen links its artwork from here.
        "sequoia/session".source = sequoiaTheme.sessionArtwork;
      };
  };
}
