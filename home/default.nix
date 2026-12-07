{
  imports = [
    ./keepassxc.nix
    ./session.nix
    ./sunbird.nix
  ];

  # Home Manager master with nixpkgs unstable is deliberate: both follow the same lock.
  home.enableNixpkgsReleaseCheck = false;
}
