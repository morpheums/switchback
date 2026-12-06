defmodule Switchback.TiersTest do
  use ExUnit.Case, async: true

  alias Switchback.Tiers

  doctest Switchback.Tiers

  test "every tier from the table" do
    assert Tiers.distance("Python", "PHP") == :close
    assert Tiers.distance("Python", "Go") == :medium
    assert Tiers.distance("Python", "Rust") == :far
    assert Tiers.distance("C / C++", "Clojure") == :far
  end

  test "same stack is :same, ignoring case and spacing" do
    assert Tiers.distance("Go", "go ") == :same
  end

  test "a bare language name measures like its table row, as home or as target" do
    assert Tiers.distance("TypeScript", "Elixir") == :far
    assert Tiers.distance("Python", "typescript") == :close
    assert Tiers.distance("C#", "Java") == :close
    assert Tiers.distance_to_stack("JavaScript", "Learn Go") == :medium
    assert Tiers.distance("TypeScript", "TypeScript (Node.js)") == :same
  end

  test "unknown stacks never crash" do
    assert Tiers.distance("Cobol", "Go") == :unknown
    assert Tiers.distance("Go", "Cobol") == :unknown
    assert Tiers.distance(nil, "Go") == :unknown
    assert Tiers.distance("Go", 42) == :unknown
    assert Tiers.factor(:unknown) == 1.0
  end

  test "factors grow with distance" do
    factors = Enum.map([:same, :close, :medium, :far], &Tiers.factor/1)
    assert factors == [1.0, 1.05, 1.1, 1.25]
  end

  test "stacks lists every home stack" do
    assert length(Tiers.stacks()) == 16
  end
end
