defmodule Loxodrome.Error do
  @moduledoc """
  A coordinate system that could not be read, raised by `Loxodrome.project!/2` and
  `Loxodrome.coordinate_system!/1`; `reason` is the one `Loxodrome.project/2` returns.
  """

  defexception [:reason]

  @typedoc "The error: why a coordinate system could not be read, as `t:Loxodrome.reason/0` says."
  @type t :: %__MODULE__{reason: Loxodrome.reason()}

  @impl Exception
  @spec message(t()) :: String.t()
  def message(%__MODULE__{reason: {kind, definition, detail}}),
    do: "#{inspect(definition)}: #{words(kind)} (#{detail})"

  defp words(:unknown_epsg_code), do: "no coordinate system has this EPSG code"
  defp words(:needs_datum_grid), do: "its datum shift needs a grid file, which is not available"
  defp words(:invalid_definition), do: "not a coordinate system loxodrome can read"
end
