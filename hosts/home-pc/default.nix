{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
    ./mission-center.nix
    ../../system
    (import ../../system/avm { username = "melonhell"; })
    ../../desktop/preview/vm.nix
    ../../home/nixos.nix
    inputs.self.nixosModules.sequoia
    inputs.nix-index-database.nixosModules.default
    inputs.nix-obtainium.nixosModules.default
    inputs.home-manager.nixosModules.home-manager
  ];

  boot.loader.systemd-boot = {
    enable = true;
    configurationLimit = 12;
  };
  boot.loader.efi.canTouchEfiVariables = true;
  fileSystems."/".options = [ "compress=zstd:3" ];
  boot.zswap = {
    enable = true;
    maxPoolPercent = 25;
    compressor = "zstd";
    shrinkerEnabled = true;
  };
  boot.kernel.sysctl."vm.swappiness" = 100;
  swapDevices = [
    {
      device = "/var/lib/swapfile-64g";
      size = 64 * 1024;
    }
  ];
  # build-vm drops swapDevices, and zswap refuses to evaluate without a backing device.
  virtualisation.vmVariant.boot.zswap.enable = lib.mkVMOverride false;
  # Use NTFS-3G for the Data SSD because the kernel's ntfs3 driver hangs.
  boot.supportedFilesystems = [ "ntfs-3g" ];
  services.udisks2.settings."mount_options.conf"."/dev/disk/by-uuid/E258B88C58B86149".ntfs_drivers = [
    "ntfs"
  ];
  nixpkgs.overlays = [ inputs.self.overlays.default ];

  programs.nh.flake = "/home/melonhell/config";
  services.btrfs.autoScrub = {
    enable = true;
    fileSystems = [ "/" ];
  };
  sequoia.apps.telegram.enable = true;

  services.system76-scheduler.enable = true;

  # Larger buffers prevent audio popping on this host.
  services.pipewire.extraConfig.pipewire."10-fix-popping"."context.properties" = {
    "default.clock.min-quantum" = 2048;
    "default.clock.quantum" = 4096;
    "default.clock.max-quantum" = 8192;
  };

  networking.hostName = "home-pc";
  time.hardwareClockInLocalTime = true;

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

  users.users.melonhell = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "uinput"
      config.programs.ydotool.group
    ];
    shell = pkgs.zsh;
  };

  nix.obtainium = {
    enable = true;
    flake = inputs.self;
  };
  home-manager.users.melonhell = ../../home;
  system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;
  system.stateVersion = "25.11";

  environment.etc."xdg/kwinrulesrc".text = lib.generators.toINI { } {
    # The shadow provides padding for the outer outline.
    chatgpt-shadow = {
      Description = "ChatGPT window shadow";
      wmclass = "chatgpt";
      wmclassmatch = 1;
      wmclasscomplete = false;
      types = 1;
      decorationpolicy = "shadow";
      decorationpolicyrule = 2;
    };
  };
}
