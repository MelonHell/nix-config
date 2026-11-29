{ pkgs, inputs, ... }:

let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  environment.systemPackages = with pkgs; [
    agents.chatgpt
    agents.codex
    agents.orca
    ayugram-desktop
    discord
    fzf
    gh
    prismlauncher
    sourcegit
    vscode
    (callPackage ../packages/tabby.nix { })
  ];
}
