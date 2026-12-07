{
  config,
  inputs,
  pkgs,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
    ../../system
    ../../desktop/preview/vm.nix
    ../../home/nixos.nix
    inputs.self.nixosModules.sequoia
    inputs.nix-index-database.nixosModules.default
    inputs.nix-obtainium.nixosModules.default
    inputs.home-manager.nixosModules.home-manager
  ];

  nixpkgs.overlays = [ inputs.self.overlays.default ];

  networking.hostName = "home-pc";
  boot.loader.systemd-boot = {
    enable = true;
    configurationLimit = 12;
  };
  boot.loader.efi.canTouchEfiVariables = true;
  fileSystems."/".options = [ "compress=zstd:3" ];
  # Use NTFS-3G for the Data SSD because the kernel's ntfs3 driver hangs.
  boot.supportedFilesystems = [ "ntfs-3g" ];
  services.udisks2.settings."mount_options.conf"."/dev/disk/by-uuid/E258B88C58B86149".ntfs_drivers = [
    "ntfs"
  ];
  time.hardwareClockInLocalTime = true;
  services.btrfs.autoScrub = {
    enable = true;
    fileSystems = [ "/" ];
  };

  services.openssh = {
    enable = true;
    ports = [ 2222 ];
    settings = {
      AllowUsers = [ "melonhell" ];
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  sequoia.apps.telegram.enable = true;

  nix.obtainium = {
    enable = true;
    flake = inputs.self;
  };
  programs.nh.flake = "/home/melonhell/config";

  # Larger buffers prevent audio popping on this host.
  services.pipewire.extraConfig.pipewire."10-fix-popping"."context.properties" = {
    "default.clock.min-quantum" = 2048;
    "default.clock.quantum" = 4096;
    "default.clock.max-quantum" = 8192;
  };

  users.users.melonhell = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "uinput"
      config.programs.ydotool.group
    ];
    shell = pkgs.zsh;
  };

  home-manager.users.melonhell.imports = [
    ../../home
    ./home.nix
  ];

  system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;
  system.stateVersion = "25.11";
}
