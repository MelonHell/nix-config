{
  pkgs,
  lib,
  source,
  language,
}:

let
  upstream = import "${source}/nix/packages.nix" { inherit pkgs language; };
  task-manager = upstream.task-manager.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./shared-dock-launchers.patch ];
    patchFlags = [ "-p3" ];
  });
in
{
  inherit task-manager;
  inherit (upstream)
    menu-style
    rounded-corners
    ;

  global-menu = upstream.global-menu.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./file-manager-name.patch ];
    propagatedBuildInputs = [ task-manager ];
  });

  theme-assets = upstream.theme-assets.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      ./launcher-favorites.patch
      ./shared-dock-launchers.patch
    ];
    postInstall = (old.postInstall or "") + ''
      theme="$out/share/plasma/look-and-feel/org.kde.mac-tahoe-liquid-kde.dark/contents"
      chmod u+w "$theme/defaults"
      printf '\n[Wallpaper]\nImage=MacExuma\n' >> "$theme/defaults"
      install -m644 ${../../home/plasma/panels.js} "$theme/layouts/org.kde.plasma.desktop-layout.js"
      ${pkgs.python3}/bin/python3 ${./matte-panels.py} "$out/share/plasma/desktoptheme/MacTahoeLiquidKde-Dark"
    '';
  });

  about-info = pkgs.writeScriptBin "mac-tahoe-about-info" (
    lib.replaceStrings
      [ "#!/usr/bin/env python3" "@THEME_VERSION@" ]
      [ "#!${pkgs.python3}/bin/python3" upstream.theme-assets.version ]
      (builtins.readFile "${source}/src/scripts/about_info.py")
  );
}
