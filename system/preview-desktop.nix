{ lib, ... }:

{
  imports = [
    ./preview-vm.nix
    ./quickshell.nix
  ];

  nixpkgs.hostPlatform = "x86_64-linux";
  nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "apple_cursor";
  networking.networkmanager.enable = true;
  services.desktopManager.plasma6.enable = true;
  services.displayManager.sddm.enable = true;
  users.users.melonhell = {
    isNormalUser = true;
    initialHashedPassword = "$y$j9T$/8ejPTS4RC50qKT39jppR/$ng9Na4gaYX0KWtXWqx8IsSOcUBukLKYAvkLg.DHzmg/";
  };

  environment.etc."xdg/kscreenlockerrc".text = ''
    [Daemon]
    Autolock=false
    LockOnResume=false
  '';

  virtualisation.vmVariant.systemd.user.services.new-ui-dock.environment.NEW_UI_SHELL_SOURCE =
    "/tmp/shared/quickshell";

  system.stateVersion = "26.11";
}
