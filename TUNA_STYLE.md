# Tuna Language Reference & Style Guide (`tcvm`)

Tuna compiles to pure, content-addressed Tree Calculus (`.tpack`) on `tcvm`.
Because language models are not trained on Tuna, every human and agent writing
`.tuna` code **must** follow this guide.

> **CI-Verified:** Every ```` ```tuna ```` block in this document is extracted,
> compiled, and executed by `dune runtest --root .`. If it is in this guide, it
> compiles and passes.

---

## 1. Core Principles

1. **Everything is a first-class tree.** Model structured data as labeled rose
   trees (`<"tag" |>`, `<"tag" | a, b>`).
2. **Clean branching: `match ... with` (with `when` guards & `|` or-patterns), `if ... then ... else ...`, and Lisp-style `cond`.**
   Use `match` for data shapes/tags/literals (with `| 32 | 9 | 13 -> ...` or-patterns), `if c then a else b` for 2-way predicates, and `cond | p1 -> e1 | p2 -> e2 | _ -> e3` for multi-way boolean dispatch (contextual: `cond` only starts a cond-block when followed by `|`, so `cond` remains valid as a variable name).
3. **Flat over nested.** Keep functions small (3–15 lines), limit live bound
   variables to ≤ 4 per function to avoid bracket-abstraction blowup, and
   compose with `|>`.
4. **Use native `PackInt` and `PackBytes`.** Arithmetic (`+`, `-`, `*`, `/`,
   `%`), comparisons (`<`, `<=`, `>`, `>=`), and byte ops (`++`, `prim("bytes.*", ...)`)
   run natively in `tcvm-core` while remaining 100% view-preserving binary trees.

---

## 2. Complete Concrete Syntax

### Comments, Imports, Definitions & Specs
- Line comments start with `--`.
- Package imports use `import "core/std"` (all exported defs) or selective
  `import "core/std" [list_map, bytes_find as find]` (explicit symbols with
  optional `as` alias). Pass dependency bundles to `tcvm pack --dep <dep.tpack>`.
  Imports bind pre-compiled content-addressed trees and pin exact dependency
  SHA-256 hashes in the `.tpack` manifest; capability audits check imported
  functions transitively.
- Top-level bindings use `def` / `def rec`, or `export def` / `export def rec`
  to mark the public API surface (when any `export` is present, unexported helpers
  stay private inside the `.tpack` package).
- First-class TDD specs use `spec <target> "<doc>" status <state> [caps [c1, c2]] accept "<label>" = <bool_expr>`
  (or `accept [cap1, cap2] "<label>" = <bool_expr>` for sandboxed effectful checks).
  When `caps [...]` is declared on a `spec`, `tcvm pack` statically audits the
  compiled `.tpack` tree and rejects any undeclared host primitive.
- Local bindings use `let x = e1 in e2`, `let rec f x = e1 in e2`, or
  early-return `let? x = e1 in e2` (desugars to matching `<"ok" | x> -> e2`
  and passing through any other value, such as `<"err" | ...>`).
- Lambdas use `fn x y -> body`.

### Values & Literals
- Binary trees: `<>` (Leaf), `<a>` (Stem), `<a, b>` (Fork).
- Rose trees: `<"tag" |>` (0 children), `<"tag" | a, b, c>` (N children).
  Note: `<"ok">` is a unary `Stem`, **not** a 0-child rose tree — always write `<"ok" |>`.
- Lists: `[]`, `[1; 2; 3]`, `h :: t`.
- Records: `{ name = "tcvm"; count = 42 }` (desugars to a KV list `[<"name", "tcvm">; <"count", 42>]`) and postfix field access `r.name` (returns `<>` if absent).
- Booleans: `true` (`<<>>`), `false` (`<>`).
- Integers: 64-bit signed (`0`, `42`, `-7`).
- Byte strings: `"hello\n"` (supports `\n`, `\r`, `\t`, `\\`, `\"`, `\xNN`).
- Keywords: `#tree.write`, `#store`, `#sync` — a *name*, not data. A keyword
  lowers to the same canonical tree as its spelling (`#tree.write == "tree.write"`
  is `true`) and works in patterns, so use it wherever the value identifies an
  operation or capability; it makes that intent visible to a reviewer. The packer
  does **not** spell-check keyword literals: what is validated at pack time is a
  `caps [...]` declaration, and those are barewords (`caps [store]`), not keywords.

