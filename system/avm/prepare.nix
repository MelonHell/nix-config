{
  lib,
  pkgs,
  username,
  vm,
  network,
}:
let
  runAsUser = "runuser -u ${lib.escapeShellArg username} --";
  bindShare = "${lib.getExe pkgs.python3} ${./bind-share.py} ${lib.escapeShellArg username}";
in
{
  start = pkgs.writeShellApplication {
    name = "avm-prepare";
    runtimeInputs = with pkgs; [
      acl
      coreutils
      jq
      openssh
      util-linux
      yq
    ];
    text = ''
      umask 077
      config=$(mktemp /run/avm/config.XXXXXX)
      trap 'rm -f -- "$config"' EXIT

      local_config=${lib.escapeShellArg vm.configFile}
      if ${runAsUser} test -f "$local_config"; then
        ${runAsUser} cat -- "$local_config"
      else
        printf '{}\n'
      fi | yq . | jq -e -s '
        def abs: type == "string" and startswith("/") and (test("[\u0000-\u001f\\\\]") | not);
        if length == 1 and (.[0] | type == "object") then .[0]
        else error("config.yml должен содержать один YAML-объект") end
        |
        .mounts |= (. // [] | if type == "array" then . else [.] end | map(
          if type == "string" then
            split(":") as $p
            | if ($p | length) <= 3 and ($p[2] // "rw" | IN("ro", "rw"))
              then { host: $p[0], guest: $p[1], readOnly: ($p[2] == "ro") }
              else error("некорректный mount: \(.)") end
          else . end))
        | .proxy //= []
        | .network.mode //= "isolated"
        | if all(.mounts[]; (.host | abs) and (.guest | abs) and (.readOnly == null or (.readOnly | type) == "boolean"))
            and (.proxy | type == "array" and all(.[]; type == "string" and (ltrimstr("*.") | length > 0)))
            and ((.proxy | length) == 0 or (.outbound | type == "object"))
            and (.network | type == "object")
            and (.network.mode | IN("isolated", "lan"))
            and (.network.mode != "lan" or
              (.network.interface | type == "string" and test("^[a-zA-Z0-9_.-]{1,15}$")))
          then . else error("некорректный config.yml") end
      ' >"$config"

      sync_mounts() (
        local -A want=()
        local -a added=()
        local host read_only guest name target mode
        local manifest
        manifest=$(mktemp ${vm.hostDir}/mounts.XXXXXX)
        # shellcheck disable=SC2329
        rollback() {
          local target
          rm -f -- "$manifest"
          for target in "''${added[@]}"; do
            if mountpoint -q -- "$target"; then umount -l -- "$target"; fi
            if [[ -d $target ]]; then rmdir -- "$target"; else rm -f -- "$target"; fi
          done
        }
        trap rollback EXIT

        while IFS=$'\t' read -r host read_only guest; do
          name=$(printf '%s' "$host" | sha256sum)
          name=''${name%% *}
          mode=rw
          if [[ $read_only == true ]]; then
            name+=:ro
            mode=ro
          fi
          printf '%s\t%s\n' "$name" "$guest"
          [[ -z ''${want[$name]:-} ]] || continue
          want[$name]=1
          target=${vm.sharesDir}/$name
          ! mountpoint -q -- "$target" || continue
          added+=("$target")
          ${bindShare} "$host" "$target" "$mode"
        done < <(jq -r '.mounts[] | [.host, .readOnly // false, .guest] | @tsv' "$config") >"$manifest"

        chmod 644 "$manifest"
        mv -T -- "$manifest" ${vm.hostDir}/mounts.tsv
        trap - EXIT

        shopt -s nullglob
        for target in ${vm.sharesDir}/*; do
          [[ -z ''${want[''${target##*/}]:-} ]] || continue
          if mountpoint -q -- "$target"; then umount -l -- "$target"; fi
          if [[ -d $target ]]; then rmdir -- "$target"; else rm -- "$target"; fi
        done
      )

      if [[ ''${1:-} == mounts ]]; then
        sync_mounts
        exit
      fi

      ssh_key=${lib.escapeShellArg vm.sshKey}
      disks=${lib.escapeShellArg "${vm.stateDir}/disks"}
      ${runAsUser} install -d -m 700 -- "$(dirname "$ssh_key")" "$disks"
      if ! ${runAsUser} test -f "$ssh_key"; then
        ${runAsUser} ssh-keygen -q -t ed25519 -N "" -C avm -f "$ssh_key"
      fi
      ${runAsUser} setfacl -m u:microvm:rwx -- "$disks"

      install -d -m 755 ${vm.hostDir} ${vm.sharesDir} ${vm.disksDir}
      ${bindShare} "$disks" ${vm.disksDir} rw
      ${runAsUser} cat -- "$ssh_key.pub" >${vm.hostDir}/authorized_keys
      chmod 644 ${vm.hostDir}/authorized_keys

      sync_mounts
      jq '.network' "$config" >/run/avm/network.json

      jq --slurpfile p "$config" '
        if ($p[0].proxy | length) > 0 then
          [$p[0].proxy[] | ltrimstr("*.")] as $domains
          | .dns.servers[0] as $doh
          | .outbounds += [$p[0].outbound + { tag: "proxy" }]
          | .dns.servers += [$doh + { tag: "proxy", detour: "proxy" }]
          | .dns.rules = [{ domain_suffix: $domains, server: "proxy" }]
          | .route.rules += [{ domain_suffix: $domains, outbound: "proxy" }]
        else . end
      ' ${network.proxyConfig} >/run/avm/proxy.json
    '';
  };

  cleanup = pkgs.writeShellScript "avm-cleanup" ''
    set -euo pipefail
    shopt -s nullglob
    for target in ${vm.sharesDir}/* ${vm.disksDir}; do
      if ${lib.getExe' pkgs.util-linux "mountpoint"} -q -- "$target"; then
        ${lib.getExe' pkgs.util-linux "umount"} -- "$target"
      fi
    done
    ${lib.getExe' pkgs.coreutils "rm"} -rf --one-file-system /run/avm
  '';
}
