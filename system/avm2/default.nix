{ username }:
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  hostUser = config.users.users.${username};
  inherit (hostUser) home;
  uid = if hostUser.uid == null then 1000 else hostUser.uid;
  gid = config.users.groups.${hostUser.group}.gid;
  unit = "container@avm2.service";
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  orcaPort = "16769";
  # Keep the two Orca instances and the two Nix profile databases independent.
  privateDirs = {
    ".config/orca" = "orca";
    ".cache/nix" = "nix-cache";
    ".local/state/nix" = "nix-state";
  };
  privateRoot = "/var/lib/avm2-user";
  enter = pkgs.writeShellApplication {
    name = "avm2-enter";
    inheritPath = false;
    runtimeInputs = [ pkgs.systemd ];
    text = ''
      systemctl is-active --quiet ${unit} || systemctl start ${unit}
      io=--pipe
      if [[ -t 0 && -t 1 && -t 2 ]]; then io=--pty; fi
      workdir=${lib.escapeShellArg home}
      case "$PWD/" in
        ${lib.escapeShellArg home}/*) workdir=$PWD ;;
      esac
      if (( $# == 0 )); then
        set -- /run/current-system/sw/bin/bash -il
      else
        set -- /run/current-system/sw/bin/bash -lc 'exec "$@"' avm2 "$@"
      fi
      exec systemd-run --machine=avm2 --uid=${toString uid} --gid=${toString gid} \
        --service-type=exec --wait --collect --quiet "$io" --expand-environment=no \
        --working-directory="$workdir" --setenv=HOME=${lib.escapeShellArg home} \
        --setenv=XDG_RUNTIME_DIR=/run/user/${toString uid} -- "$@"
    '';
  };
  cli = pkgs.writeShellApplication {
    name = "avm2";
    text = ''
      case "''${1:-}" in
        start|stop|restart|status) exec ${pkgs.systemd}/bin/systemctl "$1" ${unit} ;;
        pair)
          ${pkgs.systemd}/bin/systemctl start ${unit}
          if ! ${lib.getExe pkgs.curl} -fs --noproxy '*' --max-time 2 --retry 60 \
            --retry-all-errors --retry-delay 1 --retry-max-time 60 \
            --output /dev/null http://127.0.0.1:${orcaPort}/; then
            echo 'Orca в AVM2 не отвечает. Проверь avm2 systemctl status orca.' >&2
            exit 1
          fi
          link=$(/run/wrappers/bin/sudo -n -- ${lib.getExe enter} \
            orca pair --environment local --address 127.0.0.1 --json | \
            ${lib.getExe pkgs.jq} -er '.result.pairingUrl')
          exec ${lib.getExe' agents.orca "orca"} environment add --name avm2 --pairing-code "$link"
          ;;
        --) shift ;;
      esac
      exec /run/wrappers/bin/sudo -n -- ${lib.getExe enter} "$@"
    '';
  };
in
{
  imports = [
    (import ./gpu.nix { inherit username; })
    (import ./network.nix { inherit username orcaPort; })
    (import ./store.nix { inherit username; })
  ];

  containers.avm2 = {
    autoStart = false;
    timeoutStartSec = "15min";
    extraFlags = [
      "--timezone=off"
      "--resolv-conf=off"
    ];
    bindMounts = {
      ${home}.isReadOnly = false;
    }
    // lib.mapAttrs' (
      relative: dir:
      lib.nameValuePair "${home}/${relative}" {
        hostPath = "${privateRoot}/${dir}";
        isReadOnly = false;
      }
    ) privateDirs;
    config = {
      system.stateVersion = "26.05";
      time.timeZone = "UTC";
      i18n.defaultLocale = "en_US.UTF-8";
      networking.useHostResolvConf = false;
      networking.nameservers = [ "1.1.1.1" ];
      networking.firewall.enable = false;
      users.groups.${hostUser.group}.gid = gid;
      users.users.${username} = {
        inherit home uid;
        group = hostUser.group;
        isNormalUser = true;
        createHome = false;
        linger = true;
        shell = pkgs.bashInteractive;
      };
      programs.nix-ld.enable = true;
      environment.variables.ORCA_INSTANCE_ID = "avm2";
      environment.systemPackages = with pkgs; [
        agents.antigravity-cli
        agents.claude-code
        inputs.codex-agents.packages.${pkgs.stdenv.hostPlatform.system}.codex
        agents.openspec
        agents.openspecui
        agents.opencode
        agents.omp
        (agents.pi.override { useBun = false; })
        agents.orca
        bubblewrap
        bun
        git
        git-lfs
        jq
        nodejs_24
        python3
        ripgrep
        uv
      ];
      systemd.services.orca = {
        description = "AVM2 Orca server";
        wantedBy = [ "multi-user.target" ];
        requires = [ "user@${toString uid}.service" ];
        after = [ "user@${toString uid}.service" ];
        environment = {
          HOME = home;
          XDG_RUNTIME_DIR = "/run/user/${toString uid}";
        };
        serviceConfig = {
          User = username;
          WorkingDirectory = home;
          ExecStart = "${pkgs.bashInteractive}/bin/bash -lc 'exec ${lib.getExe' agents.orca "orca"} serve --supervise --no-pairing --refuse-public --bind 0.0.0.0 --port ${orcaPort}'";
          Restart = "on-failure";
          RestartSec = 5;
          UMask = "0077";
        };
      };
    };
  };

  # nspawn would create missing nested mount points as root in the shared home.
  systemd.services."container@avm2".preStart = lib.mkBefore ''
    ${pkgs.util-linux}/bin/runuser -u ${lib.escapeShellArg username} -- \
      ${pkgs.coreutils}/bin/mkdir -p -- ${
        lib.escapeShellArgs (map (dir: "${home}/${dir}") (lib.attrNames privateDirs))
      }
  '';

  systemd.tmpfiles.rules = [
    "d ${privateRoot} 0755 root root -"
  ]
  ++ map (dir: "d ${privateRoot}/${dir} 0700 ${username} ${hostUser.group} -") (
    lib.attrValues privateDirs
  );

  systemd.sockets.avm2-orca = {
    wantedBy = [ unit ];
    partOf = [ unit ];
    listenStreams = [ "127.0.0.1:${orcaPort}" ];
  };
  systemd.services.avm2-orca = {
    bindsTo = [ unit ];
    after = [ unit ];
    serviceConfig = {
      NetworkNamespacePath = "/run/netns/avm2";
      ExecStart = "${pkgs.systemd}/lib/systemd/systemd-socket-proxyd 127.0.0.1:${orcaPort}";
      DynamicUser = true;
    };
  };

  environment.systemPackages = [ cli ];
  security.sudo.extraRules = [
    {
      users = [ username ];
      commands = [
        {
          command = lib.getExe enter;
          options = [
            "NOPASSWD"
            "NOSETENV"
          ];
        }
      ];
    }
  ];
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (subject.user == ${builtins.toJSON username} &&
          action.id == "org.freedesktop.systemd1.manage-units" &&
          action.lookup("unit") == "${unit}" &&
          ["start", "stop", "restart"].indexOf(action.lookup("verb")) >= 0) {
        return polkit.Result.YES;
      }
    });
  '';
}
