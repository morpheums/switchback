defmodule Switchback.Skills.TemplateRankTest do
  use ExUnit.Case, async: true

  alias Switchback.Skills.TemplateRank

  defp role(slug, names), do: %{slug: slug, skills: Enum.map(names, &%{skill: &1, level: 3})}

  defp roles do
    [
      role("backend", ["SQL", "Docker", "Git"]),
      role("frontend", ["HTML", "CSS", "JavaScript"]),
      role("data", ["Python", "SQL"]),
      role("mobile", ["Dart", "Flutter"])
    ]
  end

  test "roles are ordered by how many of their skills are held at level 2 or more" do
    held = %{"HTML" => 3, "CSS" => 3, "JavaScript" => 3, "SQL" => 2}

    assert roles() |> TemplateRank.rank(held) |> Enum.map(& &1.slug) ==
             ~w(frontend backend data mobile)
  end

  test "a skill held at level 1 does not count" do
    held = %{"Dart" => 1, "Flutter" => 1, "SQL" => 2}

    assert TemplateRank.overlap(Enum.at(roles(), 3), held) == 0
    assert TemplateRank.overlap(Enum.at(roles(), 2), held) == 1
  end

  test "ties keep the file order" do
    held = %{"SQL" => 3}

    assert roles() |> TemplateRank.rank(held) |> Enum.map(& &1.slug) ==
             ~w(backend data frontend mobile)
  end

  test "an empty profile keeps the file order" do
    assert roles() |> TemplateRank.rank(%{}) |> Enum.map(& &1.slug) ==
             ~w(backend frontend data mobile)
  end
end