### Operators (lowest to highest precedence)
1. `|>` (left-associative pipeline)
2. `||` (lazy logical OR)
3. `&&` (lazy logical AND)
4. `==`, `!=`, `<`, `<=`, `>`, `>=`
5. `::` (right-associative list cons)
6. `+`, `-`, `++` (byte concat)
7. `*`, `/`, `%`
8. Unary `not`, unary `-`
9. Function application `f x y` (Note: parenthesize unary stem/fork arguments like `f (<a>)` or `f (<a, b>)`; `<>` and `<"tag" | ...>` need no parens).

### Primitives
Invoke built-in pure or host primitives with `prim("name", arg1, arg2, ...)`.

- `prim("bytes.to_int", s)` parses a trimmed base-10 integer and returns a bare
  `PackInt` (the same canonical int encoding as int literals, safe in
  arithmetic); parse failure returns `true` (a non-int sentinel). Prefer
  `core/std`'s `bytes_to_int` wrapper, which returns `<"some" | n>` on success
  and `<"none" |>` on failure.

---

### Lisp S-Expression Surface

A `.tuna` file is read as S-expressions when its first form after comments or
whitespace begins with `(`; otherwise it is read as the ML surface above. Both
surfaces produce the same syntax tree and package hashes. Comments in Lisp
source use `;` (or `--`) to end of line. Values render as follows:

| Lisp form | ML surface |
| --- | --- |
| `(def name (params...) body)` / `(def rec name (params...) body)` | `def name params... = body` / `def rec ...` |
| `(export def ...)` | `export def ...` |
| `(import "pkg" (sym (other as alias)))` | `import "pkg" [sym, other as alias]` |
| `(spec target "doc" (status implemented) (caps ...) (accept "label" expr))` | `spec ...` |
| `()` / `(leaf)` / `(tree a b)` / `(stem a)` | `<>` / `<>` / `<a, b>` / `<a>` |
| `(rose tag a b)` / `(rose tag)` | `<tag \| a, b>` / `<tag \|>` |
| `(list a b)` / `(cons h t)` / `(record (k v) ...)` / `(field r k)` | `[a; b]` / `h :: t` / `{ k = v; ... }` / `r.k` |
| `(fn (x y) body)` | `fn x y -> body` |
| `(let x v body)` / `(let ((x v) (y w)) body)` | `let x = v in body` / nested `let` |
| `(let-pat pat v body)` / `(let? pat v body)` | pattern-destructuring `let` / `let?` |
| `(match scrut (pat body) (pat when guard body) ...)` | `match scrut with ...` |
| `(if c t e)` / `(cond (g b) ... (else b))` | `if c then t else e` / `cond ...` |
| `(prim "name" a b)` | `prim("name", a, b)` |
| `(+ a b c)`, `(== a b)`, `(not a)` | prefix/n-ary forms of the ML operators |

Patterns use the same constructors as expressions: `(tree a b)`, `(stem a)`,
`(rose tag x)`, `(list x y)`, `(cons h t)`, and `(or p1 p2)`, alongside literal
symbols, `_`, integers, and strings. Function application is ordinary Lisp
application: `(f a b)`.

```tuna
(export def rec sum_positive (xs)
  (match xs
    ((list) 0)
    ((cons h t) when (> h 0) (+ h (sum_positive t)))
    ((cons _ t) (sum_positive t))))

(export def classify (res)
  (match res
    ((rose ok) 200)
    ((rose ok _) 200)
    ((rose err "not_found") 404)
    ((rose err _) 500)
    (_ 400)))
```

