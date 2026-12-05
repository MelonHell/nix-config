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
  colors = {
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
  };
  chromeVariables = colors // {
    titlebarPadding = toString windowFrame.titlebarPadding;
    titlebarButtonDiameter = toString windowFrame.titlebarButtonDiameter;
    titlebarButtonSize = toString windowFrame.titlebarButtonSize;
    titlebarButtonSpacing = toString windowFrame.titlebarButtonSpacing;
  };
  chromeSource = lib.replaceStrings [ "@layout@" "@urlbar@" "@panels@" "@icons@" ] (map
    builtins.readFile
    [
      ./layout.css
      ./urlbar.css
      ./chromefox-panels.css
      ./chromefox-icons.css
    ]
  ) (builtins.readFile ./sequoia.css);
  renderStylesheet =
    name: source: variables:
    let
      parts = builtins.split "@([A-Za-z][A-Za-z0-9]*)@" source;
      placeholders = map builtins.head (builtins.filter builtins.isList parts);
    in
    pkgs.replaceVars (pkgs.writeText name source) (lib.getAttrs placeholders variables);
  chrome = renderStylesheet "sequoia-firefox-chrome.css" chromeSource chromeVariables;
  internal =
    renderStylesheet "sequoia-firefox-internal.css" (builtins.readFile ./internal.css)
      colors;
  stylesheets = pkgs.writeText "sequoia-firefox-stylesheets.json" (
    builtins.toJSON {
      "browser/omni.ja" = {
        "chrome/browser/skin/classic/browser/browser.css" = chrome;
        "chrome/browser/builtin-addons/newtab/data/css/activity-stream.css" = internal;
        "chrome/browser/builtin-addons/newtab/data/css/nova/activity-stream.css" = internal;
        "chrome/browser/skin/classic/browser/privatebrowsing/aboutPrivateBrowsing.css" = internal;
        "chrome/browser/content/browser/firefoxview/firefoxview.css" = internal;
        "chrome/browser/content/browser/firefoxview/card-container.css" = internal;
      };
      "omni.ja"."chrome/toolkit/skin/classic/global/aboutReader.css" = internal;
    }
  );
in
{
  config.programs.firefox.package = lib.mkIf config.programs.firefox.enable (
    lib.mkDefault (
      pkgs.firefox.overrideAttrs (previous: {
        buildCommand = previous.buildCommand + ''
          ${pkgs.python3}/bin/python ${./patch-omni.py} "$out/lib/firefox" ${stylesheets} ${buttonAssets} ${./chromefox/icons}
          install -Dm644 -t "$out/share/doc/sequoia-firefox" ${buttonAssets}/{LICENSE,README.md}
          install -Dm644 ${./chromefox/LICENSE} "$out/share/doc/sequoia-firefox/ChromeFox-LICENSE"
        '';
      })
    )
  );
}
