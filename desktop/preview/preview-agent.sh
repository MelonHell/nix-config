# Executes /tmp/xchg/cmd/N.sh in this session; writes N.out and, last, N.rc.
dir=/tmp/xchg/cmd
mkdir -p "$dir"
touch /tmp/xchg/ready
while true; do
  for script in "$dir"/*.sh; do
    [[ -e $script ]] || continue
    id=${script%.sh}
    rc=0
    bash "$script" >"$id.out" 2>&1 || rc=$?
    rm "$script"
    echo "$rc" >"$id.rc.tmp"
    mv "$id.rc.tmp" "$id.rc"
  done
  # virtiofs gives the guest no inotify events for host-side changes.
  sleep 0.3
done
