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
  sshAgentSocket = config.home-manager.users.${username}.systemd.user.sessionVariables.SSH_AUTH_SOCK;
  vm = rec {
    name = "agent";
    unit = "microvm@${name}.service";
    vcpu = 4;
    mem = 8192;
    vsockCid = 4242;
    nixDaemonPort = 54545;
    hostSshPort = 54546;
    sshAgentPort = 54547;
    orcaPort = 6768;
    orcaClientPort = 16768;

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
  vmSocket = address: description: {
    inherit description;
    partOf = [ vm.unit ];
    requiredBy = [ vm.unit ];
    before = [ vm.unit ];
    listenStreams = [ address ];
    socketConfig.Accept = true;
  };
  vsockProxy =
    name: address:
    pkgs.writeShellScript name ''
      set -eu
      ${lib.getExe pkgs.python3} -c 'import socket, sys; sys.exit(socket.socket(fileno=0).getpeername()[0] != ${toString vm.vsockCid})'
      exec ${lib.getExe pkgs.socat} STDIO ${lib.escapeShellArg address}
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

  systemd.sockets.avm-nix-daemon = vmSocket "vsock::${toString vm.nixDaemonPort}" "Host Nix daemon for the agent VM over vsock";
  systemd.services."avm-nix-daemon@".serviceConfig = {
    User = username;
    ExecStart = vsockProxy "avm-nix-proxy" "UNIX-CONNECT:/nix/var/nix/daemon-socket/socket";
    StandardInput = "socket";
  };

  systemd.sockets.avm-host-ssh = vmSocket "vsock::${toString vm.hostSshPort}" "Host SSH for the agent VM over vsock";
  systemd.services."avm-host-ssh@".serviceConfig = {
    User = username;
    ExecStart = vsockProxy "avm-ssh-proxy" "TCP4:127.0.0.1:${toString (builtins.head config.services.openssh.ports)}";
    StandardInput = "socket";
  };

  systemd.sockets.avm-ssh-agent = vmSocket "vsock::${toString vm.sshAgentPort}" "Host SSH agent for the agent VM over vsock";
  systemd.services."avm-ssh-agent@".serviceConfig = {
    User = username;
    ExecStart = vsockProxy "avm-ssh-agent-proxy" "UNIX-CONNECT:${sshAgentSocket}";
    StandardInput = "socket";
  };

  systemd.sockets.avm-orca = vmSocket "127.0.0.1:${toString vm.orcaClientPort}" "Local access to Orca in the agent VM";
  systemd.services."avm-orca@".serviceConfig = {
    User = username;
    ExecStart = "${lib.getExe pkgs.socat} STDIO VSOCK-CONNECT:${toString vm.vsockCid}:${toString vm.orcaPort}";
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
