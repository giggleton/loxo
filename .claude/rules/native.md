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
- **A coordinate system is read once into a resource** (`CoordinateSystem`, holding proj4rs'
  `Proj`), so a caller projecting many batches between the same systems reads each once; reading
  refuses what proj4rs cannot read, by kind: no such EPSG code, a datum shift needing a grid file,
  or anything else in the definition, which depends on how it was named (a proj string naming no
  projection is no unknown code).
- **A point that does not project is `None`, never an error for the batch**: proj4rs' error for
  the point, or a result that is not finite. Degrees cross the NIF where a system is longitude and
  latitude, radians never.
- **A NIF whose cost grows with its input gets a second name on a dirty scheduler**, sharing its
  function, and the Elixir side picks by the input's size: `project/3` past 1,000 points, 4,000
  having taken 0.5 to 1.8 ms.
- **Names are spelled out in Rust as in Elixir** (`longitude`, not `lon`; `position`, not `pos`),
  crate and library names aside.
