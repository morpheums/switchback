defmodule SwitchbackWeb.ScheduleChartTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest

  alias Switchback.Planning.{Estimate, Schedule, Step}
  alias SwitchbackWeb.ScheduleChart

  @monday ~D[2026-12-07]
  @saturday ~D[2026-12-12]

  defp estimate(total, credit, base \\ nil) do
    %Estimate{
      base: base || total,
      distance: :same,
      distance_addition: 0,
      credit: credit,
      logged: 0,
      total: total,
      reason: ""
    }
  end

  defp row(id, name, number, hours, extra \\ []) do
    step = %Step{
      skill_id: id,
      skill_name: name,
      position: number,
      held_level: 0,
      target_level: 3,
      reason: "r"
    }

    %{
      id: id,
      number: number,
      step: step,
      hours: hours,
      skill: %{skill_id: id, name: name, icon: nil, kind: :tool, custom?: false},
      status: :missing,
      estimate: estimate(hours, nil)
    }
    |> Map.merge(Map.new(extra))
  end

  defp chart(rows, opts \\ []) do
    today = Keyword.get(opts, :today, @monday)
    minutes = Keyword.get(opts, :minutes, 20)

    schedule =
      Schedule.build(Enum.map(rows, &{&1.step, &1.hours}), today, minutes_per_day: minutes)

    rows = Enum.zip_with(rows, schedule.steps, &Map.put(&1, :slot, &2))

    assigns = [
      rows: rows,
      today: today,
      finish: schedule.finish_date,
      minutes: minutes,
      weekdays: [1, 2, 3, 4, 5],
      ghost: Keyword.get(opts, :ghost)
    ]

    (&ScheduleChart.schedule_chart/1)
    |> render_component(assigns)
    |> LazyHTML.from_fragment()
  end

  defp has?(doc, selector), do: doc |> LazyHTML.query(selector) |> Enum.count() > 0

  defp attr(doc, selector, name),
    do: doc |> LazyHTML.query(selector) |> LazyHTML.attribute(name) |> List.first()

  defp text(doc, selector),
    do: doc |> LazyHTML.query(selector) |> LazyHTML.text() |> String.trim()

  test "one bar per step, with the today marker and the finish flag" do
    doc = chart([row(1, "Elixir", 1, 10), row(2, "Phoenix", 2, 10)])

    assert has?(doc, "#bar-1")
    assert has?(doc, "#bar-2")
    assert has?(doc, "#schedule-today")
    assert text(doc, "#schedule-finish") =~ "Finish"
    assert attr(doc, "#bar-1", "aria-label") =~ "Elixir, step 1"
  end

  test "today's session is marked in the first bar only when the first session is today" do
    studying = chart([row(1, "Elixir", 1, 10), row(2, "Phoenix", 2, 10)])
    assert has?(studying, "#bar-1 #bar-today-session")
    refute has?(studying, "#bar-2 #bar-today-session")

    resting = chart([row(1, "Elixir", 1, 10)], today: @saturday)
    refute has?(resting, "#bar-today-session")
  end

  test "a step that knowledge shortens shows a saving segment that names the source" do
    credit = %{skill_name: "Express.js", level: 3, percent: 40, hours: 6}
    est = estimate(10, credit, 16)
    doc = chart([row(1, "Elixir", 1, 10, estimate: est), row(2, "Phoenix", 2, 10)])

    assert has?(doc, "#bar-1 [data-part=saved]")
    refute has?(doc, "#bar-2 [data-part=saved]")
    assert attr(doc, "#bar-1", "aria-label") =~ "Saves 6 hours from Express.js"
  end

  test "the faster-budget ghost and the weeks you get back show only when a later finish is offered" do
    rows = [row(1, "Elixir", 1, 40)]

    assert has?(chart(rows, ghost: %{minutes: 40, finish: ~D[2027-02-01]}), "#schedule-ghost")

    sooner = chart(rows, ghost: %{minutes: 10, finish: ~D[2027-06-01]})
    assert has?(sooner, "#schedule-freed")

    quiet = chart(rows)
    refute has?(quiet, "#schedule-ghost")
    refute has?(quiet, "#schedule-freed")
  end

  test "a month that starts a year names it, in full when wide and short when narrow" do
    years = fn doc -> doc |> LazyHTML.query("em") |> Enum.map(&LazyHTML.text/1) end

    assert years.(chart([row(1, "Elixir", 1, 10)])) == ["2026", "2027"]
    assert years.(chart([row(1, "Elixir", 1, 120)])) == ["’27", "’28"]
  end

  test "the chart has a text alternative naming the weeks and the finish" do
    doc = chart([row(1, "Elixir", 1, 10)])
    label = attr(doc, "#schedule-plot", "aria-label")

    assert attr(doc, "#schedule-plot", "role") == "group"
    assert label =~ "Schedule: 6 weeks from Mon 7 Dec 2026, finish Fri 15 Jan 2027"
  end
end
