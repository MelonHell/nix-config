{ runCommand, qt6 }:

runCommand "new-ui-quickshell" { nativeBuildInputs = [ qt6.qtshadertools ]; } ''
  cp -r --no-preserve=mode ${../quickshell} "$out"
  find "$out" -name '*.frag' -print0 | while IFS= read -r -d "" shader; do
    qsb --qt6 -o "$shader.qsb" "$shader"
  done
''
