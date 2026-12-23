---
name: tuna
description: Write, build, and test Tuna programs with the native TCVM SDK. Use for .tuna source, .tpack packages, tuna.manifest dependencies, typing, Tree Calculus proofs in .tpf files, and self-hosted TCVM builds.
---

# Native Tuna and TCVM

Use pure Tuna for compiler, typing, and proof logic. Use the native Linux x86-64 SDK at `$HOME/repomaxx/tuna-native` or the native SDK directory explicitly supplied by the user. Invoke tools by their SDK paths. Never use OCaml, OxCaml, OPAM, Dune, or a host compiler for this workflow. Never look for compiler substitutes on PATH, in caches, in other projects, or in earlier releases.

## Select the SDK

Run these checks in Bash before using the compiler. Keep the same SDK path for subsequent commands.

```bash
set -euo pipefail
sdk="$HOME/repomaxx/tuna-native"
(
  cd "$sdk"
  sha256sum -c SEED.sha256
  cmp seed/tcvm bin/tcvm
)
"$sdk/bin/tuna" verify "$sdk/seed/compiler.tpack"
"$sdk/bin/tuna" verify "$sdk/seed/compiler-package.tpack"
```

If a check fails, report the path and failing check. Resolve the native SDK issue before compiling. The launcher selects its sibling VM, supplies the pinned toolchain and bundled dependencies explicitly, and runs the VM with an empty environment.

Read `$sdk/TUNA_STYLE.md` before editing Tuna. Use it for language syntax and style. Follow the native commands below for builds and tests. Use `match` for branching, `--` for comments, and `export def` with `spec` and `accept` cases for public APIs. Declare `caps []` for pure code.

## Package and build

The launcher supports `pack`, `verify`, `prove`, `check`, `inspect`, `perf`, and `build`. Run this smoke test in a subshell to keep outputs temporary.

```bash
(
  set -euo pipefail
  work=$(mktemp -d)
  trap 'rm -rf "$work"' EXIT
  "$sdk/bin/tuna" pack app/hello "$sdk/examples/hello.tuna" "$work/hello.tpack"
  "$sdk/bin/tuna" verify "$work/hello.tpack"
  "$sdk/bin/tuna" build "$sdk/examples/hello.tuna" "$work/hello"
  [[ $("$work/hello" world) == "hello, world" ]]
)
```

For a project, substitute its source and requested output paths. Build expects an exported `main`. Both pack and build take extra dependency `.tpack` paths after the output. The launcher supplies core packages from `$sdk/libraries/bundles.order`.

Read `tuna.manifest` rows as `name version source comma-separated-deps-or-dash`. Pack local dependencies in order and pass their paths explicitly. The launcher assigns version `0.1.0`. To preserve another version, use the native VM directly with explicit paths for every required core and local dependency.

```bash
env -i "$sdk/bin/tcvm" pack --no-stdlib --toolchain "$sdk/seed" \
  --dep "$sdk/libraries/core_std.tpack" "$name" "$version" "$source" "$output"
```

## Check typing and formal proofs

Run `"$sdk/bin/tuna" check FILE.tuna`, `"$sdk/bin/tuna" check path/to/tuna.manifest`, or `"$sdk/bin/tuna" check DIR` for the native Hindley-Milner source checker. It supports single files and multi-package manifests, full core stdlib signatures, common primitives, lists/records/trees/general `match`, `let?`, forward `spec` references, and large files (> 128 KB).

Run `"$sdk/bin/tuna" prove FILE.tpf` to verify Tree Calculus `.tpf` proof scripts natively via `core/tpf` and `core/proof_kernel` (printing `QED <name>` per theorem and exiting non-zero on failure).

Run `"$sdk/bin/tuna" perf [--strict] [--big-o] FILE.tuna | FILE.tpack | tuna.manifest | DIR` for static intensional performance analysis (source-level `file:line` blowup findings, symbolic Big-O inference, and compiled `.tpack` Merkle DAG anatomy).

Use `core/typing` for programmatic inference and checking, and `core/tpf.verify_tpf` / `core/proof_kernel.check_proof` for programmatic proofs inside `.tuna` programs. Package verification alone establishes no theorem.

## SDK maintenance

Run `"$sdk/test"` for the native build, typing, and proof smoke tests. For a requested full rebuild, run `"$sdk/bootstrap"`. It uses a pinned native VM and two compiled Tuna packages as the seed, checks byte equality across stages, rebuilds the libraries, and runs the tests. Report any fixed-point mismatch.