## 3. Idiomatic Examples (CI-Tested)

### 3.1 Rose Trees & Pattern Matching

```tuna
def status_code res =
  match res with
  | <"ok" |>       -> 200
  | <"ok" | _>     -> 200
  | <"err" | "not_found"> -> 404
  | <"err" | _>    -> 500
  | _              -> 400

def test_rose_match =
  status_code <"ok" |> == 200
  && status_code <"ok" | "data"> == 200
  && status_code <"err" | "not_found"> == 404
  && status_code <"err" | "boom"> == 500
```

### 3.2 Lists, Recursion & `when` Guards

```tuna
def rec sum_positive xs =
  match xs with
  | []              -> 0
  | h :: t when h > 0 -> h + sum_positive t
  | _ :: t          -> sum_positive t

def rec map_list f xs =
  match xs with
  | []     -> []
  | h :: t -> f h :: map_list f t

def double x = x * 2

def test_lists_and_pipes =
  let res = [ -3; 2; 0; 5; -1; 4 ] |> map_list double |> sum_positive in
  res == 22
```

### 3.3 Lazy `&&`, `||`, and Native `PackBytes`

```tuna
def safe_div a b =
  match b == 0 with
  | true  -> <"err" | "div_by_zero">
  | false -> <"ok" | a / b>

def has_prefix prefix s =
  let plen = prim("bytes.len", prefix) in
  let slen = prim("bytes.len", s) in
  plen <= slen && prim("bytes.eq", prim("bytes.slice", s, 0, plen), prefix)

def test_lazy_and_bytes =
  let ok_lazy = (false && (1 / 0 == 0)) == false in
  let ok_div = safe_div 20 4 == <"ok" | 5> && safe_div 1 0 == <"err" | "div_by_zero"> in
  let ok_bytes = has_prefix "GET " "GET /health HTTP/1.1" && not (has_prefix "POST " "GET /") in
  ok_lazy && ok_div && ok_bytes
```

### 3.4 First-Class TDD Specs (`spec` + `accept`)

```tuna
spec clamp
  "Clamps an integer x into the closed interval [lo, hi]."
  status implemented
  accept "below lo returns lo" = clamp 0 10 (-5) == 0
  accept "above hi returns hi" = clamp 0 10 99 == 10
  accept "inside range returns x" = clamp 0 10 7 == 7

def clamp lo hi x =
  match x < lo with
  | true  -> lo
  | false ->
      (match x > hi with
       | true  -> hi
       | false -> x)
```

### 3.5 Keywords Are Names, Not Data

Use `#name` wherever the value is an *identifier* of an operation or capability
rather than user content. The two forms are interchangeable at runtime — a
keyword lowers to the same canonical tree as its spelling — so a keyword never
changes behaviour. It declares intent, and it reads as a name in both
expressions and patterns.

```tuna
def is_write_cap cap = cap == #tree.write

def cap_name cap =
  match cap with
  | #tree.write -> "write"
  | #tree.read  -> "read"
  | _           -> "other"

def test_keywords_are_names =
  is_write_cap #tree.write
  && not (is_write_cap #tree.read)
  && #tree.write == "tree.write"
  && cap_name #tree.read == "read"
```

A keyword name starts with a lowercase letter and continues with `a-z`, `0-9`,
`_`, `.` or `-`. `#` with no name, or a name starting uppercase, is a parse
error.

**No spell check.** Nothing rejects `#tree.writ` at pack time; a keyword is only
checked for shape. Capability *domains* are the thing validated — a `caps [...]`
declaration must name something the rim or scheduler can dispatch (see
`check_known_caps`).

### 3.6 Early-Return Result Binding (`let?`)

`let? x = e1 in e2` desugars to matching `<"ok" | x> -> e2` and propagating any
non-`ok` result (typically `<"err" | ...>`) unchanged. Combine it with
`option_ok_or` to keep multi-step handlers flat:

