{ plasma-desktop }:

# Folder View exposes desktop menus to the Quickshell shell; the lock screen uses Sequoia artwork.
plasma-desktop.overrideAttrs (old: {
  patches = old.patches ++ [
    ./folder-menus.patch
    ./clipboard.patch
    ./lockscreen.patch
  ];
  postPatch = (old.postPatch or "") + ''
    cp ${./desktopmenu.h} containments/desktop/plugins/folder/desktopmenu.h
    cp ${./desktopmenu.cpp} containments/desktop/plugins/folder/desktopmenu.cpp
  '';
  # The artwork follows the shell design, so link it at runtime instead of rebuilding Plasma.
  postInstall = (old.postInstall or "") + ''
    ln -s /etc/sequoia/session "$out/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/session"
  '';
})
