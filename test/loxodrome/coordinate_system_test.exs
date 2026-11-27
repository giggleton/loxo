defmodule Loxodrome.CoordinateSystemTest do
  use ExUnit.Case, async: true

  # Golden: test/fixtures/longitude_latitude.exs, written by
  # test/support/ground_truth/longitude_latitude.R from PROJ 9.8.1 through R's sf: each system and
  # whether sf's st_is_longlat() calls it longitude and latitude. It moves with PROJ or with a
  # system added there.
  {systems, _bindings} = Code.eval_file("test/fixtures/longitude_latitude.exs")
  @systems systems

  describe "coordinate_system/1" do
    test "a system read says whether it is longitude and latitude, as PROJ does" do
      misses =
        for {definition, expected} <- @systems,
            {:ok, system} = Loxodrome.coordinate_system(definition),
            system.longitude_latitude != expected,
            do: {definition, system.longitude_latitude}

      assert misses == []
    end
  end
end
