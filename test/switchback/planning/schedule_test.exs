defmodule Switchback.Planning.ScheduleTest do
  use ExUnit.Case, async: true

  alias Switchback.Planning.{Schedule, Step}

  doctest Switchback.Planning.Schedule

  @friday ~D[2026-12-04]
  @monday ~D[2026-12-07]

  defp step(position),
    do: %Step{skill_id: position, skill_name: "S#{position}", position: position, reason: "r"}

  defp entries(hours), do: hours |> Enum.with_index(1) |> Enum.map(fn {h, i} -> {step(i), h} end)

  describe "build/3" do
    test "one hour at 20 min a day starting on a Friday ends on the next Tuesday" do
      s = Schedule.build(entries([1]), @friday)

      assert [slot] = s.steps
      assert {slot.sessions, slot.start_date, slot.end_date} == {3, @friday, ~D[2026-12-08]}
      assert s.finish_date == ~D[2026-12-08]
      assert slot.dates == [@friday, @monday, ~D[2026-12-08]]
    end

    test "a step starts the next study day after the previous one ends" do
      s = Schedule.build(entries([1, 1]), @friday)

      assert Enum.map(s.steps, &{&1.start_date, &1.end_date}) ==
               [{@friday, ~D[2026-12-08]}, {~D[2026-12-09], ~D[2026-12-11]}]

      assert s.total_sessions == 6
    end

    test "starts today when today is a study day, otherwise the next one" do
      saturday = ~D[2026-12-05]
      assert hd(Schedule.build(entries([1]), saturday).steps).start_date == @monday
    end

    test "more minutes a day means fewer sessions and an earlier finish" do
      slow = Schedule.build(entries([10]), @monday, minutes_per_day: 20)
      fast = Schedule.build(entries([10]), @monday, minutes_per_day: 60)

      assert {slow.total_sessions, fast.total_sessions} == {30, 10}
      assert Date.compare(fast.finish_date, slow.finish_date) == :lt
    end

    test "non-chosen weekdays are skipped" do
      s = Schedule.build(entries([1]), @monday, weekdays: [2, 4, 6])
      assert hd(s.steps).dates == [~D[2026-12-08], ~D[2026-12-10], ~D[2026-12-12]]
    end

    test "a step with no hours takes no session and no dates" do
      s = Schedule.build(entries([0, 1]), @monday)

      assert [%{sessions: 0, start_date: nil, end_date: nil, dates: []}, second] = s.steps
      assert second.start_date == @monday
    end

    test "no steps finishes nowhere" do
      s = Schedule.build([], @monday)
      assert {s.total_sessions, s.finish_date, s.weeks} == {0, nil, 0}
    end

    test "weeks counts 7-day blocks from today to the finish" do
      assert Schedule.build(entries([1]), @friday).weeks == 1
      assert Schedule.build(entries([2]), @friday).weeks == 2
    end

    test "this_week lists the seven days from today with their planned sessions" do
      s = Schedule.build(entries([1]), @friday)

      assert length(s.this_week) == 7
      assert hd(s.this_week) == %{date: @friday, study_day?: true, sessions: 1}
      assert Enum.at(s.this_week, 1) == %{date: ~D[2026-12-05], study_day?: false, sessions: 0}
      assert Enum.map(s.this_week, & &1.sessions) == [1, 0, 0, 1, 1, 0, 0]
    end

    test "rejects empty weekdays and minutes out of range" do
      assert_raise ArgumentError, fn -> Schedule.build(entries([1]), @monday, weekdays: []) end

      assert_raise ArgumentError, fn ->
        Schedule.build(entries([1]), @monday, minutes_per_day: 0)
      end
    end
  end
end
