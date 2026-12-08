{ username, orcaPort }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  containerUnit = "container@avm2.service";
  namespace = "/run/netns/avm2";
  ip = lib.getExe' pkgs.iproute2 "ip";
  configFile = "${config.users.users.${username}.home}/agent-vm/config.yml";
  runtimeConfig = "/run/avm2-proxy/proxy.json";
  inherit
    (import ../avm/network.nix {
      inherit pkgs;
      vm = null;
    })
    proxyConfig
    ;

  # Keep the executable name used in Happ's per-app exclusions.
  proxyPackage = pkgs.runCommand "avm-sing-box" { } ''
    install -Dm755 ${pkgs.sing-box}/bin/sing-box "$out/bin/avm-sing-box"
  '';
  proxy = "${proxyPackage}/bin/avm-sing-box";

  prepare = pkgs.writeShellApplication {
    name = "avm2-proxy-prepare";
    runtimeInputs = with pkgs; [
      coreutils
      jq
      util-linux
    ];
    text = ''
      umask 077
      local_config=${lib.escapeShellArg configFile}
      if ! runuser -u ${lib.escapeShellArg username} -- ${lib.getExe' pkgs.coreutils "test"} -f "$local_config"; then
        echo 'AVM2: config.yml must be a readable regular file' >&2
        exit 1
      fi
      runuser -u ${lib.escapeShellArg username} -- ${lib.getExe pkgs.yq} . "$local_config" \
        | jq -e -s --slurpfile template ${proxyConfig} --arg netns ${namespace} '
        if length == 1 and (.[0] | type == "object") then .[0]
        else error("config.yml must contain one YAML object") end
        | if (.proxy | type == "array" and length > 0 and all(.[]; type == "string" and (ltrimstr("*.") | length > 0)))
            and (.outbound | type == "object" and .type == "socks")
          then . else error("config.yml must define proxy domains and a SOCKS outbound") end
        | . as $config
        | $template[0]
        | .inbounds[0].netns = $netns
        | .route.rules += [
            { ip_is_private: true, action: "reject" },
            { ip_cidr: ["100.64.0.0/10", "169.254.0.0/16", "224.0.0.0/3", "fe80::/10", "ff00::/8"], action: "reject" },
            { domain_suffix: ["localhost", "local", "home.arpa"], action: "reject" }
          ]
        | [$config.proxy[] | ltrimstr("*.")] as $domains
        | .dns.servers[0] as $doh
        | .outbounds += [$config.outbound + { tag: "proxy" }]
        | .dns.servers += [$doh + { tag: "proxy", detour: "proxy" }]
        | .dns.rules = [{ domain_suffix: $domains, server: "proxy" }]
        | .route.rules += [{ domain_suffix: $domains, outbound: "proxy" }]
      ' >${runtimeConfig}
      ${proxy} check -c ${runtimeConfig}
    '';
  };

  startNamespace = pkgs.writeShellScript "avm2-netns-start" ''
    set -eu
    ${ip} netns add avm2
    trap '${ip} netns delete avm2' EXIT
    # Orca requires a wildcard listener to issue pairing offers. Only the
    # loopback forwarder on the host should be able to reach that port.
    ${ip} netns exec avm2 ${lib.getExe pkgs.nftables} -f - <<'NFT'
    table inet avm2 {
      chain input {
        type filter hook input priority filter; policy accept;
        iifname != "lo" tcp dport ${orcaPort} drop
      }
    }
    NFT
    ${ip} -n avm2 link set lo up
    trap - EXIT
  '';

  setupRoute = pkgs.writeShellScript "avm2-proxy-route" ''
    set -eu
    for _ in {1..100}; do
      if ${ip} -n avm2 -4 route replace default dev tun0 2>/dev/null; then
        exit 0
      fi
      kill -0 "$MAINPID" 2>/dev/null || exit 1
      ${lib.getExe' pkgs.coreutils "sleep"} 0.1
    done
    echo 'AVM2: sing-box did not create tun0' >&2
    exit 1
  '';
in
{
  containers.avm2.networkNamespace = namespace;

  systemd.services.avm2-netns = {
    description = "AVM2 isolated network namespace";
    requiredBy = [ containerUnit ];
    before = [ containerUnit ];
    partOf = [ containerUnit ];
    unitConfig.StopWhenUnneeded = true;
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = startNamespace;
      ExecStop = "${ip} netns delete avm2";
    };
  };

  systemd.services.avm2-proxy = {
    description = "AVM2 outbound proxy";
    wantedBy = [ containerUnit ];
    before = [ containerUnit ];
    partOf = [ containerUnit ];
    bindsTo = [ "avm2-netns.service" ];
    after = [ "avm2-netns.service" ];
    unitConfig = {
      StartLimitIntervalSec = 0;
      StopWhenUnneeded = true;
    };
    serviceConfig = {
      Type = "exec";
      RuntimeDirectory = "avm2-proxy";
      RuntimeDirectoryMode = "0700";
      ExecStartPre = lib.getExe prepare;
      ExecStart = "${proxy} run -c ${runtimeConfig}";
      ExecStartPost = setupRoute;
      Restart = "always";
      RestartSec = "3s";
      TimeoutStartSec = "20s";
    };
  };
}
