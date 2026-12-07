{
  pkgs,
  shellConfig,
  plasmaDesktop,
  sequoiaTheme,
  sequoiaSddm,
}:

let
  qt = pkgs.qt6;
  # What the lock screen, SDDM and the splash can import: the same Qt and KDE modules as the session.
  sessionImports = pkgs.lib.makeSearchPath "lib/qt-6/qml" [
    qt.qtdeclarative
    qt.qtshadertools
    pkgs.kdePackages.plasma-workspace
    pkgs.kdePackages.plasma-nm
    pkgs.kdePackages.ki18n
    pkgs.kdePackages.kirigami.unwrapped
  ];
  qmlcachegen = "${qt.qtdeclarative}/libexec/qmlcachegen";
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
    ${pkgs.python3}/bin/python3 ${./check-kit-core.py} design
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

  # The session installs the kit core next to its own QML. A core that does not load leaves the lock screen
  # without a password field, so every installed file is created offscreen with the session's import paths.
  session-qml = pkgs.runCommand "check-session-qml" { } ''
    export HOME="$TMPDIR" XDG_RUNTIME_DIR="$TMPDIR" QT_QPA_PLATFORM=offscreen QT_FORCE_STDERR_LOGGING=1
    export QML_IMPORT_PATH=${sessionImports} QT_PLUGIN_PATH=${qt.qtbase}/lib/qt-6/plugins
    timeout 120 ${qt.qtdeclarative}/bin/qml ${./load-qml.qml} -- ${sequoiaTheme.sessionArtwork}/*.qml
    touch "$out"
  '';

  # Imports, unqualified access and unresolved types fail; the rest of qmllint's findings are only listed.
  # Run from another directory: next to a qmldir, qmllint reports every singleton as undeclared.
  # The Quickshell part of qs.* cannot be linted here: qs.services imports KDE modules the sandbox lacks.
  qml-lint = pkgs.runCommand "check-qml-lint" { } ''
    cd "$TMPDIR"
    ${qt.qtdeclarative}/bin/qmllint --ignore-settings -I ${
      pkgs.lib.replaceStrings [ ":" ] [ " -I " ] sessionImports
    } \
      --import error --unqualified error --unresolved-type error \
      ${sequoiaTheme.sessionArtwork}/*.qml
    touch "$out"
  '';

  # plasmashell has no Quickshell, so the desktop menu fails to load if it reaches shell-only types.
  plasmashell-imports = pkgs.runCommand "check-plasmashell-imports" { } ''
    ${pkgs.python3}/bin/python3 ${./check-plasmashell-imports.py} ${shellConfig} modules/desktop/PlasmaMenu.qml
    touch "$out"
  '';
}
