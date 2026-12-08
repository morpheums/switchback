defmodule SwitchbackWeb.FamilyKeyTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias Switchback.Skills.Skill
  alias SwitchbackWeb.LevelLine

  defp key(attrs) do
    assigns = %{attrs: attrs}

    ~H"""
    <LevelLine.family_key {@attrs} />
    """
    |> rendered_to_string()
    |> LazyHTML.from_fragment()
  end

  defp count(doc, selector), do: doc |> LazyHTML.query(selector) |> Enum.count()

  test "names every skill family in words beside its swatch, which is hidden from readers" do
    doc = key(id: "family-key")

    for kind <- Skill.kinds() do
      assert count(doc, "#family-key [data-family=#{kind}] [aria-hidden=true]") == 1

      assert doc |> LazyHTML.query("#family-key [data-family=#{kind}]") |> LazyHTML.text() =~
               ~r/\w/
    end

    assert count(doc, "#family-key [data-family]") == length(Skill.kinds())
  end

  test "the still-to-learn entry shows only when asked for" do
    assert count(key(id: "family-key"), "#family-key [data-learn]") == 0
    assert count(key(id: "family-key", learn: true), "#family-key [data-learn]") == 1
  end

  test "partway and saved add their entries, each with a hidden swatch" do
    assert count(key(id: "k"), "#k [data-partway], #k [data-saved]") == 0

    doc = key(id: "k", kinds: [:tool], partway: true, saved: true)
    assert count(doc, "#k [data-partway] [aria-hidden=true]") == 1
    assert count(doc, "#k [data-saved] [aria-hidden=true]") == 1
  end

  test "kinds limits the families shown, and here and interchange add their entries" do
    doc = key(id: "route-key", kinds: [:tool, :language])

    assert count(doc, "#route-key [data-family]") == 2
    assert count(doc, "#route-key [data-family=framework]") == 0
    assert count(doc, "#route-key [data-here]") == 0
    assert count(doc, "#route-key [data-interchange]") == 0

    doc = key(id: "route-key", kinds: [:tool], here: true, interchange: true)
    assert count(doc, "#route-key [data-here] [aria-hidden=true]") == 1
    assert count(doc, "#route-key [data-interchange] [aria-hidden=true]") == 1
  end
end
