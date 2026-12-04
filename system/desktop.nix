{
  imports = [ ./quickshell.nix ];

  services.desktopManager.plasma6.enable = true;
  services.displayManager.sddm.enable = true;
  services.xserver.xkb = {
    layout = "us,ru";
    options = "grp:caps_toggle";
  };

  hardware.bluetooth.enable = true;
  security.rtkit.enable = true;
  services.pipewire.pulse.enable = true;
  # Larger buffers prevent audio popping on this host.
  services.pipewire.extraConfig.pipewire."10-fix-popping"."context.properties" = {
    "default.clock.min-quantum" = 2048;
    "default.clock.quantum" = 4096;
    "default.clock.max-quantum" = 8192;
  };
}