```tuna
def parse_positive n =
  match n > 0 with
  | true  -> <"ok" | n>
  | false -> <"err" | "non_positive">

def add_positives a b =
  let? x = parse_positive a in
  let? y = parse_positive b in
  <"ok" | x + y>

def test_let_try =
  add_positives 10 32 == <"ok" | 42>
  && add_positives (-1) 32 == <"err" | "non_positive">
  && add_positives 10 0 == <"err" | "non_positive">
```

### 3.7 Records & Field Access (`{ k = v }` / `r.k`)

Records are first-class KV lists, so they interoperate directly with `kv_get`,
`kv_set`, and `jobj`, while `r.field` provides concise dot-access (returning
`<>` when a field is absent):

```tuna
def test_records =
  let cfg = { host = "127.0.0.1"; port = 8080; meta = { env = "prod" } } in
  cfg.host == "127.0.0.1"
  && cfg.port == 8080
  && cfg.meta.env == "prod"
  && cfg.missing == <>
```

### 3.8 N-ary Forks, `let`/`let?` Pattern Destructuring, and Bitwise Ops

Fork literals and patterns accept 2+ comma-separated elements (`<a, b, c>` right-nests as `<a, <b, c>>`), `let` / `let?` accept full patterns (`let <a, b, c> = ...`, `let h :: t = ...`, `let? <a, b> = ...`), and `PackInt` supports pure 64-bit bitwise/shift ops (`int_band`, `int_bor`, `int_bxor`, `int_bnot`, `int_shl`, `int_shr`, `int_ashr` via `core/std` or `prim("int.*", ...)`):

```tuna
def test_ergonomics_and_bitwise =
  let <a, b, c> = <10, 20, 12> in
  let h :: t = [1; 2; 3] in
  let r =
    let? <x, y> = <"ok" | <a + b, c>> in
    <"ok" | x + y>
  in
  let bits = prim("int.bor", prim("int.band", 240, 170), prim("int.shl", 1, 2)) in
  a + b + c == 42
  && h == 1
  && t == [2; 3]
  && r == <"ok" | 42>
  && bits == 164
  && prim("int.shr", -1, 60) == 15
```

### 3.9 Match Arm Column Binding

A `|` arm bar binds to the innermost open `match` whose **arm column** (the
column of the `|` that opens its first arm) is not to the right of the bar. A
dedented bar therefore closes an inner `match` and binds to the outer one —
exactly the visual structure:

```tuna
def classify a b =
  match a with
  | true -> match b with
            | true  -> 1
            | false -> 2
  | false -> 3

def test_match_arm_columns =
  classify true true == 1
  && classify true false == 2
  && classify false true == 3
  && classify false false == 3
```

Parentheses remain valid as the explicit form (`(match b with | true -> 1 | false -> 2)`),
but are no longer required around an inner `match`. Align arms with spaces only;
a leading-tab arm bar is a parse error. A bar deeper than the innermost arm
column still binds to the innermost `match`, and a bar that does not dedent to
(or past) an enclosing match's arm column binds to the inner match (so
inline-first-arm chains and 1-space-misaligned arms keep their old binding).

---

## 4. Formatting & Hygiene

- **Indentation:** 2 spaces, no tabs.
- **Naming:** `snake_case` for defs, params, and rose-tree tags.
- **Nested `match`:** Align the inner arms at (or right of) the inner `match`
  column and dedent the outer `|` arm to the outer `match` column; the bar
  column decides which `match` an arm belongs to (see 3.9). Parenthesizing the
  inner `match` is optional and remains the explicit form.
- **Recursive functions with invariant parameters:** Wrap a 1-arg `let rec go x = ...`
  inside a non-recursive `def f inv x = ...` so the CBV Z-combinator only closes
  over the changing parameter (up to 18x smaller compiled trees).
- **Single source of truth:** Never edit loose `.tuna` files expecting a running
  image to pick them up automatically. Package changes with `tcvm pack` and
  upgrade explicitly with `tcvm upgrade`.
