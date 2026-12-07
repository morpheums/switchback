defmodule Switchback.Paths.StudyDays do
  @moduledoc "Pure date rules for the learner's study days: what was missed, the week strip, the next session."

  @letters ~w(M T W T F S S)

  @doc "True when the date falls on one of the learner's weekdays."
  @spec study_day?(Date.t(), [1..7]) :: boolean()
  def study_day?(date, weekdays), do: Date.day_of_week(date) in weekdays

  @doc "Every date from first to last, empty when first is after last."
  @spec between(Date.t(), Date.t()) :: [Date.t()]
  def between(first, last) do
    if Date.compare(first, last) == :gt, do: [], else: Enum.to_list(Date.range(first, last))
  end

  @doc "Study days from `first` to `last` inclusive."
  @spec study_days_between(Date.t(), Date.t(), [1..7]) :: [Date.t()]
  def study_days_between(first, last, weekdays),
    do: Enum.filter(between(first, last), &study_day?(&1, weekdays))

  @doc "Study days from the first logged session to yesterday with no session."
  @spec behind([Date.t()], Date.t(), [1..7]) :: non_neg_integer()
  def behind([], _today, _weekdays), do: 0

  def behind([first | _] = days, today, weekdays) do
    logged = MapSet.new(days)

    first
    |> study_days_between(Date.add(today, -1), weekdays)
    |> Enum.count(&(not MapSet.member?(logged, &1)))
  end

  @doc """
  Seven days, each `:done`, `:today`, `:planned`, `:missed` or `:off`.

  Within a week of `start` (the path's first day, or nil) they run from `start`, so day one
  shows the week ahead and nothing before the start; after that, the last seven days to today.
  """
  @spec strip([Date.t()], Date.t(), [1..7], Date.t() | nil) :: [
          %{date: Date.t(), state: atom(), letter: String.t()}
        ]
  def strip(days, today, weekdays, start \\ nil) do
    logged = MapSet.new(days)
    first = List.first(days)

    for date <- window(today, start) do
      state =
        cond do
          MapSet.member?(logged, date) -> :done
          date == today -> :today
          not study_day?(date, weekdays) -> :off
          Date.compare(date, today) == :gt -> :planned
          since_first?(date, first) -> :missed
          true -> :off
        end

      %{date: date, state: state, letter: Enum.at(@letters, Date.day_of_week(date) - 1)}
    end
  end

  defp window(today, start) do
    if start != nil and Date.diff(today, start) < 7,
      do: between(start, Date.add(start, 6)),
      else: between(Date.add(today, -6), today)
  end

  @doc "`{done, planned}` for the strip: done days against the study days it shows, upcoming ones included."
  @spec week_sum([map()], [1..7]) :: {non_neg_integer(), non_neg_integer()}
  def week_sum(strip, weekdays) do
    planned =
      Enum.count(
        strip,
        &(&1.state in [:done, :today, :missed, :planned] and study_day?(&1.date, weekdays))
      )

    {Enum.count(strip, &(&1.state == :done)), planned}
  end

  defp since_first?(_date, nil), do: false
  defp since_first?(date, first), do: Date.compare(date, first) != :lt

  @doc "The first study day after `today`; `weekdays` must not be empty."
  @spec next_session(Date.t(), [1..7, ...]) :: Date.t()
  def next_session(today, [_ | _] = weekdays) do
    today
    |> Date.add(1)
    |> Stream.iterate(&Date.add(&1, 1))
    |> Enum.find(&study_day?(&1, weekdays))
  end
end
