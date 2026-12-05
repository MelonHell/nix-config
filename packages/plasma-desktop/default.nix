{ kdePackages }:

# Build only Folder View's plugin and install its matching desktop layout.
# Plasma provides the commands; our QML presents them in the desktop window.
kdePackages.plasma-desktop.overrideAttrs (old: {
  pname = "sequoia-desktop-menus";
  outputs = [ "out" ];
  separateDebugInfo = false;
  patches = (old.patches or [ ]) ++ [
    ./folder-menus.patch
    ./clipboard.patch
  ];
  postPatch = (old.postPatch or "") + ''
    cp ${./desktopmenu.h} containments/desktop/plugins/folder/desktopmenu.h
    cp ${./desktopmenu.cpp} containments/desktop/plugins/folder/desktopmenu.cpp
  '';
  ninjaFlags = [ "folderplugin" ];
  installPhase = ''
    runHook preInstall
    cmake --install containments/desktop/plugins/folder
    mkdir -p "$out/share/plasma/plasmoids"
    cp -r ../containments/desktop/package "$out/share/plasma/plasmoids/org.kde.desktopcontainment"
    runHook postInstall
  '';
})
