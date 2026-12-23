# Tuna

Tuna is a functional language inspired by OCaml and Haskell, built on top of
Barry Jay’s Tree Calculus. It features intensional programming, which allows
for new language features, and it is designed to work well with AI.

## Tree Calculus

Tuna is a pure functional programming language built on Tree Calculus rather
than Lambda Calculus. It is an ML, but it is also secretly a Lisp, and code can
be written in either syntax. We use Triage Calculus, with rules suggested by
Johannes Bader, as the basis for computation.

**Implementation note:** Tuna’s documented source syntax is ML-style. S-expression
syntax is used by `.tpf` proof scripts; it is not currently an alternate syntax
for ordinary Tuna source.

## Compiler

The compiler is self-hosted. Currently, it is only available for Linux. Its
runtime uses a BEAM-style architecture for concurrency. Programs are first
compiled to Trees, and secondarily compiled to x86-64 Assembly code. x86-64 is
currently the only compilation target.

**Implementation note:** The BEAM-style actor scheduler is part of the runtime.
The SDK’s bootstrap starts from pinned seed artifacts and checks successive
native rebuilds for byte equality; this qualifies how the self-hosted compiler
is bootstrapped, rather than whether it is self-hosted.

## The Perfer

Tuna features a perfer — this is like a linter for performance. You can run
`tuna perf` on a file and it will return performance analytics on functions.
It supports Big-O notation. x86 byte code is still intensional, and can be
inspected like a regular tree. You can use it like so:

```sh
./bin/tuna perf examples/hello.tuna
./bin/tuna perf --big-o examples/hello.tuna
./bin/tuna inspect hello.tpack
```

For the bundled greeting example, `tuna perf` reports one definition and
attributes a linear estimate to `bytes_trim`:

```text
$ ./bin/tuna perf examples/hello.tuna
summary defs=1 loc=9/6 ast=28 exports=1 accepts=1 findings=0 high=0 warn=0 big_o=O(1):0,O(logN):0,O(N):1,O(NlogN):0,O(N^2):0,O(N^3+):0,O(2^N):0,O(?):0
  big-o main : O(N)  -- calls O(N) bytes_trim
```

**Implementation note:** `tuna perf` performs static source analysis and
reports symbolic Big-O estimates, along with compiled package DAG metrics. It
does not measure runtime performance. The SDK calls the native output x86-64
machine code; `.tpack` packages retain inspectable Tree Calculus structure.

## Typing

Tuna is gradually typed and uses Hindley–Milner typing. Types are inferred, and
can be enabled on a per-repo basis. As an inherent property of Tree Calculus,
types are simply Tuna functions.

**Implementation note:** The current SDK provides optional Hindley–Milner
source checking with inferred types. It is not a gradual type system or a
mandatory compiler gate. Type representations and inference are implemented in
Tuna; the checker is available with `./bin/tuna check`.

## Inspectability

Tuna functions can be paused, branched, and altered, delivering concurrent
results. This is useful for debugging and inspectability. Please see the
following examples.

**Implementation note:** The runtime includes actors and fuel-sliced VM
execution. The current README does not yet show a user-facing example of
pausing, branching, and altering a function, so this section would benefit
from one.

## Proofs

Tuna has a proof engine built in. Statements about the compiler and memory
management are formally provable. Proofs are just Tuna functions.

**Implementation note:** The SDK includes a native proof engine and a Tuna
proof kernel, with bundled examples proving Tree Calculus laws. Compiler
correctness and memory-management proofs are not included in the current
examples. Proof scripts use `.tpf` syntax and are checked into proof objects
by the kernel.

## Memory

Memory can be managed directly by Tuna, or garbage collected or anything in
between. Memory management strategies can be hot swapped during execution. See
examples:

**Implementation note:** The VM has allocation and garbage-collection modes,
but these are currently runtime internals; I couldn’t find a user-facing API
for directly managing memory or hot-swapping strategies. The README also lists
general ownership analysis as open work.

## First Class Trees

