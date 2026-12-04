source_dir=$1
output_dir=$2
mkdir -p "$output_dir"

# The packaged and live shell use the same module tree. In-place writes preserve
# Quickshell's file watches and deliver notifications for edits through virtiofs.
rsync -rt --inplace --modify-window=-1 --delete --prune-empty-dirs --chmod=Du+w,Fu+w \
  --exclude='.*' --exclude='*~' --exclude='__pycache__/' --exclude='*.py' \
  --exclude='*.frag.qsb' --exclude='*.frag.qsb.tmp' "$source_dir/" "$output_dir/"

shopt -s globstar nullglob
shaders_changed=false
failed=false
for shader in "$output_dir"/**/*.frag; do
  binary="$shader.qsb"
  if [[ -s "$binary" && ! "$shader" -nt "$binary" && ! "$shader" -ot "$binary" ]]; then continue; fi
  # Keep the last working binary while the shader is being edited.
  if qsb --qt6 -o "$binary.tmp" "$shader" && [[ -s "$binary.tmp" ]]; then
    touch -r "$shader" "$binary.tmp"
    mv -- "$binary.tmp" "$binary"
    shaders_changed=true
  else
    rm -f -- "$binary.tmp"
    failed=true
  fi
done
for binary in "$output_dir"/**/*.frag.qsb; do
  if [[ ! -f ${binary%.qsb} ]]; then
    rm -- "$binary"
    shaders_changed=true
  fi
done
if "$shaders_changed"; then echo shaders; fi
! "$failed"
