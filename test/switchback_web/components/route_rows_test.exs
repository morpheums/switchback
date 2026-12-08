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
        estimate?: false,
        held_source: nil,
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
    assigns =
      Keyword.merge(
        [layout: layout, pinned: nil, show_unused?: false, today: ~D[2026-12-07]],
        opts
      )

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
    assert count(doc, "#time-1 [data-part=saving]") == 1
    assert count(doc, "#time-2 [data-part=saving]") == 0
  end

  test "a row has the mock's four columns and a chevron that opens its detail" do
    doc =
      layout([row(1, "Docker", 1, saves: 5, hours: 3), row(2, "Elixir", 2, [])]) |> render_rows()

    assert count(doc, "#gap-table thead th") == 5
    assert count(doc, "#gap-row-1 > :is(td, th)") == 5
    assert count(doc, "#open-1[aria-controls=gap-detail-1][aria-expanded=false]") == 1
    assert count(doc, "#gap-detail-1[hidden]") == 1

    assert doc |> LazyHTML.query("#time-1 [data-part=saving]") |> LazyHTML.attribute("data-hours") ==
             ["5"]
  end

  test "the total row counts the steps" do
    doc = layout([row(1, "Docker", 1, []), row(2, "Elixir", 2, [])]) |> render_rows()

    assert count(doc, "#route-total[data-steps='2']") == 1
    assert doc |> LazyHTML.query("#route-total th") |> LazyHTML.text() =~ "In all, 2 steps"
  end

  test "Needs first and Remove live in the detail, and an automatic step cannot be removed" do
    doc =
      layout([
        row(1, "One", 1, auto?: true),
        row(2, "Two", 2, needs_first: [Map.put(ref(1, "One"), :number, 1)])
      ])
      |> render_rows()

    assert count(doc, "#gap-detail-2 #needs-first-2") == 1
    assert count(doc, "#gap-detail-2 #remove-2") == 1
    assert count(doc, "#gap-row-2 #remove-2") == 0
    assert count(doc, "#remove-1") == 0
    assert count(doc, "#pin-2 [data-sub=after][data-after=One]") == 1
  end

  test "the Estimate chip shows under the held level and by the helper only when they are estimates" do
    helper =
      Map.merge(ref(9, "Express.js"), %{level: 3, percent: 40, family: "x", estimate?: true})

    doc =
      layout([
        row(1, "Docker", 1, status: :partial, held: 2, estimate?: true, held_source: :github),
        row(2, "Phoenix", 2, helper: helper, saves: 3),
        row(3, "Git", 3, status: :partial, held: 1)
      ])
      |> render_rows()

    assert count(doc, "#have-1 [data-estimate]") == 1
    assert count(doc, "#have-3 [data-estimate]") == 0
    assert count(doc, "#helped-by-2 [data-estimate]") == 1
    assert count(doc, "#helped-by-1 [data-estimate]") == 0
  end

  test "a pinned step with a check opens its detail, and the others stay closed" do
    check = %{
      skill_id: 1,
      question: "q",
      answer: "a",
      reason: "r",
      verdict: :shown,
      updated_at: ~U[2026-12-07 10:00:00Z]
    }

    doc =
      layout([row(1, "One", 1, []), row(2, "Two", 2, [])])
      |> render_rows(pinned: 1, checks: %{1 => check})

    assert count(doc, "#gap-detail-1:not([hidden]) #check-detail-1") == 1
    assert count(doc, "#open-1[aria-expanded=true]") == 1
    assert count(doc, "#gap-detail-2[hidden]") == 1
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
    assert doc |> LazyHTML.query("#route-saves") |> LazyHTML.text() =~ "8\u00A0h"
    assert doc |> LazyHTML.query("#held-skills #held-5") |> LazyHTML.text() =~ "Git"
  end

  test "a route row draws its level line from the held and target levels, in its family" do
    doc =
      layout([row(1, "Docker", 1, held: 2, target: 4), row(2, "Git", 2, held: 0, target: 3)])
      |> render_rows()

    assert count(doc, "#gap-row-1 svg[data-part=meter][data-held='2'][data-target='4']") == 1
    assert count(doc, "#gap-row-2 svg[data-part=meter][data-held='0'][data-target='3']") == 1
    assert count(doc, "#gap-row-1 [data-part=meter] [data-stop='4']") == 1
    assert count(doc, "[data-part=meter] [data-filled]") == 0
  end

  test "a step a known skill shortens is an interchange, and says so to a screen reader" do
    helper = Map.merge(ref(9, "Express.js"), %{level: 3, percent: 40, family: "x"})

    doc =
      layout([row(1, "Phoenix", 1, helper: helper, saves: 3), row(2, "OTP", 2, [])])
      |> render_rows()

    assert count(doc, "#gap-row-1 [data-station][data-interchange]") == 1
    assert count(doc, "#gap-row-2 [data-station][data-interchange]") == 0

    assert doc |> LazyHTML.query("#pin-1 [data-part=name]") |> LazyHTML.text() =~
             "shortened by Express.js"
  end
end
