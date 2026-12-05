{
  config,
  lib,
  pkgs,
  ...
}:

let
  appearance = import ../../appearance.nix { inherit lib; };
  inherit (appearance) scheme;
  inherit (appearance.metrics) windowFrame;
  palette = scheme.desktop;
  buttonAssets = ../../packages/sequoia-decoration + "/${scheme.assets.decorationButtons}";
  stylesheet = pkgs.replaceVars ./sequoia.css {
    colorScheme = if scheme.dark then "dark" else "light";
    background = palette.windowBackground;
    foreground = palette.windowText;
    header = palette.headerBackground;
    headerText = palette.headerText;
    inactiveHeader = palette.inactiveHeaderBackground;
    inactiveHeaderText = palette.inactiveHeaderText;
    button = palette.complementaryAlternateBackground;
    field = palette.windowAlternateBackground;
    panel = palette.complementaryBackground;
    border = palette.kvantumMidLightShade;
    accent = palette.accent;
    accentText = palette.selectionText;
    focus = palette.kvantumInputFocus;
    titlebarPadding = toString windowFrame.titlebarPadding;
    titlebarButtonDiameter = toString windowFrame.titlebarButtonDiameter;
    titlebarButtonSize = toString windowFrame.titlebarButtonSize;
    titlebarButtonSpacing = toString windowFrame.titlebarButtonSpacing;
  };
in
{
  config.programs.firefox.package = lib.mkIf config.programs.firefox.enable (
    lib.mkDefault (
      pkgs.firefox.overrideAttrs (previous: {
        buildCommand = previous.buildCommand + ''
          omni="$out/lib/firefox/browser/omni.ja"
          ${pkgs.python3}/bin/python ${./patch-omni.py} "$omni" ${stylesheet} ${buttonAssets} "$TMPDIR/omni.ja"
          mv -T "$TMPDIR/omni.ja" "$omni"
          install -Dm644 -t "$out/share/doc/sequoia-firefox" ${buttonAssets}/{LICENSE,README.md}
        '';
      })
    )
  );
}
