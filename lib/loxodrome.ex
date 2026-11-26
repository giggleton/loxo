defmodule Loxodrome do
  @moduledoc """
  Map projection for Elixir: points carried from one coordinate system to another, through the
  `proj4rs` crate in a precompiled native library, so nothing needs installing.

  A coordinate system is named by its EPSG code, such as `4326` for longitude and latitude on the
  WGS 84 datum or `3857` for Web Mercator, or written as a proj string. A point is a pair of
  numbers in the first system's units, and comes back as a pair in the second's.

  The API is not built yet; `notes/design-log.md` records the plan.
  """

  # The root boundary. It lists every outside library a sub-boundary does, since a sub-boundary
  # may list only what its parent lists (`.claude/rules/dependencies.md`).
  use Boundary,
    deps: [{Mix, :compile}, {Rustler, :compile}, {RustlerPrecompiled, :compile}],
    exports: []
end
