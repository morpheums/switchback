defmodule SwitchbackWeb.ProgressView do
  @moduledoc "Progress check's view model, worked out from a `Paths.load/2` snapshot. Pure: today is always passed in."

  alias Switchback.Skills.Rubric
  alias SwitchbackWeb.{Format, LevelLine}
  alias SwitchbackWeb.PlanComponents

  @key_order [:today, :done, :planned, :missed, :off]

  @doc "The assigns for a learner with no path to check."
  @spec empty() :: map()
  def empty do
    %{
      plan: nil,
      rows: [],
      session: nil,
      banner: nil,
      since: nil,
      scale: 1,
      strip: [],
      week_sum: {0, 0},
      today_info: nil,
      finished: nil,
      chart?: false,
      lede: nil,
      milestone: nil,
      next_line: nil,
      card: nil,
      week_label: "This week",
      sum_label: "this week",
      key: []
    }
  end

  @doc """
  The assigns for a loaded snapshot; `minutes` is the learner's minutes a day and `layout` the
  route rows, which say which steps a known skill shortens and which levels are estimates.
  """
  @spec build(map(), Date.t(), pos_integer(), Switchback.Planning.Layout.t()) :: map()
  def build(snapshot, %Date{} = today, minutes, layout) do
    %{plan: plan, version: version, diff: diff, progress: progress, since: since} = snapshot
    %{session: session, strip: strip, today_info: info} = progress
    routed = Map.new(layout.rows, &{&1.skill.skill_id, &1})

    rows =
      Enum.map(progress.rows, fn row ->
        Map.put(row, :interchange?, match?(%{helper: %{}}, routed[row.id]))
      end)

    numbers = Map.new(rows, &{&1.id, &1.number})
    {week_label, sum_label} = week_labels(strip, today)

    %{
      plan: plan,
      rows: rows,
      session: session,
      banner: PlanComponents.banner(version, diff, numbers, plan),
      since: since,
      scale: progress.scale,
      strip: strip,
      week_sum: progress.week_sum,
      today_info: info,
      finished: progress.finished,
      chart?: progress.days != [],
      lede: lede(plan, rows, session, today),
      milestone: milestone(rows, today),
      next_line: next_line(rows, plan, today),
      card: card(rows, session, info, plan, minutes, today, routed),
      week_label: week_label,
      sum_label: sum_label,
      key: key_states(strip)
    }
  end

  @doc "The day states in the strip, in key order, so the key lists only what is shown."
  @spec key_states([map()]) :: [atom()]
  def key_states(strip) do
    shown = MapSet.new(strip, & &1.state)
    Enum.filter(@key_order, &MapSet.member?(shown, &1))
  end

  @doc "True when the since-last-visit banner has missed days to report and was not closed."
  @spec since_banner?(map() | nil, boolean()) :: boolean()
  def since_banner?(%{missed: [_ | _]}, false), do: true
  def since_banner?(_since, _hidden?), do: false

  @doc "True when the path-changed banner exists and is not the one the learner dismissed."
  @spec show_banner?(map() | nil, integer() | nil) :: boolean()
  def show_banner?(%{number: number}, dismissed), do: number != dismissed
  def show_banner?(_banner, _dismissed), do: false

  @doc "The question that spells out what marking a step done now changes."
  @spec confirm_text(map(), [map()], {Date.t() | nil, Date.t() | nil}, Date.t()) :: String.t()
  def confirm_text(session, rows, {from, to}, today) do
    name = session.step.skill_name

    after_step =
      case rows do
        [_, next | _] -> "#{next.name} starts today"
        _ -> "nothing is left to learn"
      end

    "Mark #{name} done now? Its #{session.remaining} remaining sessions drop out and #{after_step}. " <>
      "#{finish_move(from, to, today)} " <>
      "Your profile gets #{name} at level #{session.level_after}. You can undo it."
  end

  defp finish_move(_from, nil, _today), do: "You would be finished."

  defp finish_move(from, to, today) when from == to,
    do: "Your finish stays #{Format.weekday_date(to, today)}."

  defp finish_move(from, to, today),
    do:
      "Your finish moves from #{Format.weekday_date(from, today)} to #{Format.weekday_date(to, today)}."

  @doc "What marking a step done changed, read from the reloaded page."
  @spec completed_text(String.t(), pos_integer(), [map()], map(), Date.t()) :: String.t()
  def completed_text(name, level, rows, plan, today) do
    next =
      case rows do
        [%{name: next} | _] -> "#{next} starts today. "
        _ -> ""
      end

    "#{name} is now level #{level} in your Skill profile. #{next}" <>
      "The finish is #{Format.weekday_date(plan.finish_date, today)}."
  end

  @doc "The title of the all-steps-done field."
  @spec finished_title(map(), Date.t()) :: String.t()
  def finished_title(finished, today),
    do: "All steps done. Finished #{Format.weekday_date(finished.on, today)}."

  @doc "The summary line of the all-steps-done field, or nil without a step count."
  @spec finished_line(map(), Date.t()) :: String.t() | nil
  def finished_line(%{steps: nil}, _today), do: nil

  def finished_line(finished, today),
    do:
      "#{Format.plural(finished.steps, "step")}, #{finished.hours} h, from #{Format.weekday_date(finished.from, today)}."

  defp week_labels([%{date: first} | _], today) do
    if first == Date.add(today, -6),
      do: {"Last 7 days", "in the last 7 days"},
      else: {"This week", "this week"}
  end

  defp week_labels([], _today), do: {"This week", "this week"}

  defp lede(%{finish_date: nil}, _rows, _session, _today), do: nil

  defp lede(plan, [current | _], %{done: 0}, today) do
    "#{current.name} is next. You are on the plan, and the finish is #{Format.weekday_date(plan.finish_date, today)}."
  end

  defp lede(plan, [current | _], %{done: done}, today) do
    "#{current.name} is #{Format.plural(done, "session")} in, and the finish is #{Format.weekday_date(plan.finish_date, today)}."
  end

  defp lede(plan, _rows, _session, today),
    do: "The finish is #{Format.weekday_date(plan.finish_date, today)}."

  defp milestone([%{current?: true, name: name, slot: %{end_date: %Date{} = on}} | _], today),
    do: "#{name} ends #{Format.weekday_date(on, today)}"

  defp milestone(_rows, _today), do: nil

  @doc """
  Where the session card's line ends: `{:stop, next}`, the step after today's, or `{:finish, text}` on
  the last step; nil with no step left.
  """
  @spec next_line([map()], map(), Date.t()) :: {:stop, map()} | {:finish, String.t() | nil} | nil
  def next_line([_current, next | _], _plan, today) do
    from =
      case next.slot.start_date do
        nil -> []
        on -> ["from #{Format.weekday_date(on, today)}"]
      end

    {:stop,
     %{
       number: next.number,
       name: next.name,
       skill: next.skill,
       family: LevelLine.family_name(next.skill.kind),
       meta: Enum.join(from ++ [Format.plural(next.planned, "session")], " · ")
     }}
  end

  def next_line([_current], %{finish_date: %Date{} = on}, today),
    do: {:finish, "finish #{Format.weekday_date(on, today)}"}

  def next_line([_current], _plan, _today), do: {:finish, nil}
  def next_line([], _plan, _today), do: nil

  defp card(_rows, nil, _info, _plan, _minutes, _today, _routed), do: nil
  defp card([], _session, _info, _plan, _minutes, _today, _routed), do: nil

  defp card([row | _], session, info, plan, minutes, today, routed) do
    estimate = plan.estimates[row.id]

    dates =
      case row.slot do
        %{start_date: %Date{} = from, end_date: %Date{} = to} ->
          ["#{Format.date(from, today)} → #{Format.date(to, today)}"]

        _ ->
          []
      end

    next =
      if info.day_off? and not session.logged_today?,
        do: ["next session #{Format.weekday_date(info.next_session, today)}"],
        else: []

    %{
      number: row.number,
      name: row.name,
      skill: row.skill,
      held: row.step.held_level || 0,
      target: row.step.target_level,
      family: LevelLine.family_name(row.skill.kind),
      meta: Enum.join(["session #{session.number} of #{session.planned}" | dates ++ next], " · "),
      logged_today?: session.logged_today?,
      covers: covers(row.step.held_level || 0, row.step.target_level),
      covers_from: row.step.held_level || 0,
      covers_to: row.step.target_level,
      why: row.step.reason,
      time: time_text(estimate, session, minutes),
      estimate?: match?(%{estimate?: true}, routed[row.id])
    }
  end

  defp covers(held, target) do
    case Enum.find(Rubric.levels(), &(&1.level == target)) do
      nil ->
        "From level #{held} to #{target}."

      %{name: name, depth: depth} ->
        "From level #{held} to #{target}. Level #{target}, #{name}: #{depth}."
    end
  end

  defp time_text(nil, session, minutes),
    do: "#{Format.plural(session.planned, "session")} of #{minutes} minutes."

  defp time_text(estimate, session, minutes) do
    "#{estimate.total + estimate.logged} h over #{Format.plural(session.planned, "session")} of #{minutes} minutes. #{estimate.reason}"
  end
end