Tuna values and compiled programs can be represented and inspected as trees.
Tree forms include binary trees and tagged rose trees, and Tuna supports
pattern matching over them. See [TUNA_STYLE.md](TUNA_STYLE.md) for examples.

## Getting started

The native SDK includes the Tuna compiler, `tcvm`, core libraries, and tools
for building, packaging, checking, proving, inspecting, and analyzing Tuna
programs. It currently targets Linux x86-64. Keep the directory together and
invoke the bundled launcher, which requires Bash and GNU coreutils.

```sh
./bin/tuna build examples/hello.tuna ./hello
./hello world
./bin/tuna pack app/hello examples/hello.tuna hello.tpack
./bin/tuna verify hello.tpack
./bin/tuna prove examples/core_laws.tpf
./bin/tuna check examples/hello.tuna
./bin/tuna inspect hello.tpack
./bin/tuna perf examples/hello.tuna
./test
```

The entry point for a build is `main`, and the output executable runs
independently. Pass additional dependency `.tpack` files after the output path
when building or packing projects. Installed Tuna commands may use a different
compiler.

## Manual

## Local byte slices in AOT builds

`./bin/tuna build --aot source.tuna ./program` can compare a temporary
slice directly with a literal. For example, `bytes_slice grid pos 5 == "10101"`
reads the five bytes from the original grid. It needs neither a new slice
descriptor nor a heap copy of the literal. The grid may be shared.

This rule applies to a variable sliced by `core/std.bytes_slice` (including
aliases) or `prim("bytes.slice", ...)`, immediately followed by `==` or `!=`
with a nonempty string literal. The requested width must be a numeric
literal equal to the string length. Returning the slice, binding it for later
use, or passing a dynamic width keeps the ordinary allocation path.

The native comparison clamps negative starts to zero. For width `w > 0`
and base length `n`, a start above `n - w` produces a shorter slice and
therefore cannot match. Checking this before computing an address also
avoids overflow for very large offsets. No pointer into the byte arena
survives the comparison. Regression tests cover this specific rule.
General ownership analysis and machine-checked proofs remain open work.

Run `./test-aot-slices` to check the emitted calls and compare the native
results with the VM. The AOT package and parser are part of `native.manifest`
and rebuilt by `./bootstrap`.

## Verify formal proofs

```bash
./bin/tuna prove examples/core_laws.tpf
```

Runs `core/tpf.verify_tpf` and `core/proof_kernel` natively (zero OCaml/Rocq), printing `QED <theorem>` for each proved theorem and failing with exit code 1 and the failing theorem/diagnostic on rejection.

## Check a source file or project

```bash
./bin/tuna check examples/hello.tuna
./bin/tuna check path/to/tuna.manifest
./bin/tuna check path/to/repo_dir
```

The native Hindley-Milner checker prints inferred types by definition and reports type errors with file/package and definition context. It supports single `.tuna` files, `tuna.manifest` package graphs, and package directories, including lists, `::`, records and `.field` access, binary/rose trees, general `match` with `when` guards and §3.9 arm columns, `let` destructuring, `let?`, forward `spec` references, `core/*` stdlib imports, common primitives, and large files (> 128 KB). Built helper binaries are cached under `bin/.cache/`.

## Static intensional performance analysis (`tuna perf`)

```bash
./bin/tuna perf examples/hello.tuna
./bin/tuna perf --big-o examples/hello.tuna
./bin/tuna perf hello.tpack
./bin/tuna perf --strict path/to/repo_dir
```

Runs `core/perf` natively (zero OCaml) to diagnose source-level blowup anti-patterns with exact `file:line` (`EQ-PYRAMID`, `MATCH-PYRAMID`, `QUAD-APPEND`, `QUAD-CONCAT`, `WIDE-RECORD`, `HOT-KV-LOOP`, `GUARD-SPINE`, `GIANT-LITERAL`, `S-COMB-ARITY`, `BIG-O`), symbolic Big-O complexity classes (`O(1)`, `O(log N)`, `O(N)`, `O(N log N)`, `O(N^2)`, `O(N^3+)`, `O(2^N)`, `O(?)`), and compiled `.tpack` Merkle DAG metrics (DAG mass, expanded tree duplication ratio, depth, S-combinator %, triage counts). Pass `--big-o` to print per-definition complexity attributions, and `--strict` to exit non-zero on `HIGH` findings or compiled blowups.

