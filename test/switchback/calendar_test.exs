defmodule Switchback.CalendarTest do
  use ExUnit.Case, async: true

  alias Switchback.Calendar
  alias Switchback.Planning.{Plan, Schedule, Step}

  @now ~U[2026-12-05 09:30:00Z]

  defp plan(entries, today \\ ~D[2026-12-07]) do
    pairs =
      entries
      |> Enum.with_index(1)
      |> Enum.map(fn {{name, hours}, i} ->
        {%Step{skill_id: i, skill_name: name, position: i, reason: "r"}, hours}
      end)

    %Plan{schedule: Schedule.build(pairs, today, minutes_per_day: 60)}
  end

  defp unfold(ics), do: String.replace(ics, "\r\n ", "")

  test "a two-session plan is one VCALENDAR with two VEVENTs and CRLF endings" do
    ics = Calendar.to_ics(plan([{"Elixir", 1}, {"Phoenix", 1}]), 60, @now)

    assert String.starts_with?(ics, "BEGIN:VCALENDAR\r\n")
    assert String.ends_with?(ics, "END:VCALENDAR\r\n")
    assert length(Regex.scan(~r/^BEGIN:VEVENT\r$/m, ics)) == 2
    refute Regex.match?(~r/[^\r]\n/, ics)
    assert ics =~ "DTSTART;VALUE=DATE:20261207\r\n"
    assert ics =~ "DTEND;VALUE=DATE:20261208\r\n"
    assert ics =~ "DTSTAMP:20261205T093000Z\r\n"
    assert ics =~ "SUMMARY:Study Phoenix\r\n"
  end

  test "UIDs are stable across exports and unique per session" do
    plan = plan([{"Elixir", 3}])
    uids = fn now -> Regex.scan(~r/^UID:(.+)\r$/m, Calendar.to_ics(plan, 20, now)) end

    assert uids.(@now) == uids.(~U[2027-01-01 00:00:00Z])
    assert length(Enum.uniq(uids.(@now))) == 3
  end

  test "a skill name with special characters is escaped" do
    ics = Calendar.to_ics(plan([{"C, C++; and a\\b\nline", 1}]), 60, @now)

    assert ics =~ "SUMMARY:Study C\\, C++\\; and a\\\\b\\nline\r\n"
  end

  test "long lines fold at 75 octets without splitting a character" do
    name = String.duplicate("é", 100)
    ics = Calendar.to_ics(plan([{name, 1}]), 60, @now)
    lines = String.split(ics, "\r\n", trim: true)

    assert Enum.all?(lines, &(byte_size(&1) <= 75))
    assert Enum.all?(lines, &String.valid?/1)
    assert unfold(ics) =~ "SUMMARY:Study #{name}\r\n"
  end

  @tag timeout: 2_000
  test "a skill name with invalid UTF-8 still exports, with the bad byte replaced" do
    ics = Calendar.to_ics(plan([{"Bad" <> <<255>> <> "name", 1}]), 60, @now)

    assert String.valid?(ics)
    assert unfold(ics) =~ "SUMMARY:Study Bad�name\r\n"
  end

  test "a plan with no sessions is an empty calendar" do
    ics = Calendar.to_ics(plan([{"Elixir", 0}]), 20, @now)

    assert ics =~ "BEGIN:VCALENDAR"
    refute ics =~ "BEGIN:VEVENT"
  end
end
