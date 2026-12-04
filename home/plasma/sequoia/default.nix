{ pkgs }:

let
  appleAssets = "https://help.apple.com/assets/67D1B1065D0706C4AD080C54/67D1B10E5D0706C4AD080C79/en_US";
  freeform = pkgs.fetchurl {
    url = "${appleAssets}/6995e148c827c092658dff889beaddc6.png";
    hash = "sha256-fFzTY41MWRPrcluaefN/HiBhW4r11o4q9vfeD9zso/Y=";
  };
  wallpaper = pkgs.fetchurl {
    url = "https://media.512pixels.net/downloads/macos-wallpapers-6k/15-Sequoia-Sunrise.png";
    hash = "sha256-E5+AgiNXZzatCQkb4DYVBprtbRtx8AD4okH43nVUZfM=";
  };
  reference = pkgs.fetchurl {
    url = "https://media.512pixels.net/downloads/macos-screenshots/15/15-Sequoia-Accents-Dark-Multicolor.png";
    hash = "sha256-xtwgf4a595iMDVLIopUTRRTR5ulw4REwlLgd+1VOrxA=";
  };

in
pkgs.runCommand "sequoia-dock-reference" { nativeBuildInputs = [ pkgs.imagemagick ]; } ''
  mkdir -p "$out"
  ln -s ${wallpaper} "$out/sunrise.png"
  ln -s ${reference} "$out/reference.png"
  cp ${./figma-icons}/*.png "$out/"
  magick ${freeform} -resize 256x256 "$out/freeform.png"
''
