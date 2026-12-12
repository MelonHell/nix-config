{
  pkgs,
  inputs,
  ...
}:

let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  orca = pkgs.symlinkJoin {
    name = "${agents.orca.name}-desktop-icon";
    paths = [ agents.orca ];
    inherit (agents.orca) meta;
    postBuild = ''
      desktopFile="$out/share/applications/orca-ide.desktop"
      rm "$desktopFile"
      # KDE can resolve the themed name orca-ide to the screen reader's orca.svg.
      substitute ${agents.orca}/share/applications/orca-ide.desktop "$desktopFile" \
        --replace-fail 'Icon=orca-ide' 'Icon=${agents.orca}/share/icons/hicolor/256x256/apps/orca-ide.png'
    '';
  };
in
{
  environment.systemPackages = with pkgs; [
    agents.antigravity-cli
    inputs.codex-agents.packages.${pkgs.stdenv.hostPlatform.system}.codex
    orca
    ayugram-telegram
    bitwarden-cli
    bitwarden-desktop
    discord
    discord-phoenix
    gh
    mission-center
    mpv
    photocraft-app
    prismlauncher
    qbittorrent
    sourcegit
    spotify
    vscode
  ];

}
