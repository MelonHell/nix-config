{
  pkgs,
  inputs,
  ...
}:

let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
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
    mpv
    photocraft-app
    prismlauncher
    qbittorrent
    sourcegit
    spotify
    vscode
  ];

  sequoia.icons.overrides = {
    "com.ayugram.desktop".alias = "org.telegram.desktop";
    "org.kde.merkuro.calendar".alias = "calendar";
  };
}
