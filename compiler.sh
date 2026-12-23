#!/bin/bash
set -euo pipefail
vm=$1 tools=$2 out=$3
mkdir -p "$out"
cp "$tools/toolchain.manifest" "$out/"
env -i "$vm" pack --toolchain "$tools" --no-stdlib core/compiler 0.1.0 packages/core_compiler/compiler.tuna "$out/compiler.tpack" >/dev/null
env -i "$vm" pack --toolchain "$tools" --no-stdlib --dep "$out/compiler.tpack" core/compiler-package 0.1.0 packages/core_compiler/package.tuna "$out/compiler-package.tpack" >/dev/null
for file in compiler.tpack compiler-package.tpack; do cmp "$tools/$file" "$out/$file"; done
