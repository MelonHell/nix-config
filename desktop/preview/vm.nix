{ lib, pkgs, ... }:

{
  virtualisation.vmVariant = {
    networking.hostName = lib.mkVMOverride "plasma-preview";
    services.displayManager = {
      defaultSession = "plasma";
      autoLogin = {
        enable = true;
        user = "melonhell";
      };
    };

    systemd.user.services.preview-pointer = {
      description = "Map QEMU pointer coordinates to each preview screen";
      after = [ "plasma-plasmashell.service" ];
      wantedBy = [ "plasma-workspace-wayland.target" ];
      partOf = [ "graphical-session.target" ];
      path = [ pkgs.systemd ];
      serviceConfig = {
        ExecStart = "${pkgs.python3.withPackages (ps: [ ps.pyqt6 ])}/bin/python3 ${./preview-pointer.py}";
        Restart = "on-failure";
        RestartSec = 2;
      };
    };

    virtualisation = {
      cores = 4;
      memorySize = 6144;
      qemu.options = [
        "-vga none"
        # GTK activates the second output when its tab is first shown.
        "-device virtio-vga-gl,id=preview-gpu,max_outputs=2"
        # The VM module supplies the USB tablet. Route the second tab separately.
        "-global usb-tablet.display=preview-gpu"
        "-device virtio-tablet-pci,display=preview-gpu,head=1"
        "-parallel none"
        "-display gtk,gl=on,zoom-to-fit=on,show-tabs=on"
      ];
    };
  };
}
