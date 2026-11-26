# Loxodrome

Map projection for Elixir: points carried from one coordinate system to another, through the
[`proj4rs`](https://crates.io/crates/proj4rs) crate in a precompiled native library, so there is
no PROJ, GDAL or C toolchain to install.

Nothing is built yet beyond the native library's skeleton; `notes/design-log.md` records the plan.

## Installation

```elixir
def deps do
  [
    {:loxodrome, "~> 0.1.0"}
  ]
end
```

A prebuilt native library is downloaded for your platform. To build it from source instead, set
`LOXODROME_BUILD=1` and add `{:rustler, "~> 0.38.0"}` to your dependencies; a source build needs
Rust 1.91 or later.

## Licence

MIT; see `LICENSE`. The Rust crates compiled into the native library are listed with their
licences in `THIRD_PARTY_NOTICES.md`.
