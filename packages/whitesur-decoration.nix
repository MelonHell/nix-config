{ runCommand, whitesur-kde }:

runCommand "whitesur-tahoe-decoration" { } ''
  source="${whitesur-kde}/share/aurorae/themes/WhiteSur-dark"
  decoration_name="WhiteSur-dark-Tahoe"
  theme="$out/share/aurorae/themes/$decoration_name"
  mkdir -p "$theme"
  cp "$source"/*.svg "$source"/metadata.{desktop,json} "$theme/"
  cp "$source/WhiteSur-darkrc" "$theme/''${decoration_name}rc"

  substituteInPlace "$theme"/metadata.{desktop,json} \
    --replace-fail WhiteSur-dark "$decoration_name"

  # Match Tahoe's active and inactive title bars and paint the lower rim solid.
  substituteInPlace "$theme/decoration.svg" \
    --replace-fail 'fill="#363636"' 'fill="#333333"' \
    --replace-fail 'fill="#2d2d2d"' 'fill="#242424"' \
    --replace-fail $'fill="#242424"\n       opacity="0.75"' 'fill="#333333"' \
    --replace-fail $'fill="#1a1a1a"\n       opacity="0.75"' 'fill="#242424"'

  substituteInPlace "$theme/''${decoration_name}rc" \
    --replace-fail 'ActiveTextColor=225,225,225' 'ActiveTextColor=237,237,237' \
    --replace-fail 'InactiveTextColor=120,120,120' 'InactiveTextColor=174,174,174' \
    --replace-fail 'UseTextShadow=true' 'UseTextShadow=false'
''
