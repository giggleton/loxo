# loxo — Design Notes

The design overview, the decision log and an index of milestones. CLAUDE.md says what applies to
every session; the area files under `.claude/rules/` give each area's invariants and the modules'
documentation how it works; this file says **why** — what was decided and what was rejected — and
indexes what shipped when, each commit's message telling its story. It is reference: read an
entry by name, never the whole file. The `docs-sync` skill routes changes here;
`.claude/rules/docs.md` is the shape.

## 1. What we're building

Map projection for Elixir, with nothing to install: points carried between coordinate systems,
named by EPSG code or proj string, through the `proj4rs` crate in a precompiled Rustler NIF. Then,
each as a consumer needs it: the few datum shifts proj4rs lacks, and a polygon's centroid through
the `geo` crate. Giggly, its first consumer, draws maps with it (`coord_sf`'s `crs:`); loxo
never depends on Giggly. The plan it was started from is Giggly's maps plan,
`~/.claude/plans/giggly-maps.md`, part 4.

## 2. Architecture & principles

- The computing is Rust's, through proj4rs and geo; the Elixir side validates, batches and names
  errors. Nothing projects in Elixir.
- The API speaks coordinates, coordinate systems and geometries, never plotting.
- Pure: no config, clock, process or IO in `lib/` (`CorePurity`); the NIF holds no state between
  calls but what its resources own.

## 3. Module map

`Loxo`, the API and root boundary, with its structs `Loxo.CoordinateSystem` and
`Loxo.Error`; `Loxo.Native`, the NIF's stubs, not API. `mix boundary.spec` prints the graph.

## 4. Key design decisions (the "why", so we don't relitigate)

- **Projection goes through a Rust NIF of our own over `proj4rs`, built and shipped as Pica is,
  in a repository of its own that never depends on Giggly (Steve, 2026-11-25, Giggly's maps
  plan).** Measured against R's PROJ 9.8.1: 19 cases over 12 projections, about 11,000 points,
  largest gap 6e-9 m forward, 2e-11 degrees back; a million points in 25 to 330 ms; a binary with
  the EPSG table under 2 MB. *Rejected: projection formulas written in Elixir* (library before
  hand-rolling). *Rejected: the Hex bindings to PROJ or GDAL* (`reproject`, `proj`, `proj_nif`,
  `ex_gdal`), each needing the C library installed and none precompiled. *Rejected: a Rust NIF
  over the real PROJ*, a C++ build and `proj.db` shipped beside it. *Rejected: WebAssembly
  through `wasmex`*, a GenServer and bytes through memory, itself a precompiled NIF. *Rejected:
  d3-geo in an embedded JavaScript engine*, which treats the Earth as a sphere. *Rejected:
  Pythonx with pyproj*, which downloads Python on first use.

- **The name is `loxo`, and it holds projection, EPSG lookup, the datum shift table and the
  centroid, each built when a consumer needs it, behind a seam others could use (Steve,
  2026-11-27: "I want to change the name of Loxodrome to just Loxo", before its first release,
  `loxo` free on Hex; 2026-11-26: "You don't need to build it as a general geometry package, but
  I do think it helps to think about it that way to the extent it helps you define a good
  seam").** So its API speaks coordinates, coordinate systems and geometries, never plotting,
  a core on plain coordinate lists. *Rejected: `loxodrome`*, its first name (2026-11-26),
  shortened before anything was published. *Rejected: `proj4rs` as the name*, which undersells
  the shift table and centroid; *`carto`*, a mapping company's brand. *Rejected: projection and EPSG lookup
  alone*, the shift table and centroid kept in Giggly.

- **Its harness is Pica's, copied from Pica's cut-down copies, and it takes no mutation testing
  (Steve, 2026-11-26: "A", "C").** CLAUDE.md, area rules, the quality gate with `cargo fmt`,
  `clippy -D warnings` and `cargo test`, the commit and waiver gates, four skills, CI with the
  precompiled release build, RELEASE.md. *Rejected: the light shape of gig_typst and
  gig_datasets*, with no hooks, rules or skills. *Rejected: muex over the Elixir side, with
  `cargo-mutants` once Rust logic of our own arrives*, and both from the start.

- **Points go in as a list of `{x, y}` pairs and come back in order, a point that does not
  project `nil` in its place; only a system it cannot read makes the call an error (Steve,
  2026-11-26: "A").** `project(points, from:, to:)`, each system an EPSG code, a proj string or a
  `Loxo.CoordinateSystem` read once by `coordinate_system/1`; `{:ok, points}` or `{:error,
  {kind, definition, detail}}`, `kind` `:unknown_epsg_code`, `:needs_datum_grid` (NAD27's, until
  a shift table) or `:invalid_definition`; `project!/2` and `coordinate_system!/1` raise
  `Loxo.Error`. A caller drawing a map projects whole columns with points past a
  projection's edge, as R gives `NA`. The options are NimbleOptions', the root listing it (Steve
  approved the widening). The EPSG table's crate, `crs-definitions`, is CC0-1.0, which
  `about.toml` now accepts (Steve: "A"). *Rejected: stopping at the first point that does not
  project*, which fails every map reaching past its projection's edge. *Rejected: validating the
  options by hand*, against the convention, to avoid the widening. *Rejected: proj strings only*,
  without the EPSG table.

- **A coordinate system read once says whether it is longitude and latitude, a field of
  `Loxo.CoordinateSystem` filled from proj4rs' `is_latlong()` as it is read (2026-11-26).**
  Giggly draws a map in a geographic system, NAD83's 4269 as WGS 84's 4326, with its graticule in
  degrees and its shape corrected by the cosine of its middle latitude, as sf's `st_is_longlat()`
  decides, so a caller reads the fact where it already holds the system; checked against
  `st_is_longlat()` (`test/support/ground_truth/longitude_latitude.R`). *Rejected: a
  `longitude_latitude?/1` function taking any system*, a second way to read one and a predicate
  that must return an error for a system it cannot read.

## 5. Testing approach

Expected values come from outside tools, never from loxo's own output: PROJ 9.8.1 through
R's sf in Giggly's Docker image `giggly-r:ggplot2-4.0.3-sf`, each generator script with its
Docker command in its header.

## 6. Milestone log

One line per milestone, newest first: the date, the commit's subject as its title (so
`git log --grep` finds it), and the §4 entries it settled. The commit message tells the story.

- 2026-11-26 — Project points between coordinate systems by EPSG code or proj string, through
  proj4rs (`ba137fd`); §4: "Points go in as a list"
- 2026-11-26 — Start Loxodrome: a NIF skeleton built from source, Pica's harness, and the
  decisions so far (`d296007`); §4: every entry but "Points go in as a list"

## 7. Deferred / open questions

Open, before the first feature: the datum policy (a small table of shifts for common datums,
exact inside each one's area, or accept the gap; proj4rs has none, and PROJ picks a grid by area
of use); missing projections (Natural Earth, Winkel Tripel, Eckert, Goode, Bonne: contribute
upstream, write the few, or leave them). Measured with the first feature: British National Grid
sits 3.4 mm from PROJ's (PROJ picks OSGB36's transformation by area of use, proj4rs applies the
EPSG table's one towgs84), a departure the datum policy must settle. CI on macOS, as Pica's.
