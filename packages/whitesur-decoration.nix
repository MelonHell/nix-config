{ runCommand, whitesur-kde }:

runCommand "whitesur-tahoe-decoration" { } ''
  source="${whitesur-kde.src}/aurorae"
  decoration_name="WhiteSur-dark-sharp-Tahoe"
  theme="$out/share/aurorae/themes/$decoration_name"
  mkdir -p "$theme"
  cp "$source/main-sharp/WhiteSur-dark-sharp/decoration.svg" \
    "$source"/common/assets-dark/*.svg "$source"/metadata.{desktop,json} "$theme/"
  cp "$source/main-sharp/WhiteSur-dark-sharprc" "$theme/''${decoration_name}rc"

  substituteInPlace "$theme"/metadata.{desktop,json} \
    --replace-fail WhiteSur "$decoration_name"

  # Match Tahoe's active and inactive title bars.
  substituteInPlace "$theme/decoration.svg" \
    --replace-fail 'fill:#363636' 'fill:#333333' \
    --replace-fail 'fill:#2d2d2d' 'fill:#242424'

  # Use a thin lower edge matching the sides.
  substituteInPlace "$theme/''${decoration_name}rc" \
    --replace-fail 'BorderBottom=12' 'BorderBottom=1' \
    --replace-fail 'ActiveTextColor=225,225,225' 'ActiveTextColor=237,237,237' \
    --replace-fail 'InactiveTextColor=120,120,120' 'InactiveTextColor=174,174,174' \
    --replace-fail 'UseTextShadow=true' 'UseTextShadow=false'
''
