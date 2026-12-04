{ pkgs }:

let
  appleAssets = "https://help.apple.com/assets/67D1B1065D0706C4AD080C54/67D1B10E5D0706C4AD080C79/en_US";
  icons = builtins.fromJSON (builtins.readFile ./icons.json);
  wallpaper = pkgs.fetchurl {
    url = "https://media.512pixels.net/downloads/macos-wallpapers-6k/15-Sequoia-Sunrise.png";
    hash = "sha256-E5+AgiNXZzatCQkb4DYVBprtbRtx8AD4okH43nVUZfM=";
  };
  reference = pkgs.fetchurl {
    url = "https://media.512pixels.net/downloads/macos-screenshots/15/15-Sequoia-Accents-Dark-Multicolor.png";
    hash = "sha256-xtwgf4a595iMDVLIopUTRRTR5ulw4REwlLgd+1VOrxA=";
  };
  iconCommand =
    icon:
    let
      src = pkgs.fetchurl {
        url = "${appleAssets}/${icon.file}";
        inherit (icon) hash;
      };
    in
    ''
      magick ${src} -crop ${icon.crop} +repage -resize 100x100 -background none \
        -gravity center -extent 112x112 "$out/${icon.name}.png"
    '';
in
pkgs.runCommand "sequoia-dock-reference" { nativeBuildInputs = [ pkgs.imagemagick ]; } ''
  mkdir -p "$out"
  ln -s ${wallpaper} "$out/sunrise.png"
  ln -s ${reference} "$out/reference.png"
  # Only the picture printed on the front file. QML draws the stack and its frames.
  magick ${reference} -crop 92x92+2522+1668 +repage "$out/download.png"
  ${pkgs.lib.concatMapStringsSep "\n" iconCommand icons}
''
