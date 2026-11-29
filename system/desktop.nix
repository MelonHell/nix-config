{
  pkgs,
  config,
  inputs,
  ...
}:

let
  tahoe = pkgs.callPackage ../packages/tahoe {
    source = inputs.mac-tahoe;
    language = config.i18n.defaultLocale;
  };
in
{
  nixpkgs.overlays = [
    (_: prev: {
      # This patch only changes the plasmashell executable, so KDE dependencies can use cached packages.
      kdePackages = prev.kdePackages // {
        plasma-workspace = prev.kdePackages.plasma-workspace.overrideAttrs (old: {
          patches = (old.patches or [ ]) ++ [ ../packages/plasma-workspace/disconnected-panel-config.patch ];
        });
      };
    })
  ];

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

  environment.systemPackages = with tahoe; [
    theme-assets
    about-info
    menu-style
    global-menu
    task-manager
    acrylic-glass
    rounded-corners
    pkgs.kdePackages.kitemmodels
    pkgs.kdePackages.plasma5support
    pkgs.kdePackages.qtstyleplugin-kvantum
  ];
  xdg.icons.fallbackCursorThemes = [ "MacTahoeLiquidKde-Dark" ];
  environment.pathsToLink = with pkgs.kdePackages.qtbase; [
    "/${qtPluginPrefix}"
    "/${qtQmlPrefix}"
  ];
}
