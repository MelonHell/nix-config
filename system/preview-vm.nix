{ lib, ... }:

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

    virtualisation = {
      cores = 4;
      memorySize = 6144;
      qemu.options = [
        "-vga none"
        # GTK activates the second output when its tab is first shown.
        "-device virtio-vga-gl,max_outputs=2"
        "-parallel none"
        "-display gtk,gl=on,zoom-to-fit=on,show-tabs=on"
      ];
    };
  };
}
