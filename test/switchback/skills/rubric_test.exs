defmodule Switchback.Skills.RubricTest do
  use ExUnit.Case, async: true

  alias Switchback.Skills.Rubric

  test "level_for_years reads the level from the rubric's year bounds, at each edge" do
    cases = [{0, 1}, {0.9, 1}, {1, 2}, {3.9, 3}, {4, 4}, {7, 5}, {80, 5}]

    assert for({years, _} <- cases, do: {years, Rubric.level_for_years(years)}) == cases
  end
end
