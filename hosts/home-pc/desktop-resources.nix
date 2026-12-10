{ pkgs, ... }:

let
  desktopMemoryLow = "4G";
in
{
  # Protect the desktop user manager when SSH session scopes compete for resources.
  systemd.slices.user.sliceConfig.MemoryLow = desktopMemoryLow;
  systemd.packages = [
    (pkgs.writeTextDir "lib/systemd/system/user-.slice.d/60-desktop-memory.conf" ''
      [Slice]
      MemoryLow=${desktopMemoryLow}
    '')
  ];
  systemd.services."user@".serviceConfig = {
    CPUWeight = 200;
    MemoryLow = desktopMemoryLow;
  };
  systemd.user.slices.session.sliceConfig = {
    CPUWeight = 200;
    MemoryLow = "512M";
  };
}
