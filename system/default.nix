{ config, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./desktop.nix
    ./shell.nix
    ./packages.nix
    ./happ.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  fileSystems."/".options = [ "compress=zstd:3" ];
  # Use NTFS-3G for the Data SSD because the kernel's ntfs3 driver hangs.
  boot.supportedFilesystems = [ "ntfs-3g" ];
  services.udisks2.settings."mount_options.conf"."/dev/disk/by-uuid/E258B88C58B86149".ntfs_drivers = [
    "ntfs"
  ];
  networking.hostName = "main";
  networking.networkmanager.enable = true;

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

  zramSwap = {
    enable = true;
    memoryPercent = 50;
  };

  time.timeZone = "Europe/Moscow";
  time.hardwareClockInLocalTime = true;
  i18n.defaultLocale = "ru_RU.UTF-8";

  users.users.melonhell = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "uinput"
      config.programs.ydotool.group
    ];
    shell = pkgs.zsh;
  };

  # OpenWhispr uses ydotoold and /dev/uinput to paste into Wayland applications.
  programs.ydotool.enable = true;
  hardware.uinput.enable = true;

  programs.git.enable = true;
  programs.firefox = {
    enable = true;
    preferences = {
      "widget.gtk.global-menu.enabled" = true;
      "widget.gtk.global-menu.wayland.enabled" = true;
    };
  };
  programs.nix-index-database.comma.enable = true;

  nixpkgs.config.allowUnfree = true;
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  system.stateVersion = "25.11";
}
