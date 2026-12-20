{
  pkgs,
  inputs,
  ...
}:

let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  minecraftWindowDesktop = pkgs.makeDesktopItem {
    name = "com.mojang.minecraft";
    desktopName = "Minecraft";
    exec = "prismlauncher";
    icon = "com.mojang.minecraft";
    startupWMClass = "com.mojang.minecraft";
    noDisplay = true;
  };
  spotifyIcon = {
    id = "tQBv6ezYwU";
    hash = "sha256-ET1IbzE5zB9yLAcHfGtTklcxxUB4qprEOUBdGvlnFEM=";
  };
in
{
  environment.systemPackages = with pkgs; [
    agents.antigravity-cli
    inputs.codex-agents.packages.${pkgs.stdenv.hostPlatform.system}.codex
    agents.orca
    ayugram-telegram
    bitwarden-cli
    bitwarden-desktop
    discord
    discord-phoenix
    gh
    hunspell
    hunspellDicts.en_US
    hunspellDicts.ru_RU
    libreoffice-qt
    minecraftWindowDesktop
    mpv
    photocraft-app
    prismlauncher
    qbittorrent
    sourcegit
    spotify
    vscode
  ];

  sequoia.apps.telegram.enable = true;

  sequoia.icons = {
    style = "tahoe";
    autoWrapMissing = true;
    overrides = {
      "com.ayugram.desktop".alias = "org.telegram.desktop";
      "org.kde.merkuro.calendar".alias = "calendar";

      "com.mojang.minecraft".macosIcons = {
        id = "mA1yrCNDhQ";
        hash = "sha256-9wywbpm6zozYDUaab9m3Kzlo9tCcRIbwhHpZXJ/WJ+g=";
      };
      "org.prismlauncher.PrismLauncher".macosIcons = {
        id = "18BTP7wC9n";
        hash = "sha256-DkrdnY0y/qovD3fSgKWqAOZj6k+t2ihm0BT4KKpzMfg=";
      };
      "org.kde.dolphin".macosIcons = {
        id = "rPLXMMYMyz";
        hash = "sha256-TyFmLa41huEr0GIkhdYBAMvv3ajilpNMK+AfOBxQ5ts=";
      };
      "spotify-client".macosIcons = spotifyIcon;
      "spotify".macosIcons = spotifyIcon;

      "vscode".variant = "dark";
      "utilities-system-monitor".variant = "dark";
    };
  };
}
