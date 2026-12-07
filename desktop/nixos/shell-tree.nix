{ runCommand, qt6 }:

# The QML tree with its shaders compiled; the VM preview builds the same tree.
runCommand "sequoia-shell-quickshell" { nativeBuildInputs = [ qt6.qtshadertools ]; } ''
  cp -r --no-preserve=mode ${../quickshell} "$out"
  find "$out" -name '*.frag' -print0 | xargs -0 -I{} qsb --qt6 -o {}.qsb {}
''
