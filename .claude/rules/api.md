---
paths:
  - "lib/loxodrome.ex"
  - "lib/loxodrome/**"
---

# The public API (`Loxodrome`)

## Rules

- **The API speaks coordinates, coordinate systems and geometries, never plotting** (Steve,
  2026-11-26): nothing in a name, an option or a doc is about panels, scales or drawings, so the
  seam serves any caller, though each piece is built only when a consumer needs it.
- **`project/2` returns `{:ok, points}`, a point that does not project `nil` in its place, and
  `{:error, {kind, definition, detail}}` only for a system it cannot read**; `project!/2` and
  `coordinate_system!/1` raise `Loxodrome.Error` with that reason (design-log §4, "Points go in as
  a list"). Misuse raises: points that are not pairs of numbers `ArgumentError`, options
  NimbleOptions' error.
- **A `Loxodrome.CoordinateSystem` carries whether it is longitude and latitude
  (`longitude_latitude`)**, read from proj4rs' `is_latlong()` when the system is read, checked
  against sf's `st_is_longlat()` (design-log §4, "A coordinate system read once says").
- **A point is `{x, y}`, longitude first, in degrees where its system is longitude and latitude**;
  integers are taken and floats returned. A system is an EPSG code, a proj string, or a
  `Loxodrome.CoordinateSystem` read once, accepted wherever a code or a string is.
