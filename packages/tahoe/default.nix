{
  pkgs,
  lib,
  source,
  language,
}:

let
  upstream = import "${source}/nix/packages.nix" { inherit pkgs language; };
in
{
  inherit (upstream)
    menu-style
    task-manager
    acrylic-glass
    rounded-corners
    ;

  global-menu = upstream.global-menu.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./file-manager-name.patch ];
  });

  theme-assets = upstream.theme-assets.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./launcher-favorites.patch ];
    postInstall = (old.postInstall or "") + ''
      mkdir -p "$out/share/kwin/"{scripts,effects}
      cp -r ${source}/src/offline/kwin-scripts/mttkde-dock-follows-screen "$out/share/kwin/scripts/"
      cp -r ${source}/src/offline/kwin-effects/dock-flush "$out/share/kwin/effects/mttkde_dock_flush"

      theme="$out/share/plasma/look-and-feel/org.kde.mac-tahoe-liquid-kde.dark/contents"
      chmod u+w "$theme/defaults"
      printf '\n[Wallpaper]\nImage=MacExuma\n' >> "$theme/defaults"
      install -m644 ${../../home/plasma/panels.js} "$theme/layouts/org.kde.plasma.desktop-layout.js"
    '';
  });

  about-info = pkgs.writeScriptBin "mac-tahoe-about-info" (
    lib.replaceStrings
      [ "#!/usr/bin/env python3" "@THEME_VERSION@" ]
      [ "#!${pkgs.python3}/bin/python3" upstream.theme-assets.version ]
      (builtins.readFile "${source}/src/scripts/about_info.py")
  );
}
