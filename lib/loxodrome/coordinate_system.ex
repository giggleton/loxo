defmodule Loxodrome.CoordinateSystem do
  @moduledoc """
  A coordinate system read once, so a caller projecting many batches between the same systems
  reads each only once: `Loxodrome.coordinate_system/1` makes one from an EPSG code or a proj
  string, and `Loxodrome.project/2` takes one wherever it takes a code or a string.

  `definition` is what it was read from. The rest is held by the native library and not readable.
  """

  @enforce_keys [:definition, :resource]
  defstruct @enforce_keys

  @typedoc "A coordinate system: the EPSG code or proj string it was read from, and its reading."
  @type t :: %__MODULE__{definition: pos_integer() | String.t(), resource: reference()}
end
