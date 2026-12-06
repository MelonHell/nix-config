usage="usage: plasma-preview-shot OUTDIR STEP...
steps (run in order):
  shot NAME    screendump of both screens to OUTDIR/NAME-1.png and NAME-2.png
  run CMD      shell command as melonhell in the graphical session; output is printed
  wait SECONDS pause (the lock screen needs about 25 s to paint under llvmpipe)
SHARED_DIR=<dir> mounts a working tree's desktop/ as /tmp/shared for hot reload."
[[ $# -ge 2 ]] || { echo "$usage" >&2; exit 2; }
out=$(realpath -m "$1")
shift
mkdir -p "$out"

tmp=$(mktemp -d)
export TMPDIR=$tmp USE_TMPDIR=1 NIX_DISK_IMAGE=$tmp/disk.qcow2
export QEMU_OPTS="-qmp unix:$tmp/qmp.sock,server=on,wait=off -serial file:$tmp/serial.log -monitor none"
"$vm" >"$tmp/vm.log" 2>&1 &
pid=$!
cleanup() {
  kill "$pid" 2>/dev/null || true
  wait "$pid" 2>/dev/null || true
  rm -rf -- "$tmp"
}
trap cleanup EXIT

fail() {
  echo "plasma-preview-shot: $1" >&2
  echo "--- vm.log:" >&2
  tail -n 20 "$tmp/vm.log" >&2
  echo "--- serial.log:" >&2
  tail -n 20 "$tmp/serial.log" >&2
  exit 1
}

n=0
guest_run() {
  local id=$tmp/xchg/cmd/$((++n))
  mkdir -p "$tmp/xchg/cmd"
  printf '%s\n' "$1" >"$id.tmp"
  mv "$id.tmp" "$id.sh"
  local deadline=$((SECONDS + ${2:-60}))
  until [[ -e $id.rc ]]; do
    kill -0 "$pid" 2>/dev/null || fail "VM exited"
    ((SECONDS < deadline)) || fail "timeout: $1"
    sleep 0.3
  done
  cat "$id.out"
  return "$(<"$id.rc")"
}

screendump() {
  local head=$1 file=$2 reply
  reply=$(
    printf '%s\n' '{"execute":"qmp_capabilities"}' \
      "{\"execute\":\"screendump\",\"arguments\":{\"filename\":\"$file\",\"device\":\"preview-gpu\",\"head\":$head,\"format\":\"png\"}}" |
      socat -t3 - "UNIX-CONNECT:$tmp/qmp.sock"
  )
  [[ $reply != *'"error"'* ]] || fail "screendump head $head: $reply"
}

deadline=$((SECONDS + 600))
until [[ -e $tmp/xchg/ready ]]; do
  kill -0 "$pid" 2>/dev/null || fail "VM exited before the session started"
  ((SECONDS < deadline)) || fail "session did not start in 10 minutes"
  sleep 1
done
# llvmpipe needs about a minute to bring the Sequoia shell up; it logs this line when done.
guest_run 'until journalctl --user -b --no-pager | grep -q "Configuration Loaded"; do sleep 2; done; sleep 5' 400 >/dev/null

while (($#)); do
  case $1 in
    shot)
      screendump 0 "$out/$2-1.png"
      screendump 1 "$out/$2-2.png"
      echo "$out/$2-1.png $out/$2-2.png"
      ;;
    run) guest_run "$2" || echo "exit status $?" ;;
    wait) sleep "$2" ;;
    *) fail "unknown step: $1" ;;
  esac
  shift 2
done
