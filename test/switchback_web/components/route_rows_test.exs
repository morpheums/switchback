defmodule SwitchbackWeb.RouteRowsTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest

  alias Switchback.Planning.Layout
  alias SwitchbackWeb.RouteRows

  defp ref(id, name), do: %{skill_id: id, name: name, icon: nil, kind: :tool, custom?: false}

  defp row(id, name, number, extra) do
    Map.merge(
      %{
        skill: ref(id, name),
        number: number,
        status: :missing,
        auto?: false,
        held: 0,
        target: 3,
        needs_first: [],
        helper: nil,
        saves: 0,
        hours: 10,
        reason: nil
      },
      Map.new(extra)
    )
  end

  defp layout(rows, extra \\ []) do
    struct!(
      %Layout{
        rows: rows,
        skipped: [],
        unused: [],
        saves: 0,
        hours: Enum.sum_by(rows, & &1.hours)
      },
      extra
    )
  end

  defp render_rows(layout, opts \\ []) do
    assigns = Keyword.merge([layout: layout, pinned: nil, show_unused?: false], opts)

    (&RouteRows.route_rows/1)
    |> render_component(assigns)
    |> LazyHTML.from_fragment()
  end

  defp count(doc, selector), do: doc |> LazyHTML.query(selector) |> Enum.count()

  test "skill names that carry markup are shown as text, never as elements" do
    evil = "<img src=x onerror=alert(1)>"
    helper = Map.merge(ref(9, evil), %{level: 3, percent: 30, family: "#{evil} family"})

    doc =
      layout(
        [
          row(1, evil, 1, helper: helper, saves: 3),
          row(2, "Two", 2, needs_first: [Map.put(ref(1, evil), :number, 1)])
        ],
        skipped: [Map.merge(ref(5, evil), %{level: 3, saves: 4})],
        unused: [Map.merge(ref(6, evil), %{level: 2})],
        saves: 7
      )
      |> render_rows(show_unused?: true)

    assert count(doc, "img") == 0
    assert doc |> LazyHTML.query("#pin-1") |> LazyHTML.text() =~ evil
  end

  test "a part-way step reads as such, and a step nothing helps shows dashes" do
    doc =
      layout([
        row(1, "Docker", 1, status: :partial, held: 2, saves: 5),
        row(2, "Elixir", 2, [])
      ])
      |> render_rows()

    assert doc |> LazyHTML.query("#gap-row-1[data-status=partial]") |> Enum.count() == 1
    assert doc |> LazyHTML.query("#helped-by-1") |> LazyHTML.text() =~ "level 2 already"
    assert doc |> LazyHTML.query("#helped-by-2") |> LazyHTML.text() =~ "Nothing you know"
    assert doc |> LazyHTML.query("#needs-first-2") |> LazyHTML.text() =~ "Nothing"
    assert doc |> LazyHTML.query("#saves-2") |> LazyHTML.text() =~ "No saving"
  end

  test "only one row button is a tab stop: the pinned step, else the first" do
    rows = [row(1, "One", 1, []), row(2, "Two", 2, []), row(3, "Three", 3, [])]

    first = render_rows(layout(rows))
    assert count(first, "[data-row-button][tabindex='0']") == 1
    assert count(first, "#pin-1[tabindex='0']") == 1

    pinned = render_rows(layout(rows), pinned: 3)
    assert count(pinned, "[data-row-button][tabindex='0']") == 1
    assert count(pinned, "#pin-3[tabindex='0'][aria-pressed=true]") == 1
    assert count(pinned, "#gap-row-3[data-active]") == 1
  end

  test "pinning a step marks the steps it needs first" do
    rows = [
      row(1, "One", 1, []),
      row(2, "Two", 2, needs_first: [Map.put(ref(1, "One"), :number, 1)])
    ]

    doc = render_rows(layout(rows), pinned: 2)

    assert count(doc, "#gap-row-1[data-prerequisite]") == 1
    assert count(doc, "#gap-row-2[data-prerequisite]") == 0
  end

  test "the footer carries the totals and the skipped skills" do
    doc =
      layout([row(1, "One", 1, saves: 2, hours: 14)],
        skipped: [Map.merge(ref(5, "Git"), %{level: 3, saves: 6})],
        saves: 8
      )
      |> render_rows()

    assert doc |> LazyHTML.query("#route-hours") |> LazyHTML.text() =~ "14 h"
    assert doc |> LazyHTML.query("#route-saves") |> LazyHTML.text() =~ "−8 h"
    assert doc |> LazyHTML.query("#held-skills #held-5") |> LazyHTML.text() =~ "Git"
  end

  test "a route row's held cells take the colour of the held level" do
    doc =
      layout([row(1, "Docker", 1, held: 2, target: 4), row(2, "Git", 2, held: 4, target: 4)])
      |> render_rows()

    assert count(doc, "[data-part=meter] [data-filled][class*='meter-l2']") == 2
    assert count(doc, "[data-part=meter] [data-filled][class*='meter-l4']") == 4
    assert count(doc, "[data-part=meter] :not([data-filled])[class*='meter-l']") == 0
  end
end
