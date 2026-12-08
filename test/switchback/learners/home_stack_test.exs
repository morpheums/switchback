defmodule Switchback.Learners.HomeStackTest do
  use ExUnit.Case, async: true

  alias Switchback.Learners.HomeStack

  defp row(name, kind, level, years \\ nil),
    do: %{skill: %{name: name, kind: kind}, level: level, years: years}

  test "the stack of the language rated highest, with C# read as C# (.NET)" do
    profile = [
      row("SQL", :language, 5, 16.0),
      row("Python", :language, 3, 2.0),
      row("C#", :language, 5, 14.0),
      row(".NET", :framework, 5, 16.0)
    ]

    assert HomeStack.from_profile(profile) == "C# (.NET)"
  end

  test "a tie on level goes to more years" do
    profile = [row("TypeScript", :language, 4, 3.0), row("Go", :language, 4, 6.0)]
    assert HomeStack.from_profile(profile) == "Go"
  end

  test "nil when no language on the profile is a stack in the tiers table" do
    assert HomeStack.from_profile([row("SQL", :language, 5, 16.0), row("Elixir", :tool, 4)]) ==
             nil

    assert HomeStack.from_profile([]) == nil
  end
end
