{ pkgs, shellConfig }:

pkgs.runCommand "check-quickshell" { } ''
  cd ${shellConfig}
  ${pkgs.python3}/bin/python3 ${./check-shell-resources.py} .
  ${pkgs.nodejs-slim}/bin/node ${./check-capture-graph.mjs} "$PWD/services/CaptureGraph.mjs" ${./fixtures/capture-graph.json}
  shopt -s globstar
  for source in **/*.qml; do
    ${pkgs.qt6.qtdeclarative}/libexec/qmlcachegen --only-bytecode \
      --resource-path "/$source" -o "$TMPDIR/test.qmlc" "$source"
  done
  touch "$out"
''
