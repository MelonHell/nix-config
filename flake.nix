{
  description = "NixOS desktop with KDE Plasma";

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-unstable";
    llm-agents.url = "github:numtide/llm-agents.nix/539f2d1a22561e31b44c0853eae6e886ea2833a1";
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
      mac-tahoe,
    }:
    {
      nixosConfigurations.main = nixpkgs.lib.nixosSystem {
        specialArgs.tahoeSource = mac-tahoe;
        modules = [
          ./configuration.nix
          ./modules/desktop.nix
          (
            { pkgs, ... }:
            {
              environment.systemPackages = with llm-agents.packages.${pkgs.stdenv.hostPlatform.system}; [
                chatgpt
                codex
              ];
              system.configurationRevision = self.rev or self.dirtyRev or null;
            }
          )
        ];
      };

      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt;
    };
}
