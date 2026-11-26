---
paths:
  - "lib/loxodrome/native.ex"
  - "native/loxodrome/src/**"
---

# The NIF (`Loxodrome.Native`, `native/loxodrome`)

## Rules

- **Never panic on a caller's input.** No `unwrap`, `expect`, indexing or arithmetic that can
  panic on a point, a coordinate system or anything else passed in; every failure maps to
  `{:error, reason}`.
- **Projection is computed in Rust, through proj4rs, never in Elixir.** The Elixir side wraps,
  validates options, batches points and names errors; no projection formula is written by hand
  (Giggly's maps plan, §4 decision 1).
- **Each stub in `Loxodrome.Native` matches a NIF in `native/loxodrome/src` by name and arity**,
  and raises `:nif_not_loaded` until the library replaces it; the stubs are not API, and the
  public functions over them live in `Loxodrome`.
- **Names are spelled out in Rust as in Elixir** (`longitude`, not `lon`; `position`, not `pos`),
  crate and library names aside.
