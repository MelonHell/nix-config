{ pkgs, ... }:

let
  desktopMemoryLow = "4G";
  desktopMemoryMin = "2G";
in
{
  # Protect the desktop user manager when SSH session scopes compete for resources.
  systemd.slices.user.sliceConfig = {
    CPUWeight = 200;
    MemoryLow = desktopMemoryLow;
    MemoryMin = desktopMemoryMin;
  };

  systemd.packages = [
    (pkgs.writeTextDir "lib/systemd/system/user-.slice.d/60-desktop-memory.conf" ''
      [Slice]
      MemoryLow=${desktopMemoryLow}
      MemoryMin=${desktopMemoryMin}
    '')
  ];

  systemd.services."user@".serviceConfig = {
    CPUWeight = 200;
    MemoryLow = desktopMemoryLow;
    MemoryMin = desktopMemoryMin;
  };

  systemd.user.slices = {
    session.sliceConfig = {
      CPUWeight = 200;
      MemoryMin = "1536M";
      MemoryLow = "2G";
    };
    background.sliceConfig.MemoryHigh = "16G";
  };
}
