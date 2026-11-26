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
- **Not built yet.** The first feature, projecting points between two systems, is decided in
  design-log §4 before its code.
