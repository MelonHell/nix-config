{
  pkgs,
  shellConfig,
  plasmaDesktop,
  sequoiaTheme,
  sequoiaSddm,
}:

let
  qmlcachegen = "${pkgs.qt6.qtdeclarative}/libexec/qmlcachegen";
  # Syntax and bytecode only: these files import KDE modules that the build sandbox lacks.
  compile = directory: ''
    sources=$(find -L ${directory} -name '*.qml' -type f)
    test -n "$sources" || { echo "no QML under ${directory}"; exit 1; }
    for source in $sources; do
      ${qmlcachegen} --only-bytecode --resource-path "/$(basename "$source")" -o "$TMPDIR/test.qmlc" "$source"
    done
  '';
in
{
  quickshell = pkgs.runCommand "check-quickshell" { } ''
    cd ${shellConfig}
    ${pkgs.python3}/bin/python3 ${./check-shell-resources.py} . ${./shell-ratchet.json}
    ${pkgs.nodejs-slim}/bin/node ${./check-capture-graph.mjs} "$PWD/services/CaptureGraph.mjs" ${./fixtures/capture-graph.json}
    shopt -s globstar
    for source in **/*.qml; do
      ${qmlcachegen} --only-bytecode \
        --resource-path "/$source" -o "$TMPDIR/test.qmlc" "$source"
    done
    touch "$out"
  '';

  # A patch can still apply after a Plasma update and leave a file that no longer compiles.
  plasma-qml = pkgs.runCommand "check-plasma-qml" { nativeBuildInputs = [ pkgs.findutils ]; } ''
    ${compile "${plasmaDesktop}/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen"}
    ${compile "${sequoiaSddm}/share/sddm/themes/sequoia"}
    ${compile "${sequoiaTheme}/share/plasma/look-and-feel"}
    touch "$out"
  '';

  # plasmashell has no Quickshell, so the desktop menu fails to load if it reaches shell-only types.
  plasmashell-imports = pkgs.runCommand "check-plasmashell-imports" { } ''
    ${pkgs.python3}/bin/python3 ${./check-plasmashell-imports.py} ${shellConfig} modules/desktop/PlasmaMenu.qml
    touch "$out"
  '';
}
