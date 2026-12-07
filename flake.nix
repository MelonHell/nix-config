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
    openwhispr = {
      url = "file+https://nix-obtainium.invalid/github/OpenWhispr/openwhispr?asset=OpenWhispr-*-linux-x86_64.AppImage";
      flake = false;
    };
    photocraft = {
      url = "file+https://nix-obtainium.invalid/github/storytold/photocraft?asset=photocraft-*-linux-x86_64.deb";
      flake = false;
    };
    apple-fonts = {
      url = "git+https://github.com/Lyndeno/apple-fonts.nix?shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{ nixpkgs, ... }:
    let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
      previewModules = [
        inputs.self.nixosModules.sequoia
        ./desktop/preview
      ];
      plasmaPreview = nixpkgs.lib.nixosSystem { modules = previewModules; };
      plasmaPreviewHeadless = nixpkgs.lib.nixosSystem {
        modules = previewModules ++ [ { preview.headless = true; } ];
      };
    in
    {
      overlays.default = import ./packages;

      nixosModules = {
        sequoia = import ./desktop { inherit (inputs) apple-fonts plasma-manager; };
        sequoiaTheme = import ./desktop/theme.nix { inherit (inputs) apple-fonts plasma-manager; };
        sequoiaShell = import ./desktop/nixos/quickshell.nix;
      };

      nixosConfigurations.home-pc = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [ ./hosts/home-pc ];
      };

      packages.x86_64-linux = {
        inherit (inputs.self.nixosConfigurations.home-pc.pkgs)
          happ
          photocraft-app
          openwhispr
          discord-phoenix
          sunbird
          ayugram-telegram
          ;
        plasma-preview = pkgs.callPackage ./desktop/preview/runner.nix {
          vm = plasmaPreview.config.system.build.vm;
        };
        plasma-preview-shot = pkgs.callPackage ./desktop/preview/shot.nix {
          vm = plasmaPreviewHeadless.config.system.build.vm;
        };
      };

      checks.x86_64-linux =
        let
          shellConfig = plasmaPreview.config.environment.etc."xdg/quickshell/sequoia-shell".source;
          fromSystem =
            name:
            pkgs.lib.findFirst (
              p: pkgs.lib.getName p == name
            ) (throw name) plasmaPreview.config.environment.systemPackages;
        in
        import ./desktop/checks {
          inherit pkgs shellConfig;
          plasmaDesktop = plasmaPreview.pkgs.kdePackages.plasma-desktop;
          sequoiaTheme = fromSystem "sequoia-theme";
          sequoiaSddm = fromSystem "sequoia-sddm";
        }
        // {
          wayland-integration = import ./desktop/checks/wayland-integration.nix {
            inherit inputs pkgs shellConfig;
          };
          telegram-theme = pkgs.callPackage ./desktop/apps/telegram/check.nix { };
        };
      formatter.x86_64-linux = pkgs.nixfmt;
    };
}
