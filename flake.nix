{
  description = "NixOS desktop with KDE Plasma";

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-sequoia = {
      url = "github:MelonHell/NixSequoia";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    kait2en.url = "git+https://github.com/kaiT2en/KaiT2en-NixOS.git";

    llm-agents.url = "github:numtide/llm-agents.nix";
    codex-agents.url = "github:numtide/llm-agents.nix";
    microvm = {
      url = "github:microvm-nix/microvm.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-obtainium = {
      url = "github:Spliterash/nix-obtainium";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    happ = {
      url = "file+https://nix-obtainium.invalid/github/Happ-proxy/happ-desktop?asset=Happ.linux.x64.deb";
      flake = false;
    };
    photocraft = {
      url = "file+https://nix-obtainium.invalid/github/storytold/photocraft?asset=photocraft-*-linux-x86_64.deb";
      flake = false;
    };
  };

  outputs =
    inputs@{ nixpkgs, ... }:
    let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
    in
    {
      overlays.default = import ./packages;

      nixosConfigurations.home-pc = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [ ./hosts/home-pc ];
      };

      nixosConfigurations.macbook = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [ ./hosts/macbook ];
      };

      packages.x86_64-linux = {
        inherit (inputs.self.nixosConfigurations.home-pc.pkgs)
          happ
          photocraft-app
          discord-phoenix
          sunbird
          ayugram-telegram
          ;
      };

      checks.x86_64-linux = {
        avm2 = import ./system/avm2/test.nix { inherit inputs pkgs; };
        home-session = import ./home/session-check.nix { inherit inputs pkgs; };
      };

      formatter.x86_64-linux = pkgs.nixfmt;
    };
}
