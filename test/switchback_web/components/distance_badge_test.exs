defmodule SwitchbackWeb.DistanceBadgeTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias Switchback.Tiers
  alias SwitchbackWeb.DistanceBadge

  defp badge(distance) do
    assigns = %{distance: distance}

    ~H"""
    <DistanceBadge.badge distance={@distance} />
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
end
