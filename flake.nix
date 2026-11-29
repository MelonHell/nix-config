{
  description = "NixOS desktop with KDE Plasma";

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-unstable";
    llm-agents.url = "github:numtide/llm-agents.nix/539f2d1a22561e31b44c0853eae6e886ea2833a1";
    nix-index-database = {
      url = "github:nix-community/nix-index-database/905f3e6f1e78165e79457c0bbe7ec4b885a5fce1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    mac-tahoe = {
      url = "github:lestercorderomurillo/macos-tahoe-liquid-kde/v0.85.17";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      llm-agents,
      nix-index-database,
      mac-tahoe,
    }:
    {
      nixosConfigurations.main = nixpkgs.lib.nixosSystem {
        specialArgs.tahoeSource = mac-tahoe;
        modules = [
          ./configuration.nix
          ./modules/desktop.nix
          nix-index-database.nixosModules.default
          (
            { pkgs, ... }:
            {
              environment.systemPackages = with llm-agents.packages.${pkgs.stdenv.hostPlatform.system}; [
                chatgpt
                codex
                orca
              ];
              system.configurationRevision = self.rev or self.dirtyRev or null;
            }
          )
        ];
      };

      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt;
    };
}
