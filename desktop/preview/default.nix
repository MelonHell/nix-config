{ lib, ... }:

{
  imports = [
    ./vm.nix
    ./shell-dev.nix
  ];

  nixpkgs.hostPlatform = "x86_64-linux";
  nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "apple_cursor";
  networking.networkmanager.enable = true;
  users.users.melonhell = {
    isNormalUser = true;
    initialHashedPassword = "$y$j9T$/8ejPTS4RC50qKT39jppR/$ng9Na4gaYX0KWtXWqx8IsSOcUBukLKYAvkLg.DHzmg/";
  };

  environment.etc."xdg/kscreenlockerrc".text = ''
    [Daemon]
    Autolock=false
    LockOnResume=false
  '';

  system.stateVersion = "26.11";
}
