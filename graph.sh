#!/bin/bash
set -euo pipefail
vm=$1 tools=$2 out=$3
mkdir -p "$out"
while read -r name version source deps; do
  [[ $name == core/* ]] || continue
  echo "Packing $name"
  args=()
  if [[ $deps != - ]]; then
    for dep in ${deps//,/ }; do args+=(--dep "$out/${dep//\//_}.tpack"); done
  fi
  env -i TCVM_SELFHOST_FUEL=100000000000 "$vm" pack --toolchain "$tools" --no-stdlib "${args[@]}" "$name" "$version" "$source" "$out/${name//\//_}.tpack" >/dev/null
done < "$4"