### Find potential allocations and repeated copying

```sh
./bin/tuna perf --memory examples/hello.tuna
./bin/tuna perf --memory --strict path/to/package
./bin/tuna perf --memory --big-o path/to/tuna.manifest
```

`--memory` reports static sites in parsed definition bodies. Each source
has a header, a row for each definition with tracked operations, and a
summary. A site in a loop counts once regardless of the number of iterations.
Patterns, comments and acceptance specs are excluded. The parser expands
alternative patterns into separate arms, so shared arm bodies can count
more than once. The report does not measure runtime allocations, retained
bytes, GC activity, stack lifetime or unique ownership.

| Column | What one site represents |
| --- | --- |
| `candidate` | A slice expression matching the direct AOT comparison rule above. The enclosing function must also qualify for AOT compilation. |
| `slice` | Another full call to `bytes_slice` or `prim("bytes.slice", ...)`. A slice can share its backing store. |
| `concat` | Byte concatenation with `++` or `prim("bytes.concat", ...)`. |
| `append` | A full `list_append` call. Its first list can be copied. |
| `update` | A full `kv_set` call that can rebuild part of a record. |
| `list` | A cons expression or nonempty list literal. |
| `record` | A nonempty record literal. |
| `tree` | A stem, fork or tagged tree expression. |
| `growth` | A subset of concat and append sites that feed a parameter back into its own position in a recursive call. |

For example, `go rest (acc ++ chunk)` can recopy all prior chunks on
each iteration. `[HIGH COPY-GROWTH]` flags this shape for review. Check
whether the accumulator grows with the input. Benchmark collecting chunks
in reverse and joining once, or consing list items and reversing once.
Bounded loops and doubling algorithms can be efficient despite this flag.

The pass follows `core/std` imports and aliases. It recognizes direct
calls, including local recursion, and does not trace through wrappers or
temporary variables. Untracked operations can still allocate. Use
`--strict` to fail on `COPY-GROWTH`. Adding `--big-o` also runs the
ordinary source analyzer and includes its high findings in strict mode.
Memory analysis skips bundled artifacts in directories and requires
source when invoked on a single input.

## Rebuild

Run ./bootstrap to reproduce this release from the pinned seed and packages/ sources. It takes several minutes. The script checks both compiler bundles for byte equality, builds the VM graph, emits two successive native executables, compares them to the seed, recompiles both compilers, rebuilds libraries and runs ./test. It stops on differences. Changing the compiler or VM requires reviewing and updating the seed separately.

The initial trusted inputs came from the existing native SDK executable and two compiled Tuna packages. Their earlier production history includes a host bootstrap. This is a seeded self-hosting build. Byte equality verifies reproducibility within that trust boundary. The release includes no host compiler. SEED.sha256 detects changes to the seed files relative to this copy.

See TUNA_STYLE.md for language syntax and LICENSE for distribution terms.

## Verify acceptance cases

Run `./bin/tcvm verify FILE.tpack` to check a bundle. The verifier reports each
case by name on stderr and continues after a failed case. Reports distinguish
assertion failures, fuel exhaustion, VM traps, stack overflow, and cases
skipped because they require host capabilities. A successful run keeps the
`ok NAME VERSION ROOT` summary on stdout.

The default budget is 50 million VM steps per case. Set `TCVM_VERIFY_FUEL` to
a positive integer when invoking `./bin/tcvm` directly to change the budget.
When a larger source package needs more compilation steps, set
`TCVM_SELFHOST_FUEL` for `./bin/tuna pack` or `./bin/tcvm pack`.
