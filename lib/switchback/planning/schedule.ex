defmodule Switchback.Planning.Schedule do
  @moduledoc """
  Lays a path's steps onto calendar days, one session per chosen weekday.

  A session is the learner's minutes per day (default 20). A step needs
  `ceil(hours * 60 / minutes_per_day)` sessions. Sessions run on consecutive chosen weekdays
  from `today` (today counts when it is a chosen weekday), and a step starts on the study day
  after the previous step's last session, so no two steps share a day.

  The schedule only looks forward: `today` is passed in and nothing before it is ever
  scheduled, so a missed day shifts later dates instead of rewriting the past. Pure: no Repo,
  no clock.
  """

  defmodule Slot do
    @moduledoc "One step with its session count and dates; a step with no hours has none."

    @enforce_keys [:step, :hours, :sessions, :dates]
    defstruct [:step, :hours, :sessions, :start_date, :end_date, :dates]

    @type t :: %__MODULE__{
            step: Switchback.Planning.Step.t(),
            hours: number(),
            sessions: non_neg_integer(),
            start_date: Date.t() | nil,
            end_date: Date.t() | nil,
            dates: [Date.t()]
          }
  end

  alias Switchback.Planning.Step

  @enforce_keys [:steps, :total_sessions, :weeks, :this_week]
  defstruct [:steps, :total_sessions, :finish_date, :weeks, :this_week]

  @type day :: %{date: Date.t(), study_day?: boolean(), sessions: 0 | 1}

  @type t :: %__MODULE__{
          steps: [Slot.t()],
          total_sessions: non_neg_integer(),
          finish_date: Date.t() | nil,
          weeks: non_neg_integer(),
          this_week: [day()]
        }

  @default_minutes 20
  @default_weekdays [1, 2, 3, 4, 5]

  @doc """
  Schedule for `{step, hours}` pairs in path order.

  Options: `:minutes_per_day` (10 to 240, default 20) and `:weekdays` (ISO 1 to 7, default
  Monday to Friday). `weeks` counts the 7-day blocks from today to the finish, for the
  schedule chart. `this_week` is the seven days from today, for the week strip.

  One hour at 20 minutes a day, starting on a Friday, ends on the next Tuesday:

      iex> step = %Switchback.Planning.Step{skill_id: 1, skill_name: "Elixir", position: 1, reason: "r"}
      iex> s = Switchback.Planning.Schedule.build([{step, 1}], ~D[2026-12-04])
      iex> {hd(s.steps).sessions, hd(s.steps).start_date, s.finish_date}
      {3, ~D[2026-12-04], ~D[2026-12-08]}

  Raises `ArgumentError` for no weekdays or minutes outside 10 to 240.
  """
  @spec build([{Step.t(), number()}], Date.t(), keyword()) :: t()
  def build(entries, %Date{} = today, opts \\ []) do
    minutes = Keyword.get(opts, :minutes_per_day, @default_minutes)
    weekdays = opts |> Keyword.get(:weekdays, @default_weekdays) |> validate_weekdays()
    validate_minutes!(minutes)

    counts = Enum.map(entries, fn {_step, hours} -> sessions(hours, minutes) end)
    total = Enum.sum(counts)
    dates = study_dates(today, weekdays, total)

    {slots, []} =
      entries
      |> Enum.zip(counts)
      |> Enum.map_reduce(dates, fn {{step, hours}, n}, rest ->
        {mine, rest} = Enum.split(rest, n)
        {slot(step, hours, n, mine), rest}
      end)

    finish = List.last(dates)

    %__MODULE__{
      steps: slots,
      total_sessions: total,
      finish_date: finish,
      weeks: weeks(today, finish),
      this_week: this_week(today, weekdays, dates)
    }
  end

  defp slot(step, hours, n, dates) do
    %Slot{
      step: step,
      hours: hours,
      sessions: n,
      start_date: List.first(dates),
      end_date: List.last(dates),
      dates: dates
    }
  end

  defp sessions(hours, minutes) when is_integer(hours), do: div(hours * 60 + minutes - 1, minutes)
  defp sessions(hours, minutes), do: ceil(hours * 60 / minutes)

  defp study_dates(_today, _weekdays, 0), do: []

  defp study_dates(today, weekdays, total) do
    today
    |> Stream.iterate(&Date.add(&1, 1))
    |> Stream.filter(&(Date.day_of_week(&1) in weekdays))
    |> Enum.take(total)
  end

  defp weeks(_today, nil), do: 0
  defp weeks(today, finish), do: ceil((Date.diff(finish, today) + 1) / 7)

  defp this_week(today, weekdays, dates) do
    planned = MapSet.new(dates)

    for offset <- 0..6 do
      date = Date.add(today, offset)

      %{
        date: date,
        study_day?: Date.day_of_week(date) in weekdays,
        sessions: if(date in planned, do: 1, else: 0)
      }
    end
  end

  defp validate_weekdays([_ | _] = days) do
    if Enum.all?(days, &(&1 in 1..7)),
      do: days,
      else: raise(ArgumentError, "weekdays must be ISO days 1 to 7, got: #{inspect(days)}")
  end

  defp validate_weekdays(other),
    do: raise(ArgumentError, "weekdays must be a non-empty list, got: #{inspect(other)}")

  defp validate_minutes!(minutes) when is_integer(minutes) and minutes in 10..240, do: :ok

  defp validate_minutes!(minutes),
    do: raise(ArgumentError, "minutes_per_day must be 10 to 240, got: #{inspect(minutes)}")
end
