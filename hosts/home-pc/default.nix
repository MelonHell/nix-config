{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ../../system/btrfs-compression.nix
    ./desktop-resources.nix
    ./gpu-cooling.nix
    ./gpu-temperature.nix
    ./hardware-configuration.nix
    ./monitors.nix
    ../../system
    (import ../../system/avm { username = "melonhell"; })
    (import ../../system/avm2 { username = "melonhell"; })
    inputs.nix-sequoia.nixosModules.previewVm
    ../../home/nixos.nix
    inputs.nix-sequoia.nixosModules.sequoia
    inputs.nix-index-database.nixosModules.default
    inputs.nix-obtainium.nixosModules.default
    inputs.home-manager.nixosModules.home-manager
  ];

  boot.loader.systemd-boot = {
    enable = true;
    configurationLimit = 12;
  };
  boot.loader.efi.canTouchEfiVariables = true;
  fileSystems."/".options = [
    "compress=zstd:3"
    "noatime"
  ];
  fileSystems."/boot".options = [ "noatime" ];
  # Expose the CPU fan sensor to System Monitor.
  boot.kernelModules = [ "nct6775" ];
  boot.zswap = {
    enable = true;
    maxPoolPercent = 35;
    compressor = "zstd";
    shrinkerEnabled = true;
  };
  systemd.oomd.enable = false;
  boot.kernel.sysctl = {
    "vm.swappiness" = 100;
    "vm.watermark_scale_factor" = 150;
    "vm.watermark_boost_factor" = 0;
    "vm.page-cluster" = 0;
    "vm.dirty_background_bytes" = 67108864; # 64 МиБ
    "vm.dirty_bytes" = 256 * 1024 * 1024; # 256 МиБ
  };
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
  preview.user = "melonhell";
  sequoia.apps.telegram.enable = true;
  sequoia.icons = {
    style = "tahoe";
    autoWrapMissing = true;
  };

  services.scx-loader = {
    enable = true;
    config.default_sched = "scx_lavd";
  };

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
}
