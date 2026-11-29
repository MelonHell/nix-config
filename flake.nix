{
  description = "NixOS desktop with KDE Plasma";

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    llm-agents.url = "github:numtide/llm-agents.nix";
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
    openwhispr = {
      url = "file+https://nix-obtainium.invalid/github/OpenWhispr/openwhispr?asset=OpenWhispr-*-linux-x86_64.AppImage";
      flake = false;
    };
    tabby = {
      url = "file+https://nix-obtainium.invalid/github/Eugeny/tabby?asset=tabby-*-linux-x64.deb";
      flake = false;
    };
    mac-tahoe = {
      url = "github:lestercorderomurillo/macos-tahoe-liquid-kde/v0.85.17";
      flake = false;
    };
  };

  outputs =
    inputs@{ nixpkgs, ... }:
    {
      nixosConfigurations.main = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [
          ./system
          inputs.nix-index-database.nixosModules.default
          inputs.nix-obtainium.nixosModules.default
          inputs.home-manager.nixosModules.home-manager
          {
            nix.obtainium = {
              enable = true;
              flake = inputs.self;
            };
            system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "before-home-manager";
              sharedModules = [ inputs.plasma-manager.homeModules.plasma-manager ];
              extraSpecialArgs = { inherit inputs; };
              users.melonhell = ./home;
            };
          }
        ];
      };

      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt;
    };
}
