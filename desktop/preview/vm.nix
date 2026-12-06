{
  config,
  lib,
  pkgs,
  ...
}:

{
  options.preview.headless = lib.mkEnableOption "the preview VM without a window, for screenshots over QMP";

  config.virtualisation.vmVariant = {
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

    # Runs the scripts the host drops into /tmp/xchg/cmd inside the graphical session
    # (see plasma-preview-shot).
    systemd.user.services.preview-agent = {
      description = "Run host-supplied commands in the preview session";
      after = [ "plasma-plasmashell.service" ];
      wantedBy = [ "plasma-workspace-wayland.target" ];
      partOf = [ "graphical-session.target" ];
      path = [ "/run/current-system/sw" ];
      serviceConfig = {
        ExecStart = lib.getExe (
          pkgs.writeShellApplication {
            name = "preview-agent";
            text = builtins.readFile ./preview-agent.sh;
          }
        );
        Restart = "on-failure";
        RestartSec = 2;
      };
    };

    # Without a window nothing marks the second virtio head connected; force it.
    boot.kernelParams = lib.optional config.preview.headless "video=Virtual-2:1280x800e";

    virtualisation = {
      cores = 4;
      memorySize = 6144;
      qemu.options = [
        "-vga none"
      ]
      ++ (
        if config.preview.headless then
          [
            # No render node on the host: the guest renders with llvmpipe.
            "-device virtio-vga,id=preview-gpu,max_outputs=2"
            "-display none"
          ]
        else
          [
            # GTK activates the second output when its tab is first shown.
            "-device virtio-vga-gl,id=preview-gpu,max_outputs=2"
            "-display gtk,gl=on,zoom-to-fit=on,show-tabs=on"
          ]
      )
      ++ [
        # The VM module supplies the USB tablet. Route the second tab separately.
        "-global usb-tablet.display=preview-gpu"
        "-device virtio-tablet-pci,display=preview-gpu,head=1"
        "-parallel none"
      ];
    };
  };
}
