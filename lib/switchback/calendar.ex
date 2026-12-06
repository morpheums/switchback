defmodule Switchback.Calendar do
  @moduledoc """
  A plan's scheduled sessions as an RFC 5545 iCalendar file, one all-day event per session.

  The dates come from the plan's schedule as it is. The file holds skill names and dates
  only, and UIDs come from the skill and the session's place in its step, so importing a
  later export updates the same events. Pure: no Repo, no clock.
  """

  alias Switchback.Planning.{Plan, Schedule.Slot}

  @crlf "\r\n"
  @max_octets 75

  @doc """
  The `.ics` text for `plan`, with `now` as every event's DTSTAMP and `minutes` named in
  each event's description.

  A plan with no sessions gives an empty calendar.
  """
  @spec to_ics(Plan.t(), pos_integer(), DateTime.t()) :: String.t()
  def to_ics(%Plan{schedule: schedule}, minutes, %DateTime{} = now) do
    stamp = Calendar.strftime(now, "%Y%m%dT%H%M%SZ")

    events =
      for %Slot{step: step, dates: dates} <- schedule.steps,
          {date, n} <- Enum.with_index(dates, 1),
          do: event(step, n, date, minutes, stamp)

    head = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Switchback//Learning path//EN"]

    Enum.map_join(head ++ List.flatten(events) ++ ["END:VCALENDAR"], &(fold(&1) <> @crlf))
  end

  defp event(step, n, date, minutes, stamp) do
    [
      "BEGIN:VEVENT",
      "UID:skill-#{step.skill_id}-#{n}@switchback",
      "DTSTAMP:#{stamp}",
      "DTSTART;VALUE=DATE:#{Date.to_iso8601(date, :basic)}",
      "DTEND;VALUE=DATE:#{date |> Date.add(1) |> Date.to_iso8601(:basic)}",
      "SUMMARY:" <> escape("Study #{step.skill_name}"),
      "DESCRIPTION:" <> escape("#{minutes} minutes of study."),
      "TRANSP:TRANSPARENT",
      "END:VEVENT"
    ]
  end

  defp escape(text) do
    text
    |> String.replace("\\", "\\\\")
    |> String.replace(";", "\\;")
    |> String.replace(",", "\\,")
    |> String.replace(["\r\n", "\n", "\r"], "\\n")
  end

  # A continuation line starts with one space, which counts toward its 75 octets.
  defp fold(line),
    do: line |> String.replace_invalid() |> chunks(@max_octets, []) |> Enum.join(@crlf <> " ")

  defp chunks("", _room, acc), do: Enum.reverse(acc)

  defp chunks(rest, room, acc) do
    {head, tail} = take(rest, room, "")
    chunks(tail, @max_octets - 1, [head | acc])
  end

  defp take(<<char::utf8, rest::binary>> = text, room, acc) do
    size = byte_size(<<char::utf8>>)
    if size <= room, do: take(rest, room - size, acc <> <<char::utf8>>), else: {acc, text}
  end

  defp take("", _room, acc), do: {acc, ""}
end
