{ inputs, pkgs }:
let
  username = "melonhell";
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  unused = pkgs.emptyDirectory;
  payload = "AVM2 guest Nix builder\n";
  fixture = pkgs.writeTextDir "payload" payload;
in
pkgs.testers.runNixOSTest {
  name = "avm2";

  nodes.machine =
    { lib, ... }:
    {
      imports = [ (import ./default.nix { inherit username; }) ];
      _module.args.inputs = inputs // {
        codex-agents.packages.${pkgs.stdenv.hostPlatform.system}.codex = unused;
        llm-agents.packages.${pkgs.stdenv.hostPlatform.system} =
          lib.genAttrs [
            "claude-code"
            "openspec"
            "openspecui"
            "opencode"
            "omp"
          ] (_: unused)
          // {
            inherit (agents) antigravity-cli orca;
            pi.override = _: unused;
          };
      };
      users.users.${username} = {
        isNormalUser = true;
        uid = 1000;
        group = "users";
      };
      users.groups.render.gid = 303;
      security.polkit.enable = true;
      systemd.tmpfiles.rules = [ "L /dev/dri/by-path/pci-0000:12:00.0-render - - - - /dev/null" ];
      containers.avm2 = {
        config = {
          hardware.graphics.enable = lib.mkForce false;
          nixpkgs.overlays = [ (_: _: { blender = unused; }) ];
          environment.systemPackages = [
            pkgs.curl
            pkgs.hello
            pkgs.iproute2
          ];
          environment.etc."avm2-test-fetch.nix".text = ''
            derivation {
              name = "avm2-test-fetch";
              system = builtins.currentSystem;
              builder = builtins.storePath "${pkgs.bash}" + "/bin/bash";
              args = [ "-c" "exec ${pkgs.curl}/bin/curl -fsS http://127.0.0.1:6789/payload -o \"$out\"" ];
              curl = builtins.storePath "${pkgs.curl}";
              outputHash = "${builtins.hashString "sha256" payload}";
              outputHashAlgo = "sha256";
              outputHashMode = "flat";
            }
          '';
          systemd.services.avm2-test-http = {
            wantedBy = [ "multi-user.target" ];
            serviceConfig.ExecStart = "${pkgs.python3}/bin/python3 -m http.server --bind 127.0.0.1 --directory ${fixture} 6789";
          };
        };
      };
      virtualisation = {
        diskSize = 10000;
        memorySize = 2048;
        useNixStoreImage = true;
        writableStore = true;
      };
      environment.systemPackages = [
        agents.orca
        pkgs.curl
      ];
    };

  testScript = ''
    from datetime import timedelta

    start_all()
    machine.wait_for_unit("multi-user.target")
    machine.succeed("""runuser -u melonhell -- sh -c '
      mkdir -p ~/agent-vm ~/project
      echo host > ~/project/from-host
      cat > ~/agent-vm/config.yml <<EOF
    proxy:
      - example.org
    outbound:
      type: socks
      server: 127.0.0.1
      server_port: 1080
    EOF
    '""")

    def avm2(command):
        return f"runuser -u melonhell -- avm2 {command}"

    with subtest("CLI starts avm2 and preserves arguments, working directory and exit code"):
        machine.succeed(avm2("start"))
        machine.succeed(avm2("status"))
        assert machine.succeed(avm2("printf '%s\\n' 'two words' '$literal'")).splitlines() == ["two words", "$literal"]
        status, _ = machine.execute(avm2("sh -c 'exit 42'"))
        assert status == 42, status
        assert machine.succeed(avm2("id -u")).strip() == "1000"
        assert "render" in machine.succeed(avm2("id -Gn")).split()
        machine.succeed("runuser -u melonhell -- ${pkgs.util-linux}/bin/script -qefc 'avm2 tty' /dev/null | grep -q '^/dev/pts/'")
        machine.succeed("cd /home/melonhell/project; " + avm2("""sh -c 'test "$PWD" = /home/melonhell/project'"""))
        machine.succeed(avm2("""sh -c 'test "$LANG" = en_US.UTF-8 && test "$(date +%Z)" = UTC'"""))
        machine.succeed(avm2("agy --version"))

    with subtest("The guest can open the device behind the host PCI symlink"):
        assert machine.succeed(avm2("stat -Lc %t:%T /dev/dri/renderD128")).strip() == "1:3"
        machine.succeed(avm2("sh -ec ': < /dev/dri/renderD128; : > /dev/dri/renderD128'"))

    with subtest("Home is shared and Nix downloads and metadata use the guest store"):
        machine.succeed(avm2("sh -c 'grep -qx host ~/project/from-host && echo guest > ~/project/from-guest'"))
        machine.succeed("grep -qx guest /home/melonhell/project/from-guest")
        machine.succeed(avm2("""sh -c 'test "$NIX_REMOTE" = daemon'"""))
        machine.succeed(avm2("nix shell --offline nixpkgs#hello --command hello"))
        guest_path = machine.succeed(avm2("nix store add-file /home/melonhell/project/from-guest")).strip()
        machine.succeed(avm2(f"nix path-info {guest_path}"))
        machine.fail(f"nix-store --check-validity {guest_path}")
        machine.fail(f"test -e {guest_path}")
        machine.wait_until_succeeds(avm2("curl -fsS http://127.0.0.1:6789/payload"), timeout=timedelta(seconds=30))
        downloaded_path = machine.succeed(avm2("nix build --offline --impure --no-link --print-out-paths --file /etc/avm2-test-fetch.nix")).strip()
        machine.succeed(avm2(f"cat {downloaded_path}") + " | grep -qx 'AVM2 guest Nix builder'")
        machine.fail(f"nix-store --check-validity {downloaded_path}")

    with subtest("A host Orca client pairs and reaches the guest through the forwarded port"):
        machine.wait_until_succeeds("curl -fsS -o /dev/null http://127.0.0.1:16769/", timeout=timedelta(seconds=60))
        machine.succeed(avm2("""sh -ec 'pid=$(${pkgs.systemd}/bin/systemctl show -P MainPID orca.service)
          grep -zqx ORCA_INSTANCE_ID=avm2 /proc/$pid/environ
          grep -zqx LANG=en_US.UTF-8 /proc/$pid/environ'"""))
        machine.succeed(avm2("pair") + " >/dev/null 2>&1")
        orca_status = "runuser -u melonhell -- orca status --environment avm2 --json >/dev/null 2>&1"
        machine.succeed(orca_status)

    with subtest("Stopping the proxy leaves no direct egress"):
        machine.succeed(avm2("ip -4 route show default") + " | grep -q 'dev tun0'")
        machine.succeed("systemctl stop avm2-proxy.service")
        machine.fail(avm2("ip -4 route get 1.1.1.1"))
        machine.fail(avm2("curl --connect-timeout 2 http://1.1.1.1/"))
        machine.succeed("curl -fsS -o /dev/null http://127.0.0.1:16769/")

    with subtest("Restart restores networking and retains the private store; stop closes Orca"):
        machine.succeed(avm2("restart"))
        machine.succeed(avm2(f"nix path-info {guest_path}"))
        machine.succeed(avm2("ip -4 route show default") + " | grep -q 'dev tun0'")
        machine.wait_until_succeeds(orca_status, timeout=timedelta(seconds=60))
        machine.succeed(avm2("stop"))
        machine.fail("systemctl is-active --quiet container@avm2.service")
        machine.fail("curl --connect-timeout 2 http://127.0.0.1:16769/")

  '';
}
