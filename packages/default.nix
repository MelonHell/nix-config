final: prev: {
  kdePackages = prev.kdePackages.overrideScope (
    _: kdePrev: {
      # Expose Linux zswap counters in Plasma's memory sensor plugin.
      ksystemstats = kdePrev.ksystemstats.overrideAttrs (old: {
        patches = old.patches ++ [ ./ksystemstats-zswap.patch ];
      });
    }
  );
  happ = final.callPackage ./happ.nix { };
  # nixpkgs already ships a different photocraft.
  photocraft-app = final.callPackage ./photocraft.nix { };
  discord = final.callPackage ./discord.nix { inherit (prev) discord; };
  discord-phoenix = final.callPackage ./discord-phoenix.nix { };
  sunbird = final.callPackage ./sunbird.nix { };
  ayugram-telegram = final.callPackage ./ayugram-telegram.nix { };
}
