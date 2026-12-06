defmodule Switchback.Planning.ScheduleViewTest do
  use ExUnit.Case, async: true

  alias Switchback.Planning.{Estimate, Schedule, ScheduleView, Step}

  doctest ScheduleView

  @monday ~D[2026-12-07]
  @weekdays [1, 2, 3, 4, 5]

  defp row(id, hours, credit \\ nil) do
    step = %Step{skill_id: id, skill_name: "S#{id}", position: id, reason: "r"}

    %{
      id: id,
      number: id,
      step: step,
      hours: hours,
      skill: %{name: "S#{id}"},
      status: :missing,
      estimate: %Estimate{
        total: hours,
        credit: credit,
        base: hours,
        distance: :same,
        distance_addition: 0,
        logged: 0,
        reason: ""
      }
    }
  end

  defp view(rows, opts \\ []) do
    minutes = Keyword.get(opts, :minutes, 20)

    schedule =
      Schedule.build(Enum.map(rows, &{&1.step, &1.hours}), @monday, minutes_per_day: minutes)

    rows = Enum.zip_with(rows, schedule.steps, &Map.put(&1, :slot, &2))

    ScheduleView.build(rows, %{
      today: @monday,
      finish: schedule.finish_date,
      minutes: minutes,
      weekdays: @weekdays,
      ghost: opts[:ghost],
      pinned: opts[:pinned]
    })
  end

  describe "saved_end/4" do
    setup do
      slot = %Schedule.Slot{step: nil, hours: 4, sessions: 12, dates: [], end_date: @monday}

      est = %Estimate{
        total: 4,
        credit: %{hours: 2},
        base: 6,
        distance: :same,
        distance_addition: 0,
        logged: 0,
        reason: ""
      }

      %{slot: slot, est: est}
    end

    test "walks the extra sessions over the learner's weekdays only", %{slot: slot, est: est} do
      assert ScheduleView.saved_end(slot, est, 20, @weekdays) == {6, ~D[2026-12-15]}
      assert ScheduleView.saved_end(slot, est, 20, [6, 7]) == {6, ~D[2026-12-27]}
    end

    test "is nil with no credit, no weekdays or no whole extra session", %{slot: slot, est: est} do
      assert ScheduleView.saved_end(slot, %{est | credit: nil}, 20, @weekdays) == nil
      assert ScheduleView.saved_end(slot, est, 20, []) == nil
      assert ScheduleView.saved_end(%{slot | sessions: 18}, est, 20, @weekdays) == nil
    end
  end

  describe "build/2" do
    test "lays bars end to end in days from today, with the stop day after the end date" do
      v = view([row(1, 1), row(2, 1)])
      [a, b] = v.bars

      assert a.span == %{left: 0, stop: 3, right: 3}
      assert b.span.left == 3
      assert v.finish_end == b.span.stop
    end

    test "a bar label names the years only when its dates cross a year" do
      [short, long] = view([row(1, 1), row(2, 40)]).bars

      assert short.label == "7 Dec → 9 Dec"
      assert long.label =~ ~r/^10 Dec 2026 → \d+ \w+ 2027$/
      assert long.sentence =~ "2027"
    end

    test "a saved credit extends the bar's right edge past its stop" do
      credit = %{skill_name: "Express.js", hours: 2}
      [bar] = view([row(1, 4, credit)]).bars

      assert bar.saved.right > bar.span.stop
      assert bar.span.right == bar.saved.right
      assert bar.sentence =~ "Saves 2 hours from Express.js"
    end

    test "the chart spans whole weeks and reaches the later of finish and ghost" do
      v = view([row(1, 40)])
      assert v.total == v.weeks * 7
      assert v.total >= v.finish_end

      far = view([row(1, 40)], ghost: %{minutes: 10, finish: ~D[2027-06-01]})
      assert far.ghost_end == Date.diff(~D[2027-06-01], @monday) + 1
      assert far.total >= far.ghost_end
    end

    test "freed counts the days between the finish and a later ghost, never less than a week" do
      sooner = view([row(1, 1)], ghost: %{minutes: 10, finish: ~D[2026-12-08]})
      assert sooner.freed == nil

      later = view([row(1, 1)], ghost: %{minutes: 10, finish: ~D[2026-12-30]})
      assert later.freed.days == later.ghost_end - later.finish_end
      assert later.freed.weeks == max(round(later.freed.days / 7), 1)
      assert view([row(1, 1)]).freed == nil
    end

    test "months start at today and at each first of the month, covering the whole span" do
      v = view([row(1, 40)])

      assert hd(v.months).offset == 0
      assert v.months |> Enum.map(& &1.days) |> Enum.sum() == v.total
      assert Enum.all?(tl(v.months), &(&1.date.day == 1))
    end

    test "the tab stop is the pinned bar, else the first drawn one" do
      assert view([row(1, 1), row(2, 1)]).tab_stop == 1
      assert view([row(1, 1), row(2, 1)], pinned: 2).tab_stop == 2
    end

    test "the summary names the weeks and the finish date" do
      assert view([row(1, 10)]).summary ==
               "Schedule: 6 weeks from Mon 7 Dec 2026, finish Fri 15 Jan 2027, one bar per step."
    end
  end
end
