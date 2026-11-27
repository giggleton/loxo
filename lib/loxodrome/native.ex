defmodule Loxodrome.Native do
  @moduledoc false

  # The NIF stubs for the Rust crate in `native/loxodrome`. `RustlerPrecompiled` downloads a prebuilt
  # binary for the platform from the GitHub release named by the version and checks it against
  # `checksum-Elixir.Loxodrome.Native.exs`; it builds from source instead when the version is a `-dev`
  # pre-release or `LOXODROME_BUILD` is `1` or `true`, which needs Rust and the optional `rustler`
  # dependency. Each stub raises until the library is loaded, which replaces it with the NIF.
  #
  # A source build compiles the crate in release mode and copies the library to `priv/native/`,
  # which git ignores. The crate is standalone, with no Cargo workspace, so its `Cargo.lock` sits
  # beside its `Cargo.toml`, where `rustler-precompiled-action` and a source build from Hex expect
  # it.

  # `use RustlerPrecompiled` runs at compile time only: it reads the project's version, picks a
  # binary or builds one with Rustler, and leaves an `@on_load` hook that loads it. Rustler is
  # listed only when it is loaded, the test `RustlerPrecompiled` makes before it builds: a project
  # that downloads the binary has no Rustler, and Boundary warns of a dependency it cannot find.
  use Boundary,
    deps:
      [{Mix, :compile}, {RustlerPrecompiled, :compile}] ++
        if(Code.ensure_loaded?(Rustler), do: [{Rustler, :compile}], else: []),
    exports: []

  version = Mix.Project.config()[:version]

  use RustlerPrecompiled,
    otp_app: :loxodrome,
    crate: "loxodrome",
    base_url: "https://github.com/giggleton/loxodrome/releases/download/v#{version}",
    force_build: System.get_env("LOXODROME_BUILD") in ["1", "true"],
    version: version,
    nif_versions: ["2.15"]

  @doc false
  # The Rust crate's version, so a test can show that the NIF loaded.
  @spec crate_version() :: String.t()
  def crate_version, do: :erlang.nif_error(:nif_not_loaded)

  # A coordinate system read once, as a resource: `{:ok, resource}`, or `{:error, {kind,
  # message}}`, `kind` `:unknown_epsg_code`, `:needs_datum_grid` or `:invalid_definition` and
  # `message` proj4rs' own words.

  @doc false
  # The coordinate system an EPSG code names, from the EPSG table proj4rs carries.
  @spec coordinate_system_from_epsg(non_neg_integer()) ::
          {:ok, reference()} | {:error, {atom(), String.t()}}
  def coordinate_system_from_epsg(_code), do: :erlang.nif_error(:nif_not_loaded)

  @doc false
  # The coordinate system a proj string defines.
  @spec coordinate_system_from_proj_string(String.t()) ::
          {:ok, reference()} | {:error, {atom(), String.t()}}
  def coordinate_system_from_proj_string(_definition), do: :erlang.nif_error(:nif_not_loaded)

  @doc false
  # Whether a coordinate system read once is longitude and latitude, its positions in degrees.
  @spec longitude_latitude(reference()) :: boolean()
  def longitude_latitude(_system), do: :erlang.nif_error(:nif_not_loaded)

  @doc false
  # Each point, a pair of floats, carried from one system to the other, `nil` where it does not
  # project; on the calling scheduler, for short batches.
  @spec project(reference(), reference(), [{float(), float()}]) :: [{float(), float()} | nil]
  def project(_from, _to, _points), do: :erlang.nif_error(:nif_not_loaded)

  @doc false
  # `project/3` on a dirty scheduler, for long batches.
  @spec project_dirty(reference(), reference(), [{float(), float()}]) ::
          [{float(), float()} | nil]
  def project_dirty(_from, _to, _points), do: :erlang.nif_error(:nif_not_loaded)
end
