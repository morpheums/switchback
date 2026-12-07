defmodule Switchback.Paths.StudyDaysTest do
  use ExUnit.Case, async: true

  alias Switchback.Paths.StudyDays

  @start ~D[2026-12-07]
  @weekdays [1, 2, 3, 4, 5]

  defp states(strip), do: Enum.map(strip, & &1.state)

  describe "strip/4 in the path's first week" do
    test "day one shows seven days from the start: today, planned study days, days off" do
      strip = StudyDays.strip([], @start, @weekdays, @start)

      assert Enum.map(strip, & &1.date) == Enum.to_list(Date.range(@start, Date.add(@start, 6)))
      assert states(strip) == [:today, :planned, :planned, :planned, :planned, :off, :off]
      assert Enum.map(strip, & &1.letter) == ~w(M T W T F S S)
    end

    test "later in the week the past reads done or missed and the rest stays planned" do
      logged = [~D[2026-12-07], ~D[2026-12-08]]
      strip = StudyDays.strip(logged, ~D[2026-12-10], @weekdays, @start)

      assert states(strip) == [:done, :done, :missed, :today, :planned, :off, :off]
    end

    test "a day before the start is never shown, even when today is before it" do
      strip = StudyDays.strip([], ~D[2026-12-06], @weekdays, @start)

      assert hd(strip).date == @start
      refute Enum.any?(strip, &(&1.state in [:today, :missed]))
    end

    test "study days before the first logged session are not missed" do
      strip = StudyDays.strip([~D[2026-12-09]], ~D[2026-12-10], @weekdays, @start)

      assert states(strip) == [:off, :off, :done, :today, :planned, :off, :off]
    end
  end

  describe "strip/4 after the first week" do
    test "shows the last seven days ending today" do
      today = ~D[2026-12-15]
      strip = StudyDays.strip([@start], today, @weekdays, @start)

      assert Enum.map(strip, & &1.date) == Enum.to_list(Date.range(Date.add(today, -6), today))
      assert List.last(strip).state == :today
    end
  end

  describe "week_sum/2" do
    test "counts done days against the study days shown, upcoming ones included" do
      strip = StudyDays.strip([], @start, @weekdays, @start)
      assert StudyDays.week_sum(strip, @weekdays) == {0, 5}

      logged = [~D[2026-12-07], ~D[2026-12-08]]
      strip = StudyDays.strip(logged, ~D[2026-12-10], @weekdays, @start)
      assert StudyDays.week_sum(strip, @weekdays) == {2, 5}
    end
  end
end
