{
  config,
  lib,
  pkgs,
  inputs,
  username,
  vm,
  ...
}:
let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  sshAgentSocket = "/run/avm-ssh-agent.sock";
in
{
  imports = [
    inputs.home-manager.nixosModules.home-manager
    inputs.nix-index-database.nixosModules.default
  ];

  system.stateVersion = "26.05";

  microvm = {
    hypervisor = "qemu";
    inherit (vm) vcpu mem;
    balloon = true;

    vsock.cid = vm.vsockCid;
    vsock.ssh.enable = true;

    interfaces = [ ];
    qemu.extraArgs = [
      "-netdev"
      "tap,id=eth0,ifname=guest0,script=no,downscript=no"
      "-device"
      "virtio-net-pci,netdev=eth0,mac=02:00:00:00:42:42"
      # microvm.nix задаёт format=raw для QEMU; -set меняет его до открытия дисков.
      "-set"
      "drive.vda.format=qcow2"
      "-set"
      "drive.vdb.format=qcow2"
      "-set"
      "drive.vdc.format=qcow2"
    ];

    shares = [
      {
        proto = "virtiofs";
        tag = "ro-store";
        source = "/nix/store";
        mountPoint = "/nix/.ro-store";
        cache = "always";
      }
      {
        proto = "virtiofs";
        tag = "avm-host";
        source = vm.hostDir;
        mountPoint = vm.hostDir;
        readOnly = true;
      }
      {
        proto = "virtiofs";
        tag = "avm-shares";
        source = vm.sharesDir;
        mountPoint = vm.sharesDir;
        posixAcl = false;
        #! virtiofsd работает от root: всё, что создаёт гость (в том числе его
        #! root), на хосте принадлежит пользователю, а устройства создать нельзя
        extraArgs = [
          "--translate-uid=squash-guest:0:1000:4294967295"
          "--translate-gid=squash-guest:0:100:4294967295"
          "--modcaps=-mknod"
        ];
      }
    ];

    preStart = lib.concatMapStringsSep "\n" (volume: ''
      if [ ! -e ${lib.escapeShellArg volume.image} ]; then
        (
          export PATH=${
            lib.makeBinPath [
              pkgs.coreutils
              pkgs.e2fsprogs
              pkgs.util-linux
              config.microvm.qemu.package
            ]
          }:$PATH
          umask ${if volume.fsType == "swap" then "077" else "022"}
          tmp=$(mktemp -d ${lib.escapeShellArg "${vm.disksDir}/.create-XXXXXX"})
          trap 'rm -rf "$tmp"' EXIT
          truncate -s ${toString volume.size}M "$tmp/disk.raw"
          if [ ${lib.escapeShellArg volume.fsType} = swap ]; then
            mkswap "$tmp/disk.raw"
          else
            mkfs.ext4 -q "$tmp/disk.raw"
          fi
          qemu-img convert -f raw -O qcow2 "$tmp/disk.raw" "$tmp/disk.qcow2"
          mv "$tmp/disk.qcow2" ${lib.escapeShellArg volume.image}
        )
      fi
    '') config.microvm.volumes;

    volumes = [
      {
        image = "${vm.disksDir}/root.qcow2";
        imageType = "qcow2";
        autoCreate = false;
        mountPoint = "/";
        size = 102400;
      }
      {
        image = "${vm.disksDir}/docker.qcow2";
        imageType = "qcow2";
        autoCreate = false;
        mountPoint = "/var/lib/docker";
        size = 32768;
      }
      {
        image = "${vm.disksDir}/swap.qcow2";
        imageType = "qcow2";
        autoCreate = false;
        mountPoint = null;
        fsType = "swap";
        serial = "avm-swap";
        size = 25600;
      }
    ];
  };

  swapDevices = [ { device = "/dev/disk/by-id/virtio-avm-swap"; } ];

  networking.hostName = vm.name;
  networking.useDHCP = false;
  networking.usePredictableInterfaceNames = false;
  networking.interfaces.eth0.ipv4.addresses = [
    {
      address = vm.guest;
      prefixLength = 30;
    }
  ];
  networking.defaultGateway = {
    address = vm.gateway;
    interface = "eth0";
  };
  networking.nameservers = [ "1.1.1.1" ];
  networking.firewall.enable = false;

  nix = {
    gc.automatic = false;
    nixPath = [ "nixpkgs=${inputs.nixpkgs}" ];
    registry.nixpkgs.flake = inputs.nixpkgs;
    settings = {
      nix-path = config.nix.nixPath;
      warn-dirty = false;
      auto-optimise-store = true;
      use-xdg-base-directories = true;
      experimental-features = [
        "nix-command"
        "flakes"
        "pipe-operators"
      ];
      stalled-download-timeout = 3;
      connect-timeout = 3;
      substituters = lib.mkBefore [
        "https://mirror.yandex.ru/nixos"
        "https://cache.nixos.org"
        "https://nix-community.cachix.org"
        "https://cache.numtide.com"
      ];
      trusted-public-keys = lib.mkBefore [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      ];
    };
  };

  programs.nix-index-database.comma.enable = true;
  programs.zsh = {
    enable = true;
    enableGlobalCompInit = false;
  };
  programs.java = {
    enable = true;
    package = pkgs.zulu25;
  };
  programs.nix-ld = {
    enable = true;
    libraries = [
      pkgs.stdenv.cc.cc.lib
      pkgs.zlib
    ];
  };

  environment = {
    variables.NIX_REMOTE = "daemon";
    sessionVariables.LD_LIBRARY_PATH = lib.makeLibraryPath [
      pkgs.stdenv.cc.cc.lib
      pkgs.zlib
    ];
    shells = [ pkgs.zsh ];
    systemPackages = with pkgs; [
      bun
      ffmpeg
      firefox
      git
      git-lfs
      jq
      nodejs_24
      python313
      python313Packages.pip
      python313Packages.virtualenv
      uv
      waypipe
      yq-go
    ];
  };

  users.users.${username} = {
    isNormalUser = true;
    uid = 1000;
    linger = true;
    description = username;
    extraGroups = [
      "wheel"
      "docker"
    ];
    shell = pkgs.zsh;
  };

  security.sudo.wheelNeedsPassword = false;

  services.openssh = {
    enable = true;
    #! управление VM использует vsock (sshd-vsock.socket от systemd-ssh-generator)
    openFirewall = false;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
    authorizedKeysFiles = lib.mkForce [ "${vm.hostDir}/authorized_keys" ];
  };

  programs.ssh.extraConfig = ''
    Host melonhell.ru
      User root
      IdentityAgent ${sshAgentSocket}
      StrictHostKeyChecking yes
  '';
  programs.ssh.knownHosts."melonhell.ru".publicKey =
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINjuAcHF490gu65fuuRR/H6lrJhGrm0L809i2k5dOTs/";

  environment.extraInit = ''
    if [ -z "''${SSH_AUTH_SOCK:-}" ]; then
      export SSH_AUTH_SOCK=${sshAgentSocket}
    fi
  '';

  virtualisation.docker = {
    enable = true;
    storageDriver = "overlay2";
  };

  #! своего nix-daemon нет (store read-only), сборки уходят в хостовый через vsock
  systemd.sockets.host-nix-daemon = {
    wantedBy = [ "sockets.target" ];
    socketConfig = {
      ListenStream = "/nix/var/nix/daemon-socket/socket";
      SocketMode = "0666";
      Accept = true;
    };
  };
  systemd.services."host-nix-daemon@".serviceConfig = {
    ExecStart = "${lib.getExe pkgs.socat} STDIO VSOCK-CONNECT:2:${toString vm.nixDaemonPort}";
    StandardInput = "socket";
  };

  systemd.sockets.host-ssh-agent = {
    wantedBy = [ "sockets.target" ];
    socketConfig = {
      ListenStream = sshAgentSocket;
      SocketUser = username;
      SocketMode = "0600";
      Accept = true;
    };
  };
  systemd.services."host-ssh-agent@".serviceConfig = {
    User = username;
    ExecStart = "${lib.getExe pkgs.socat} STDIO VSOCK-CONNECT:2:${toString vm.sshAgentPort}";
    StandardInput = "socket";
  };

  systemd.services."home-manager-${username}" = {
    wants = [ "host-nix-daemon.socket" ];
    after = [ "host-nix-daemon.socket" ];
  };

  #! список монтирований готовит хост (avm-prepare), здесь только bind на место
  systemd.services.avm-mounts = {
    wantedBy = [ "multi-user.target" ];
    after = [ "home-manager-${username}.service" ];
    unitConfig.RequiresMountsFor = [
      vm.hostDir
      vm.sharesDir
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    path = [
      pkgs.coreutils
      pkgs.util-linux
    ];
    #! повторный запуск (avm reload) снимает и ставит только изменившиеся записи
    script = ''
      state=/run/avm-mounts.tsv
      touch $state
      sort -u ${vm.hostDir}/mounts.tsv >$state.new

      comm -23 $state $state.new | sort -t$'\t' -k2,2r |
        while IFS=$'\t' read -r name guest; do
          umount -l "$guest" || true
        done

      comm -13 $state $state.new | sort -t$'\t' -k2,2 |
        while IFS=$'\t' read -r name guest; do
          source=${vm.sharesDir}/$name
          if [ -d "$source" ]; then
            mkdir -p "$guest"
          else
            mkdir -p "$(dirname "$guest")"
            [ -e "$guest" ] || touch "$guest"
          fi
          mount --bind "$source" "$guest"
          if [[ $name == *:ro ]]; then
            mount -o remount,bind,ro "$guest"
          fi
        done

      mv $state.new $state
    '';
    reload = config.systemd.services.avm-mounts.script;
  };

  systemd.sockets.avm-orca = {
    description = "Orca server for the host over vsock";
    wantedBy = [ "sockets.target" ];
    listenStreams = [ "vsock::${toString vm.orcaPort}" ];
    socketConfig.Accept = true;
  };

  systemd.services."avm-orca@".serviceConfig = {
    User = username;
    StandardInput = "socket";
    ExecStart = pkgs.writeShellScript "avm-orca-proxy" ''
      set -eu
      ${lib.getExe pkgs.python3} -c 'import socket, sys; sys.exit(socket.socket(fileno=0).getpeername()[0] != socket.VMADDR_CID_HOST)'
      exec ${lib.getExe pkgs.socat} STDIO TCP4:127.0.0.1:${toString vm.orcaPort}
    '';
  };

  systemd.services.orca = {
    description = "Orca remote agent sessions";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    requires = [ "avm-mounts.service" ];
    after = [
      "network-online.target"
      "avm-mounts.service"
    ];
    environment = {
      HOME = "/home/${username}";
      XDG_RUNTIME_DIR = "/run/user/${toString config.users.users.${username}.uid}";
      DBUS_SESSION_BUS_ADDRESS = "unix:path=/run/user/${toString config.users.users.${username}.uid}/bus";
    };
    serviceConfig = {
      User = username;
      WorkingDirectory = "/home/${username}";
      ExecStart = "${
        lib.getExe config.users.users.${username}.shell
      } -lc 'exec ${lib.getExe' agents.orca "orca"} serve --supervise --no-pairing --bind 0.0.0.0 --port ${toString vm.orcaPort} --refuse-public'";
      Restart = "on-failure";
      RestartSec = 10;
      TimeoutStopSec = 90;
      KillMode = "process";
      UMask = "0077";
    };
  };

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;

    users.${username} = {
      home.stateVersion = "26.05";
      home.sessionPath = [ "$HOME/.local/bin" ];
      home.packages = [
        agents.antigravity-cli
        agents.claude-code
        inputs.codex-agents.packages.${pkgs.stdenv.hostPlatform.system}.codex
        agents.openspec
        agents.openspecui
        agents.opencode
        agents.omp
        (agents.pi.override { useBun = false; })
        agents.orca
        pkgs.bat
        pkgs.bubblewrap
        pkgs.zsh-completions
      ];

      programs.fzf.enable = true;
      programs.zsh = {
        enable = true;
        autosuggestion.enable = true;
        syntaxHighlighting.enable = true;
        autocd = true;
        history.size = 100000;
        # Общий /nix/store делает полный обход каталогов дополнений медленным.
        completionInit = "autoload -U compinit && compinit -C";
        initContent = "bindkey -e";
        plugins = [
          {
            name = "zsh-fzf-tab";
            src = pkgs.zsh-fzf-tab;
            file = "share/fzf-tab/fzf-tab.plugin.zsh";
          }
        ];
      };

      programs.git = {
        enable = true;
        lfs.enable = true;
        settings = {
          user.name = "MelonHell";
          user.email = "MelonHell@ya.ru";
          core.fileMode = false;
          core.autocrlf = "input";
          url."git@github.com:".insteadOf = "https://github.com/";
          url."git@gitlab.com:".insteadOf = "https://gitlab.com/";
        };
      };
    };
  };
}
