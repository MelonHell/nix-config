{ username }:
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  name = "container@avm2";
  state = "/var/lib/avm2-nix";
  container = config.containers.avm2;
  nixStore = lib.getExe' config.nix.package "nix-store";
  home = config.home-manager.users.${username}.home.activationPackage or null;

  # NixOS nspawn hardcodes these host mounts. Replace them before guest init.
  hostBinds = [
    "--bind-ro=/nix/store:/nix/store"
    "--bind-ro=/nix/var/nix/db:/nix/var/nix/db"
    "--bind-ro=/nix/var/nix/daemon-socket:/nix/var/nix/daemon-socket"
    ":/nix/var/nix/profiles"
    ":/nix/var/nix/gcroots"
  ];
  startLines = lib.splitString "\n" config.systemd.services.${name}.script;
  matching = bind: lib.filter (lib.hasInfix bind) startLines;
  start = pkgs.writeShellScript "start-avm2" (
    "set -e"
    + "\n"
    + lib.concatMapStringsSep "\n" (
      line:
      if lib.hasInfix (lib.head hostBinds) line then "  " + ''--bind="${state}/nix:/nix" \'' else line
    ) (lib.filter (line: !lib.any (bind: lib.hasInfix bind line) (lib.tail hostBinds)) startLines)
  );

  seed = pkgs.writeShellApplication {
    name = "seed-avm2-store";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.findutils
    ];
    text = ''
      system=${lib.escapeShellArg (toString container.path)}
      state=${lib.escapeShellArg state}
      store="local?root=$state"
      install -d -m 0700 "$state"
      install -d -m 0755 "$state/nix/store" "$state/nix/var/nix/gcroots"

      staging=$(mktemp -d "$state/.seed-XXXXXX")
      trap 'rm -rf "$staging"' EXIT

      # The runner's closure includes the upstream container-init wrapper.
      ${nixStore} --store daemon --query --requisites "$system" ${start} ${
        lib.optionalString (home != null) (lib.escapeShellArg (toString home))
      } > "$staging/closure"
      xargs -r ${nixStore} --store "$store" --check-validity --print-invalid \
        < "$staging/closure" > "$staging/missing"

      while IFS= read -r path; do
        output="$state/nix/store/''${path##*/}"
        cp -a --reflink=auto -- "$path" "$staging/output"
        rm -rf -- "$output"
        mv -T -- "$staging/output" "$output"
      done < "$staging/missing"

      xargs -r ${nixStore} --store daemon --dump-db < "$staging/missing" | \
        ${nixStore} --store "$store" --load-db
      ln -sfnT "$system" "$state/nix/var/nix/gcroots/avm2-system"
      ${lib.optionalString (home != null) ''
        ln -sfnT ${lib.escapeShellArg (toString home)} "$state/nix/var/nix/gcroots/host-home"
      ''}
    '';
  };
in
{
  assertions = [
    {
      assertion = lib.all (bind: lib.length (matching bind) == 1) hostBinds;
      message = "Review the NixOS nspawn Nix mounts for avm2 after updating nixpkgs.";
    }
  ];

  systemd.services.${name} = {
    preStart = lib.mkBefore ''
      ${lib.getExe seed}
    '';
    serviceConfig.ExecStart = lib.mkForce "${start}";
  };

  containers.avm2.config = {
    environment.variables.NIX_REMOTE = "daemon";
    nix = {
      daemon.enable = true;
      nixPath = [ "nixpkgs=${inputs.nixpkgs}" ];
      registry.nixpkgs.flake = inputs.nixpkgs;
      settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        flake-registry = "";
        sandbox-fallback = lib.mkForce true;
        use-xdg-base-directories = true;
      };
    };
  };
}
