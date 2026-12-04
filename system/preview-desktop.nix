{
  imports = [ ./preview-vm.nix ];

  nixpkgs.hostPlatform = "x86_64-linux";
  services.desktopManager.plasma6.enable = true;
  services.displayManager.sddm.enable = true;
  users.users.melonhell.isNormalUser = true;

  system.stateVersion = "26.11";
}
