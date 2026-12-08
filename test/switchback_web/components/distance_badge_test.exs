defmodule SwitchbackWeb.DistanceBadgeTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias Switchback.Tiers
  alias SwitchbackWeb.DistanceBadge

  defp badge(distance, variant \\ :light) do
    assigns = %{distance: distance, variant: variant}

    ~H"""
    <DistanceBadge.badge distance={@distance} variant={@variant} />
    """
    |> rendered_to_string()
    |> LazyHTML.from_fragment()
  end

  defp text(doc, selector), do: doc |> LazyHTML.query(selector) |> LazyHTML.text()
  defp count(doc, selector), do: doc |> LazyHTML.query(selector) |> Enum.count()

  test "each badge states the hours multiplier the planner applies for its distance" do
    for distance <- [:close, :medium, :far] do
      doc = badge(distance)

      assert count(doc, "[data-distance=#{distance}]") == 1
      assert text(doc, "[data-effect]") =~ "x#{Tiers.factor(distance)} hours"
    end
  end

  test "one pill serves every placement, with the multiplier kept for screen readers" do
    for variant <- [:light, :dark, :tile] do
      doc = badge(:far, variant)

      assert count(doc, "[data-distance=far][data-variant=#{variant}]") == 1
      assert count(doc, "[data-distance] [aria-hidden=true] > span") == 3
      assert count(doc, "[data-effect].sr-only") == 1
    end
  end

  test "the bars light as many segments as the distance is far" do
    for {distance, lit} <- [close: 1, medium: 2, far: 3] do
      assert count(badge(distance), "[data-bar][data-lit]") == lit
    end
  end
end
