{ username }:
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  user = config.users.users.${username};
  vm = rec {
    name = "agent";
    unit = "microvm@${name}.service";
    vcpu = 4;
    mem = 8192;
    vsockCid = 4242;
    nixDaemonPort = 54545;

    stateDir = "${user.home}/agent-vm";
    configFile = "${stateDir}/config.yml";
    sshKey = "${stateDir}/ssh/id_ed25519";
    hostDir = "/run/avm/host";
    sharesDir = "/run/avm/shares";
    disksDir = "/run/avm/disks";

    gateway = "172.30.42.1";
    guest = "172.30.42.2";
    lanMac = "02:00:00:00:42:25";
    hostGateway = "172.30.43.1";
    hostPeer = "172.30.43.2";
  };
  network = import ./network.nix { inherit pkgs vm; };
  prepare = import ./prepare.nix {
    inherit
      lib
      pkgs
      username
      vm
      network
      ;
  };
  avm = pkgs.callPackage ./avm.nix { inherit vm; };
  nixProxy = pkgs.writeShellScript "avm-nix-proxy" ''
    set -eu
    ${lib.getExe pkgs.python3} -c 'import socket, sys; sys.exit(socket.socket(fileno=0).getpeername()[0] != ${toString vm.vsockCid})'
    exec ${lib.getExe pkgs.socat} STDIO UNIX-CONNECT:/nix/var/nix/daemon-socket/socket
  '';
in
{
  imports = [ inputs.microvm.nixosModules.host ];

  microvm.vms.${vm.name} = {
    config = ./guest.nix;
    specialArgs = { inherit inputs username vm; };
    autostart = false;
    restartIfChanged = false;
  };

  systemd.services.avm-prepare = {
    description = "Prepare mounts and configuration for the agent VM";
    requiredBy = [ "microvm-virtiofsd@${vm.name}.service" ];
    before = [ "microvm-virtiofsd@${vm.name}.service" ];
    partOf = [ vm.unit ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStartPre = [
        "${prepare.cleanup}"
        "${lib.getExe' pkgs.coreutils "install"} -d -m 711 /run/avm"
      ];
      ExecStart = lib.getExe prepare.start;
      ExecReload = "${lib.getExe prepare.start} mounts";
      ExecStopPost = prepare.cleanup;
    };
  };

  systemd.services."microvm@${vm.name}".serviceConfig = {
    Restart = lib.mkForce "on-failure";
    ExecStart = lib.mkForce [
      ""
      "+${lib.getExe network.start} ${config.microvm.stateDir}/${vm.name}/current/bin/microvm-run"
    ];
    KillMode = "mixed";
    ExecStopPost = [
      "-+${lib.getExe' pkgs.iproute2 "ip"} netns delete avm"
      "-+${lib.getExe' pkgs.iproute2 "ip"} netns delete avm-host"
    ];
  };

  systemd.sockets.avm-nix-daemon = {
    description = "Host Nix daemon for the agent VM over vsock";
    partOf = [ vm.unit ];
    requiredBy = [ vm.unit ];
    before = [ vm.unit ];
    listenStreams = [ "vsock::${toString vm.nixDaemonPort}" ];
    socketConfig.Accept = true;
  };
  systemd.services."avm-nix-daemon@".serviceConfig = {
    User = username;
    ExecStart = nixProxy;
    StandardInput = "socket";
  };

  environment.systemPackages = [
    avm
    pkgs.waypipe
  ];

  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      var unit = action.lookup("unit");
      var verb = action.lookup("verb");
      if (action.id == "org.freedesktop.systemd1.manage-units" && subject.user == ${builtins.toJSON username} &&
          ((unit == ${builtins.toJSON vm.unit} && ["start", "stop", "restart"].indexOf(verb) >= 0) ||
           (unit == "avm-prepare.service" && verb == "reload"))) {
        return polkit.Result.YES;
      }
    });
  '';

  programs.ssh.extraConfig = ''
    Host ${vm.name}
      User ${username}
      ProxyCommand ${pkgs.systemd}/lib/systemd/systemd-ssh-proxy vsock/${toString vm.vsockCid} 22
      ProxyUseFdpass yes
      IdentityFile ${lib.escapeShellArg vm.sshKey}
      IdentitiesOnly yes
      StrictHostKeyChecking no
      UserKnownHostsFile /dev/null
      LogLevel ERROR
  '';
}
