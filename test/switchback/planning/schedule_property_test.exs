defmodule Switchback.Planning.SchedulePropertyTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  alias Switchback.Planning.{Schedule, Step}

  defp entries(hours) do
    hours
    |> Enum.with_index(1)
    |> Enum.map(fn {h, i} ->
      {%Step{skill_id: i, skill_name: "S#{i}", position: i, reason: "r"}, h}
    end)
  end

  defp weekdays_gen,
    do: StreamData.map(StreamData.list_of(StreamData.integer(1..7), min_length: 1), &Enum.uniq/1)

  defp hours_gen, do: StreamData.list_of(StreamData.integer(0..40), max_length: 8)
  defp today_gen, do: StreamData.map(StreamData.integer(0..800), &Date.add(~D[2026-01-01], &1))
  defp minutes_gen, do: StreamData.integer(10..240)

  property "session dates never go backwards and never repeat" do
    check all(
            hours <- hours_gen(),
            days <- weekdays_gen(),
            mins <- minutes_gen(),
            today <- today_gen()
          ) do
      s = Schedule.build(entries(hours), today, minutes_per_day: mins, weekdays: days)
      dates = Enum.flat_map(s.steps, & &1.dates)

      assert dates == Enum.sort(dates, Date)
      assert dates == Enum.uniq(dates)
      assert Enum.all?(dates, &(Date.compare(&1, today) != :lt))
    end
  end

  property "every session falls on a chosen weekday" do
    check all(
            hours <- hours_gen(),
            days <- weekdays_gen(),
            mins <- minutes_gen(),
            today <- today_gen()
          ) do
      s = Schedule.build(entries(hours), today, minutes_per_day: mins, weekdays: days)

      assert Enum.all?(Enum.flat_map(s.steps, & &1.dates), &(Date.day_of_week(&1) in days))
    end
  end

  property "total sessions equal the sum of the steps' sessions and dates" do
    check all(
            hours <- hours_gen(),
            days <- weekdays_gen(),
            mins <- minutes_gen(),
            today <- today_gen()
          ) do
      s = Schedule.build(entries(hours), today, minutes_per_day: mins, weekdays: days)

      assert s.total_sessions == Enum.sum(Enum.map(s.steps, & &1.sessions))
      assert s.total_sessions == length(Enum.flat_map(s.steps, & &1.dates))
    end
  end

  property "more minutes a day never finishes later" do
    check all(
            hours <- hours_gen(),
            days <- weekdays_gen(),
            low <- StreamData.integer(10..120),
            extra <- StreamData.integer(0..120),
            today <- today_gen()
          ) do
      a = Schedule.build(entries(hours), today, minutes_per_day: low, weekdays: days)
      b = Schedule.build(entries(hours), today, minutes_per_day: low + extra, weekdays: days)

      assert b.total_sessions <= a.total_sessions

      assert a.finish_date == nil or
               Date.compare(b.finish_date, a.finish_date) != :gt
    end
  end
end
