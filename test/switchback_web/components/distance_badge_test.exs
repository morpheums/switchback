defmodule SwitchbackWeb.DistanceBadgeTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias Switchback.Tiers
  alias SwitchbackWeb.DistanceBadge

  defp badge(distance, effect \\ true) do
    assigns = %{distance: distance, effect: effect}

    ~H"""
    <DistanceBadge.badge distance={@distance} effect={@effect} />
    """
    |> rendered_to_string()
    |> LazyHTML.from_fragment()
  end

  defp text(doc, selector), do: doc |> LazyHTML.query(selector) |> LazyHTML.text()
  defp count(doc, selector), do: doc |> LazyHTML.query(selector) |> Enum.count()

  for {distance, word, hours} <- [
        {:close, "Close", "x1.05 hours"},
        {:medium, "Medium", "x1.1 hours"},
        {:far, "Far", "x1.25 hours"}
      ] do
    test "#{distance} names its word and states its hours multiplier" do
      doc = badge(unquote(distance))

      assert count(doc, "[data-distance=#{unquote(distance)}]") == 1
      assert text(doc, "[data-distance] b") == unquote(word)
      assert text(doc, "[data-effect]") =~ unquote(hours)
    end
  end

  test "the stated multiplier is the one the estimate applies" do
    for distance <- [:close, :medium, :far] do
      stated = badge(distance) |> text("[data-effect]")
      assert stated =~ "x#{Tiers.factor(distance)} hours"
    end
  end

  test "the effect can be left out" do
    assert count(badge(:far, false), "[data-effect]") == 0
  end
end
