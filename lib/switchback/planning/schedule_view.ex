defmodule Switchback.Planning.ScheduleView do
  @moduledoc """
  The numbers and sentences behind the schedule chart, in whole days from `today`.

  Takes the route rows (maps with `:id`, `:number`, `:skill`, `:status`, `:slot`, `:estimate`)
  and returns bar day spans, where saved credit would have ended, the ghost and freed spans,
  month runs and the text alternative. The web layer only maps these onto pixels and percents.
  Pure: no Repo, no clock.
  """

  alias Switchback.Planning.{Estimate, Schedule.Slot}

  @enforce_keys [
    :bars,
    :weeks,
    :total,
    :finish_end,
    :ghost_end,
    :freed,
    :months,
    :tab_stop,
    :summary
  ]
  defstruct @enforce_keys

  @type t :: %__MODULE__{
          bars: [map()],
          weeks: pos_integer(),
          total: pos_integer(),
          finish_end: integer() | nil,
          ghost_end: integer() | nil,
          freed: map() | nil,
          months: [map()],
          tab_stop: term(),
          summary: String.t()
        }

  @doc """
  Sessions a step's saved credit would have added, and the date the last one would fall on.

  Returns `nil` when there is no credit, it saves less than a session, or there are no weekdays
  to walk.

      iex> slot = %Switchback.Planning.Schedule.Slot{step: nil, hours: 4, sessions: 12, dates: [], end_date: ~D[2026-12-07]}
      iex> est = %Switchback.Planning.Estimate{total: 4, credit: %{hours: 2}, base: 6, distance: :same, distance_addition: 0, logged: 0, reason: ""}
      iex> Switchback.Planning.ScheduleView.saved_end(slot, est, 20, [1, 2, 3, 4, 5])
      {6, ~D[2026-12-15]}
  """
  @spec saved_end(Slot.t(), Estimate.t(), pos_integer(), [1..7]) ::
          {pos_integer(), Date.t()} | nil
  def saved_end(_slot, %{credit: nil}, _minutes, _weekdays), do: nil
  def saved_end(_slot, _estimate, _minutes, []), do: nil

  def saved_end(%{end_date: nil}, _estimate, _minutes, _weekdays), do: nil

  def saved_end(slot, %{total: total, credit: credit}, minutes, weekdays) do
    extra = ceil((total + credit.hours) * 60 / minutes) - slot.sessions

    if extra > 0 do
      last =
        slot.end_date
        |> Date.add(1)
        |> Stream.iterate(&Date.add(&1, 1))
        |> Stream.filter(&(Date.day_of_week(&1) in weekdays))
        |> Enum.at(extra - 1)

      {extra, last}
    end
  end

  @doc """
  Day spans and labels for every row, plus the chart's overall extent.

  `opts`: `:today`, `:finish`, `:minutes`, `:weekdays`, `:ghost` (`%{minutes:, finish:}` or
  `nil`) and `:pinned` (a skill id). Offsets are days from `today`; `stop` is where the study
  time ends and `right` where saved credit ends (equal when nothing is saved).
  """
  @spec build([map()], map()) :: t()
  def build(rows, %{today: today, finish: finish, ghost: ghost} = opts) do
    bars = Enum.map(rows, &bar(&1, opts))
    finish_end = finish && off(finish, today) + 1
    ghost_end = ghost && off(ghost.finish, today) + 1
    max_end = last_day([finish_end, ghost_end | Enum.map(bars, &(&1.span && &1.span.right))])
    weeks = max(ceil(max_end / 7), 1)
    total = weeks * 7

    %__MODULE__{
      bars: bars,
      weeks: weeks,
      total: total,
      finish_end: finish_end,
      ghost_end: ghost_end,
      freed: freed(ghost, finish_end, ghost_end),
      months: months(today, total),
      tab_stop: tab_stop(bars, opts[:pinned]),
      summary: summary(finish, today, weeks)
    }
  end

  defp bar(row, %{today: today, minutes: minutes, weekdays: weekdays}) do
    slot = row.slot
    base = %{id: row.id, number: row.number, skill: row.skill, partial?: row.status == :partial}

    if slot.start_date do
      stop = off(slot.end_date, today) + 1
      saved = saved(slot, row.estimate, minutes, weekdays, today)
      today? = slot.start_date == today
      label = "#{short(slot.start_date, today)} → #{short(slot.end_date, today)}"

      Map.merge(base, %{
        sessions: slot.sessions,
        span: %{
          left: off(slot.start_date, today),
          stop: stop,
          right: (saved && saved.right) || stop
        },
        saved: saved,
        today?: today?,
        label: label,
        sentence: sentence(row, label, saved, today?)
      })
    else
      Map.merge(base, %{span: nil, saved: nil, today?: false, sessions: 0})
    end
  end

  defp saved(slot, estimate, minutes, weekdays, today) do
    with {_extra, last} <- saved_end(slot, estimate, minutes, weekdays) do
      credit = estimate.credit

      %{
        right: off(last, today) + 1,
        hours: credit.hours,
        source: credit.skill_name,
        text: "−#{credit.hours} h · #{credit.skill_name}"
      }
    end
  end

  defp sentence(row, label, saved, today?) do
    hours = row.estimate.total

    [
      "#{row.skill.name}, step #{row.number}.",
      "#{label}, #{hours} #{if hours == 1, do: "hour", else: "hours"}.",
      saved && "Saves #{saved.hours} hours from #{saved.source}.",
      today? && "Today's session is session 1."
    ]
    |> Enum.filter(& &1)
    |> Enum.join(" ")
  end

  defp freed(ghost, finish_end, ghost_end) when ghost != nil and finish_end != nil do
    if ghost_end > finish_end do
      days = ghost_end - finish_end
      %{days: days, weeks: max(round(days / 7), 1), minutes: ghost.minutes}
    end
  end

  defp freed(_ghost, _finish_end, _ghost_end), do: nil

  defp tab_stop(bars, pinned) do
    drawn = Enum.filter(bars, & &1.span)
    (Enum.find(drawn, &(&1.id == pinned)) || List.first(drawn) || %{id: nil}).id
  end

  defp last_day(ends), do: ends |> Enum.reject(&is_nil/1) |> Enum.max(fn -> 7 end)

  defp months(today, total) do
    starts = for o <- 0..(total - 1), d = Date.add(today, o), o == 0 or d.day == 1, do: {o, d}
    ends = Enum.map(tl(starts), &elem(&1, 0)) ++ [total]

    for {{o, d}, stop} <- Enum.zip(starts, ends),
        do: %{offset: o, days: stop - o, date: d, year_start?: o == 0 or d.month == 1}
  end

  defp summary(nil, _today, weeks), do: "Schedule: #{weeks} weeks, one bar per step."

  defp summary(finish, today, weeks) do
    from = Calendar.strftime(today, "%a %-d %b")
    to = Calendar.strftime(finish, "%a %-d %b" <> year(finish, today))

    "Schedule: #{weeks} #{if weeks == 1, do: "week", else: "weeks"} from #{from}, finish #{to}, one bar per step."
  end

  defp off(date, today), do: Date.diff(date, today)
  defp short(date, today), do: Calendar.strftime(date, "%-d %b" <> year(date, today))

  defp year(%Date{year: y}, %Date{year: y}), do: ""
  defp year(_date, _today), do: " %Y"
end
