# Mirrors a working tree's shell into $live and compiles its shaders; prints "shaders" when one changed.
source_dir=$1
live=$2
mkdir -p "$live"

# In-place writes preserve Quickshell's file watches and deliver notifications for edits through virtiofs.
rsync -rt --inplace --modify-window=-1 --delete --prune-empty-dirs --chmod=Du+w,Fu+w \
  --exclude='.*' --exclude='*~' --exclude='*.frag.qsb*' "$source_dir/" "$live/"

shopt -s globstar nullglob
shaders_changed=false
failed=false
for shader in "$live"/**/*.frag; do
  binary="$shader.qsb"
  # The checksum of the compiled source sits next to the binary; a source is tried once per edit.
  checksum=$(sha256sum < "$shader")
  if [[ "$(cat "$binary.sha256" 2>/dev/null)" == "$checksum" ]]; then continue; fi
  echo "$checksum" > "$binary.sha256"
  # Keep the last working binary while the shader is being edited.
  if qsb --qt6 -o "$binary.tmp" "$shader" && [[ -s "$binary.tmp" ]]; then
    mv -- "$binary.tmp" "$binary"
    shaders_changed=true
  else
    rm -f -- "$binary.tmp"
    failed=true
  fi
done
for leftover in "$live"/**/*.frag.qsb*; do
  if [[ ! -f ${leftover%.qsb*} ]]; then
    rm -f -- "$leftover"
    shaders_changed=true
  fi
done
if "$shaders_changed"; then echo shaders; fi
! "$failed"
