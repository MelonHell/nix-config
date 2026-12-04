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
    apple-fonts = {
      url = "git+https://github.com/Lyndeno/apple-fonts.nix?shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    mac-tahoe = {
      url = "github:lestercorderomurillo/macos-tahoe-liquid-kde/v0.85.17";
      flake = false;
    };
  };

  outputs =
    inputs@{ nixpkgs, ... }:
    let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
      plasmaPreview = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [ ./system/preview-desktop.nix ];
      };
    in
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

      packages.x86_64-linux.plasma-preview = pkgs.writeShellApplication {
        name = "plasma-preview";
        runtimeInputs = [ pkgs.coreutils ];
        text = ''
          preview_runner="${nixpkgs.lib.getExe plasmaPreview.config.system.build.vm}"
          if [[ "''${1:-}" == --fresh ]]; then
            shift
            preview_dir="$(mktemp -d)"
            trap 'rm -rf -- "$preview_dir"' EXIT
            export NIX_DISK_IMAGE="$preview_dir/desktop.qcow2"
            "$preview_runner" "$@"
            exit
          fi

          preview_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/plasma-preview"
          export NIX_DISK_IMAGE="''${NIX_DISK_IMAGE:-$preview_dir/new-ui.qcow2}"
          mkdir -p "$(dirname -- "$NIX_DISK_IMAGE")"
          exec "$preview_runner" "$@"
        '';
      };

      checks.x86_64-linux.quickshell = pkgs.runCommand "check-quickshell" { } ''
        cd ${plasmaPreview.config.environment.etc."xdg/quickshell/new-ui".source}
        ${pkgs.python3}/bin/python3 ${./system/check-shell-resources.py} .
        shopt -s globstar
        for source in **/*.qml; do
          ${pkgs.qt6.qtdeclarative}/libexec/qmlcachegen --only-bytecode \
            --resource-path "/$source" -o "$TMPDIR/test.qmlc" "$source"
        done
        touch "$out"
      '';
      formatter.x86_64-linux = pkgs.nixfmt;
    };
}
