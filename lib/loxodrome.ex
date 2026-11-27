defmodule Loxodrome do
  @moduledoc """
  Map projection for Elixir: points carried from one coordinate system to another, through the
  `proj4rs` crate in a precompiled native library, so nothing needs installing.

  A coordinate system is named by its EPSG code, such as `4326` for longitude and latitude on the
  WGS 84 datum or `3857` for Web Mercator, or written as a proj string, such as
  `"+proj=ortho +lon_0=-80"`. A point is a pair of numbers in the first system's units, longitude
  before latitude, in degrees, where it is longitude and latitude, and comes back as a pair of
  floats in the second's. A point that does not project, such as one beyond an orthographic
  projection's horizon, comes back as `nil`, and the others are projected all the same.

      iex> {:ok, [{x, y}, beyond]} =
      ...>   Loxodrome.project([{-79.0, 35.5}, {120.0, 35.0}],
      ...>     from: 4326,
      ...>     to: "+proj=ortho +lon_0=-80"
      ...>   )
      iex> {round(x), round(y), beyond}
      {90725, 3683168, nil}

  A system loxodrome cannot read makes the whole call an error: an EPSG code with no system, a
  proj string it cannot read, or a datum shift that needs a grid file, as NAD27's (`4267`) does,
  which loxodrome does not carry.
  """

  # The root boundary. It lists every outside library a sub-boundary does, since a sub-boundary
  # may list only what its parent lists (`.claude/rules/dependencies.md`).
  use Boundary,
    deps:
      [NimbleOptions, {Mix, :compile}, {RustlerPrecompiled, :compile}] ++
        if(Code.ensure_loaded?(Rustler), do: [{Rustler, :compile}], else: []),
    exports: []

  alias Loxodrome.{CoordinateSystem, Error, Native}

  @typedoc "A point: a pair of numbers in a coordinate system's units, longitude first in degrees."
  @type point :: {number(), number()}

  @typedoc "A coordinate system: its EPSG code, a proj string, or one read already."
  @type system :: pos_integer() | String.t() | CoordinateSystem.t()

  @typedoc """
  Why a coordinate system could not be read: `{kind, definition, detail}`, `kind` one of
  `:unknown_epsg_code`, `:needs_datum_grid` and `:invalid_definition`, `definition` the code or
  string given, and `detail` the native library's own words.
  """
  @type reason ::
          {:unknown_epsg_code | :needs_datum_grid | :invalid_definition,
           pos_integer() | String.t(), String.t()}

  @project_options NimbleOptions.new!(
                     from: [
                       type: {:custom, __MODULE__, :validate_system, []},
                       required: true,
                       doc:
                         "The system the points are in: an EPSG code, a proj string, or one read."
                     ],
                     to: [
                       type: {:custom, __MODULE__, :validate_system, []},
                       required: true,
                       doc: "The system to carry them to, given as `from:` is."
                     ]
                   )

  # Points past which a batch is projected on a dirty scheduler: 4,000 points took 0.5 to 1.8 ms
  # (Web Mercator, US Albers, British National Grid, orthographic; 2026-11-26), so a batch of this
  # many stays well inside a millisecond on a normal one (`.claude/rules/native.md`).
  @dirty_points 1_000

  @doc """
  The coordinate system `definition` names, an EPSG code or a proj string, read once, for
  `project/2` to take in its place: `{:ok, system}`, or `{:error, reason}`.

      iex> {:ok, system} = Loxodrome.coordinate_system(3857)
      iex> {system.definition, system.longitude_latitude}
      {3857, false}
      iex> {:error, {kind, 4267, _detail}} = Loxodrome.coordinate_system(4267)
      iex> kind
      :needs_datum_grid
  """
  @spec coordinate_system(pos_integer() | String.t()) ::
          {:ok, CoordinateSystem.t()} | {:error, reason()}
  def coordinate_system(code) when is_integer(code) and code > 0,
    do: read(code, Native.coordinate_system_from_epsg(code))

  def coordinate_system(definition) when is_binary(definition),
    do: read(definition, Native.coordinate_system_from_proj_string(definition))

  @doc "As `coordinate_system/1`, raising `Loxodrome.Error` for a system it cannot read."
  @spec coordinate_system!(pos_integer() | String.t()) :: CoordinateSystem.t()
  def coordinate_system!(definition) do
    case coordinate_system(definition) do
      {:ok, system} -> system
      {:error, reason} -> raise Error, reason: reason
    end
  end

  defp read(definition, {:ok, resource}) do
    {:ok,
     %CoordinateSystem{
       definition: definition,
       longitude_latitude: Native.longitude_latitude(resource),
       resource: resource
     }}
  end

  defp read(definition, {:error, {kind, detail}}), do: {:error, {kind, definition, detail}}

  @doc """
  Each of `points` carried from the system `from:` to the system `to:`, in order: `{:ok,
  projected}`, a point that does not project `nil` in its place, or `{:error, reason}` where a
  system cannot be read.

  ## Options

  #{NimbleOptions.docs(@project_options)}

      iex> {:ok, [{x, y}]} = Loxodrome.project([{0, 0}], from: 4326, to: 3857)
      iex> {x, y}
      {0.0, 0.0}

  Raises `ArgumentError` for points that are not a list of pairs of numbers, and
  `NimbleOptions.ValidationError` for a missing or unknown option or a system that is neither a
  positive integer, a string nor one read.
  """
  @spec project([point()], keyword()) :: {:ok, [{float(), float()} | nil]} | {:error, reason()}
  def project(points, options) when is_list(points) and is_list(options) do
    validated = NimbleOptions.validate!(options, @project_options)
    floats = Enum.map(points, &float_pair/1)

    with {:ok, from} <- system(Keyword.fetch!(validated, :from)),
         {:ok, to} <- system(Keyword.fetch!(validated, :to)) do
      {:ok, projected(from, to, floats)}
    end
  end

  @doc "As `project/2`, returning the projected points and raising `Loxodrome.Error` where it errs."
  @spec project!([point()], keyword()) :: [{float(), float()} | nil]
  def project!(points, options) do
    case project(points, options) do
      {:ok, projected} -> projected
      {:error, reason} -> raise Error, reason: reason
    end
  end

  # A batch on the calling scheduler, or on a dirty one when it is long.
  defp projected(from, to, floats) when length(floats) > @dirty_points,
    do: Native.project_dirty(from.resource, to.resource, floats)

  defp projected(from, to, floats), do: Native.project(from.resource, to.resource, floats)

  defp system(%CoordinateSystem{} = system), do: {:ok, system}
  defp system(definition), do: coordinate_system(definition)

  defp float_pair({x_position, y_position}) when is_number(x_position) and is_number(y_position),
    do: {x_position / 1, y_position / 1}

  defp float_pair(other) do
    raise ArgumentError, "a point is a pair of numbers, {x, y}, got: #{inspect(other)}"
  end

  # A coordinate system as `from:` and `to:` take it, checked by NimbleOptions by name.
  @doc false
  @spec validate_system(term()) :: {:ok, system()} | {:error, String.t()}
  def validate_system(code) when is_integer(code) and code > 0, do: {:ok, code}
  def validate_system(definition) when is_binary(definition), do: {:ok, definition}
  def validate_system(%CoordinateSystem{} = system), do: {:ok, system}

  def validate_system(other) do
    {:error,
     "expected an EPSG code (a positive integer), a proj string or a Loxodrome.CoordinateSystem, " <>
       "got: #{inspect(other)}"}
  end
end
