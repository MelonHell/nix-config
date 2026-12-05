{ lib }:

let
  # A data-only ES module is importable by ordinary Qt, Quickshell and Nix.
  data = builtins.fromJSON (
    lib.removePrefix "export default " (builtins.readFile ./quickshell/design/Appearance.mjs)
  );
  channel = color: offset: lib.fromHexString (builtins.substring offset 2 color);
in
{
  inherit (data) fonts metrics;
  scheme = data.schemes.${data.defaultScheme};

  # Qt spells a translucent color #AARRGGBB. KConfig expects the alpha last
  # or in a separate setting, depending on the consumer.
  kconfigRgb =
    color:
    let
      start = if builtins.stringLength color == 9 then 3 else 1;
    in
    lib.concatMapStringsSep "," (offset: toString (channel color (start + offset))) [
      0
      2
      4
    ];
  colorAlpha = color: if builtins.stringLength color == 9 then channel color 1 else 255;
}
