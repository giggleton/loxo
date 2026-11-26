defmodule Loxodrome.ProjectTest do
  use ExUnit.Case, async: true

  alias Loxodrome.{CoordinateSystem, Error}

  # Golden: test/fixtures/project.exs, written by test/support/ground_truth/project.R from PROJ
  # 9.8.1 through R's sf: each case a pair of systems, its points, and PROJ's projections of them,
  # nil where PROJ cannot project one. It moves with PROJ or with a case added there.
  {cases, _bindings} = Code.eval_file("test/fixtures/project.exs")
  @cases cases

  # How far a projection may sit from PROJ's: a millionth of a metre, or of a degree's
  # millionth, well above the nanometres proj4rs was measured at and far below anything drawn.
  @metres 1.0e-6
  @degrees 1.0e-9

  # A departure, the datum shift open in design-log §7: for British National Grid PROJ picks its
  # transformation from OSGB36 by area of use, where proj4rs applies the one towgs84 the EPSG table
  # gives, 3.4 mm apart in London and Edinburgh, 5e-8 degrees back. Held to a centimetre.
  @datum_departures %{british_national_grid: 0.01, british_national_grid_inverse: 1.0e-7}

  describe "project/2" do
    test "each case's points are where PROJ puts them, a point PROJ cannot project nil" do
      misses =
        for %{name: name, from: from, to: to, points: points, projected: expected} <- @cases,
            {:ok, projected} = Loxodrome.project(points, from: from, to: to),
            tolerance =
              Map.get(@datum_departures, name, if(to == 4326, do: @degrees, else: @metres)),
            {point, got, want} <- Enum.zip([points, projected, expected]),
            not close?(got, want, tolerance),
            do: {name, point, got, want}

      assert misses == []
    end

    test "a system read once projects as its code or string does" do
      %{points: points, projected: expected} =
        Enum.find(@cases, fn case -> case.name == :orthographic end)

      from = Loxodrome.coordinate_system!(4326)
      to = Loxodrome.coordinate_system!("+proj=ortho +lon_0=-80")

      assert %CoordinateSystem{definition: "+proj=ortho +lon_0=-80"} = to
      assert {:ok, projected} = Loxodrome.project(points, from: from, to: to)

      assert Enum.zip_with(projected, expected, fn got, want -> close?(got, want, @metres) end) ==
               [true, true]

      assert Loxodrome.project!(points, from: 4326, to: to) == projected
    end

    # Past the length a batch moves to a dirty scheduler at, the projection is the same.
    test "a long batch is projected as a short one is" do
      point = {-79.0, 35.5}
      [short] = Loxodrome.project!([point], from: 4326, to: 3857)

      long =
        point
        |> List.duplicate(1_001)
        |> Loxodrome.project!(from: 4326, to: 3857)

      assert long == List.duplicate(short, 1_001)
    end

    test "a system it cannot read makes the call an error, naming the system" do
      assert {:error, {:unknown_epsg_code, 9999, _detail}} =
               Loxodrome.project([{0, 0}], from: 4326, to: 9999)

      assert {:error, {:unknown_epsg_code, 70_000, _detail}} =
               Loxodrome.project([{0, 0}], from: 70_000, to: 4326)

      assert {:error, {:needs_datum_grid, 4267, _detail}} =
               Loxodrome.project([{0, 0}], from: 4267, to: 4326)

      assert {:error, {:invalid_definition, "+proj=nonsense", _detail}} =
               Loxodrome.coordinate_system("+proj=nonsense")

      error =
        assert_raise Error, fn -> Loxodrome.project!([{0, 0}], from: 4267, to: 4326) end

      assert Exception.message(error) =~
               "4267: its datum shift needs a grid file, which is not available"
    end

    test "points that are not pairs of numbers, and systems of another kind, are refused" do
      assert_raise ArgumentError, ~r/a point is a pair of numbers/, fn ->
        Loxodrome.project([{0, "0"}], from: 4326, to: 3857)
      end

      assert_raise NimbleOptions.ValidationError, ~r/expected an EPSG code/, fn ->
        Loxodrome.project([{0, 0}], from: 0, to: 3857)
      end

      assert_raise NimbleOptions.ValidationError, ~r/required :to option not found/, fn ->
        Loxodrome.project([{0, 0}], from: 4326)
      end
    end
  end

  describe "the guards" do
    test "points that are not a list, options that are not keywords, or a system of no kind raise" do
      not_a_list = untyped({0, 0})
      not_keywords = untyped(%{from: 4326})
      zero = untyped(0)
      an_atom = untyped(:wgs84)

      for call <- [
            fn -> Loxodrome.project(not_a_list, from: 4326, to: 3857) end,
            fn -> Loxodrome.project([{0, 0}], not_keywords) end,
            fn -> Loxodrome.coordinate_system(zero) end,
            fn -> Loxodrome.coordinate_system(an_atom) end
          ] do
        assert_raise FunctionClauseError, call
      end
    end
  end

  # A value with its type erased, so the compiler does not refuse the guard tests' calls.
  @spec untyped(term()) :: term()
  defp untyped(value), do: value

  defp close?(nil, nil, _tolerance), do: true

  defp close?({x_got, y_got}, {x_want, y_want}, tolerance),
    do: abs(x_got - x_want) <= tolerance and abs(y_got - y_want) <= tolerance

  defp close?(_got, _want, _tolerance), do: false
end
