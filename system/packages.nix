{
  lib,
  pkgs,
  inputs,
  ...
}:

let
  discord-phoenix = pkgs.callPackage ../packages/discord-phoenix.nix { };
  sunbird = pkgs.callPackage ../packages/sunbird.nix { inherit discord-phoenix; };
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
    agents.chatgpt
    agents.codex
    orca
    (callPackage ../packages/ayugram.nix { })
    discord
    discord-phoenix
    sunbird
    gh
    (callPackage ../packages/openwhispr.nix { })
    (callPackage ../packages/photocraft.nix { })
    prismlauncher
    sourcegit
    spotify
    vscode
  ];

  # Sunbird enables autostart only for a launcher installed at this path.
  home-manager.users.melonhell.xdg.dataFile."sunbird/sunbird".source = lib.getExe sunbird;
}
