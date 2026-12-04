{ pkgs, ... }:

let
  migrateDock =
    pkgs.runCommandCC "migrate-tahoe-dock"
      {
        nativeBuildInputs = [ pkgs.pkg-config ];
        buildInputs = [ pkgs.qt6.qtbase ];
      }
      ''
        mkdir -p "$out/bin"
        "$CXX" -std=c++17 ${../home/plasma/migration/dock-pins.cpp} $(pkg-config --cflags --libs Qt6Core) \
          -o "$out/bin/migrate-tahoe-dock"
      '';
in
{
  # A read-only profile must still be able to start the shell.
  systemd.user.services.new-ui-dock.serviceConfig.ExecStartPre =
    "-${migrateDock}/bin/migrate-tahoe-dock";

  environment.systemPackages = [
    (pkgs.writeTextDir "share/plasma/shells/org.kde.plasma.desktop/contents/updates/new-ui-migrate-tahoe.js" (
      builtins.readFile ../home/plasma/migration/layout.js
    ))
  ];
}
