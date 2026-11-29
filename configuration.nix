{ pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./modules/happ.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "main";
  networking.networkmanager.enable = true;

  time.timeZone = "Europe/Moscow";
  time.hardwareClockInLocalTime = true;
  i18n.defaultLocale = "ru_RU.UTF-8";

  users.users.melonhell = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    shell = pkgs.zsh;
  };

  programs.zsh = {
    enable = true;
    interactiveShellInit = ''
      source ${pkgs.zsh-fzf-tab}/share/fzf-tab/fzf-tab.plugin.zsh
      if [[ $options[zle] = on ]]; then
        source <(${pkgs.fzf}/bin/fzf --zsh)
      fi
    '';
  };
  programs.git.enable = true;
  programs.firefox.enable = true;
  programs.nix-index-database.comma.enable = true;

  nixpkgs.config.allowUnfree = true;

  environment.systemPackages = with pkgs; [
    ayugram-desktop
    discord
    fzf
    prismlauncher
    sourcegit
    vscode
    (callPackage ./modules/tabby-package.nix { })
  ];

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  system.stateVersion = "25.11";
}
