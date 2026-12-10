{ lib, pkgs, ... }:
{
  imports = [
    ./session.nix
    ./shell.nix
    ./packages.nix
    ./happ.nix
    ./firefox.nix
  ];

  networking.networkmanager.enable = true;

  time.timeZone = "Europe/Moscow";
  i18n.defaultLocale = "ru_RU.UTF-8";

  # Voxtype uses ydotoold and /dev/uinput to paste into Wayland applications.
  programs.ydotool.enable = true;
  hardware.uinput.enable = true;

  # Grant the active local user keyboard access for Voxtype's hotkey.
  services.udev.packages = [
    (pkgs.writeTextDir "etc/udev/rules.d/70-voxtype-keyboard.rules" ''
      ACTION!="remove", SUBSYSTEM=="input", KERNEL=="event*", ENV{ID_INPUT_KEYBOARD}=="1", TAG+="uaccess"
    '')
  ];

  programs.git.enable = true;
  programs.nix-index-database.comma.enable = true;

  xdg.mime.defaultApplications =
    lib.genAttrs [
      "text/*"
      "application/json"
      "application/json5"
      "application/yaml"
      "application/toml"
      "application/xml"
      "application/x-shellscript"
    ] (_: [ "code.desktop" ])
    // lib.genAttrs [
      "audio/*"
      "video/*"
      "application/mxf"
      "application/ogg"
      "application/vnd.apple.mpegurl"
      "application/vnd.ms-asf"
      "application/vnd.rn-realmedia"
      "application/vnd.rn-realmedia-vbr"
      "application/x-matroska"
      "application/x-mpegurl"
      "application/x-ogg"
      "application/x-ogm"
      "application/x-ogm-audio"
      "application/x-ogm-video"
    ] (_: [ "mpv.desktop" ]);

  nixpkgs.config.allowUnfree = true;
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    auto-optimise-store = true;
    extra-substituters = [ "https://cache.numtide.com" ];
    extra-trusted-public-keys = [ "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=" ];
  };
}
