{
  config,
  lib,
  pkgs,
  ...
}:

let
  inherit (import ../../appearance.nix { inherit lib; }) scheme;
  palette = scheme.desktop;
  stylesheet = pkgs.replaceVars ./sequoia.css {
    colorScheme = if scheme.dark then "dark" else "light";
    background = palette.windowBackground;
    foreground = palette.windowText;
    header = palette.headerBackground;
    headerText = palette.headerText;
    inactiveHeader = palette.inactiveHeaderBackground;
    inactiveHeaderText = palette.inactiveHeaderText;
    tab = palette.windowAlternateBackground;
    button = palette.complementaryAlternateBackground;
    field = palette.kvantumInputBackground;
    panel = palette.complementaryBackground;
    border = palette.kvantumMidLightShade;
    accent = palette.selectionBackground;
    accentText = palette.selectionText;
    focus = palette.kvantumInputFocus;
  };
in
{
  config.programs.firefox.package = lib.mkIf config.programs.firefox.enable (
    lib.mkDefault (
      pkgs.firefox.overrideAttrs (previous: {
        buildCommand = previous.buildCommand + ''
          omni="$out/lib/firefox/browser/omni.ja"
          ${pkgs.python3}/bin/python ${./patch-omni.py} "$omni" ${stylesheet} "$TMPDIR/omni.ja"
          mv -T "$TMPDIR/omni.ja" "$omni"
        '';
      })
    )
  );
}
