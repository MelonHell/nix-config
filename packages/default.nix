final: _prev: {
  happ = final.callPackage ./happ.nix { };
  # nixpkgs already ships a different photocraft.
  photocraft-app = final.callPackage ./photocraft.nix { };
  openwhispr = final.callPackage ./openwhispr.nix { };
  discord-phoenix = final.callPackage ./discord-phoenix.nix { };
  sunbird = final.callPackage ./sunbird.nix { };
  ayugram-telegram = final.callPackage ./ayugram-telegram.nix { };
  vscode-wayland-menu = final.callPackage ./vscode-wayland-menu.nix { };
}
