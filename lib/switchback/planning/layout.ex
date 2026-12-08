defmodule Switchback.Planning.Layout do
  @moduledoc """
  The route rows behind Gap analysis and the open steps of the Learning path.

  One row per step still to learn, in route order and numbered from 1: what it needs first,
  the known skill behind its skip credit (kept when the credit rounds to no hours), the hours
  that saves and the hours left. Steps already at
  target are `skipped`; known skills that help no step are `unused`. Pure: no Repo, HTTP or clock.
  """

  alias Switchback.Planning.{Estimate, Plan, Step}
  alias Switchback.Skills.Graph

  @enforce_keys [:rows, :skipped, :unused, :saves, :hours]
  defstruct [:rows, :skipped, :unused, :saves, :hours]

  @type ref :: %{
          skill_id: pos_integer(),
          name: String.t(),
          icon: String.t() | nil,
          kind: atom(),
          custom?: boolean()
        }
  @type row :: %{
          skill: ref(),
          number: pos_integer(),
          status: :missing | :partial,
          auto?: boolean(),
          held: 0..5,
          estimate?: boolean(),
          held_source: atom() | nil,
          target: 1..5,
          needs_first: [map()],
          helper: map() | nil,
          saves: non_neg_integer(),
          already: non_neg_integer(),
          zero: non_neg_integer(),
          carry: non_neg_integer(),
          hours: non_neg_integer(),
          reason: String.t() | nil
        }
  @type t :: %__MODULE__{
          rows: [row()],
          skipped: [map()],
          unused: [map()],
          saves: non_neg_integer(),
          hours: non_neg_integer()
        }

  @doc """
  Route rows for `plan` against `graph`; `profile` is the learner's profile skills.

  `saves` is what the learner's knowledge takes off the path: transfer credit, the level already
  held on a part-way step, and the whole cost of each skipped skill. `hours` is the plan's total.

      iex> plan = %Switchback.Planning.Plan{steps: [], gap_items: [], estimates: %{}}
      iex> graph = %Switchback.Skills.Graph{skills: %{}, hard: %{}, recommended: %{}, transfers: [], parents: %{}}
      iex> Switchback.Planning.Layout.build(plan, graph, []).rows
      []
  """
  @spec build(Plan.t(), Graph.t(), [struct()]) :: t()
  def build(%Plan{} = plan, %Graph{} = graph, profile) do
    held = held_levels(profile)
    flags = estimate_flags(profile)
    items = Map.new(plan.gap_items, &{&1.skill_id, &1})

    learn = open_steps(plan)
    numbers = numbers(plan)

    rows =
      for {step, number} <- Enum.with_index(learn, 1) do
        row(step, number, items[step.skill_id], {plan, graph, numbers, flags})
      end

    skipped =
      for %{status: :held} = item <- Enum.sort_by(plan.gap_items, &{&1.skill_name, &1.skill_id}) do
        skill = ref(graph, item.skill_id, item.skill_name)

        skill
        |> Map.merge(%{
          level: item.held_level,
          saves: base(graph, item.skill_id, 0, item.target_level),
          estimate?: flags[item.skill_id] != nil,
          source: flags[item.skill_id]
        })
      end

    shown = MapSet.new(rows, &(&1.helper && &1.helper.skill_id))
    steps = MapSet.new(plan.steps, & &1.skill_id)

    unused =
      for {id, level} <- held,
          not MapSet.member?(shown, id),
          not MapSet.member?(steps, id),
          not Enum.any?(skipped, &(&1.skill_id == id)),
          do: Map.put(ref(graph, id, nil), :level, level)

    %__MODULE__{
      rows: rows,
      skipped: skipped,
      unused: Enum.sort_by(unused, &{&1.name, &1.skill_id}),
      saves: Enum.sum_by(rows, & &1.saves) + Enum.sum_by(skipped, & &1.saves),
      hours: plan.total_hours
    }
  end

  @doc "Each open step's number as the path shows it: skill id to its place among the steps still to learn, from 1."
  @spec numbers(Plan.t()) :: %{pos_integer() => pos_integer()}
  def numbers(%Plan{} = plan),
    do: plan |> open_steps() |> Enum.with_index(1) |> Map.new(fn {s, n} -> {s.skill_id, n} end)

  defp open_steps(plan),
    do: plan.steps |> Enum.sort_by(&{&1.position, &1.skill_id}) |> Enum.filter(&Step.open?/1)

  @doc "The schedule slots still to learn: steps already at target are left out."
  @spec open_slots(Plan.t()) :: [struct()]
  def open_slots(%Plan{} = plan), do: Enum.filter(plan.schedule.steps, &Step.open?(&1.step))

  @doc """
  The Learning path's rows: one per open slot, numbered from 1, joining the slot, its estimate
  and the layout row, with the neighbour a move up or down would cross a prerequisite with.
  """
  @spec path_rows(Plan.t(), t()) :: [map()]
  def path_rows(%Plan{} = plan, %__MODULE__{} = layout) do
    slots = open_slots(plan)
    routed = Map.new(layout.rows, &{&1.skill.skill_id, &1})

    rows =
      for {slot, number} <- Enum.with_index(slots, 1) do
        step = slot.step
        row = Map.fetch!(routed, step.skill_id)

        %{
          id: step.skill_id,
          number: number,
          step: step,
          skill: row.skill,
          status: row.status,
          slot: slot,
          estimate: plan.estimates[step.skill_id],
          current?: number == 1,
          last?: number == length(slots),
          needs: row.needs_first,
          helper: row.helper,
          saves: row.saves,
          already: row.already,
          carry: row.carry,
          zero: row.zero,
          held: row.held,
          estimate?: row.estimate?,
          held_source: row.held_source
        }
      end

    entries = Enum.map(rows, &%{number: &1.number, name: &1.step.skill_name, needs: &1.needs})

    for {row, hint} <- Enum.zip(rows, move_hints(entries)) do
      Map.merge(row, %{up_hint: hint.up, down_hint: hint.down})
    end
  end

  @doc """
  The unconfirmed levels behind the rows: held levels, skipped skills and helpers, each skill
  once, in route order.
  """
  @spec estimates(t()) :: [%{name: String.t(), level: pos_integer(), source: atom()}]
  def estimates(%__MODULE__{} = layout) do
    held = for %{estimate?: true} = r <- layout.rows, do: {r.skill, r.held, r.held_source}
    helpers = for %{helper: %{estimate?: true} = h} <- layout.rows, do: {h, h.level, h.source}
    skipped = for %{estimate?: true} = s <- layout.skipped, do: {s, s.level, s.source}

    (held ++ skipped ++ helpers)
    |> Enum.uniq_by(fn {skill, _level, _source} -> skill.skill_id end)
    |> Enum.map(fn {skill, level, source} ->
      %{name: skill.name, level: level, source: source}
    end)
  end

  @doc """
  The hours from zero split by where the saving comes from: skills at the level, part-way steps,
  and credit carried over from a known skill. `zero - at - part - carry` is the plan's hours.
  """
  @spec known_split(t()) :: map()
  def known_split(%__MODULE__{} = layout) do
    at = Enum.sum_by(layout.skipped, & &1.saves)
    carry = Enum.sum_by(layout.rows, & &1.carry)

    %{
      zero: layout.hours + layout.saves,
      at: at,
      part: layout.saves - at - carry,
      carry: carry,
      at_skills: layout.skipped,
      part_rows: Enum.filter(layout.rows, &(&1.status == :partial)),
      carry_rows: Enum.filter(layout.rows, &(&1.carry > 0 and &1.helper))
    }
  end

  @doc """
  Per row of a path-ordered list, the name of the neighbour a move would cross a prerequisite with.

  Each entry has `:number`, `:name` and `:needs` (the steps it needs first, each with a `:number`).
  `up` is the row above's name when this row needs it; `down` is the row below's name when it needs this row.

      iex> rows = [%{number: 1, name: "A", needs: []}, %{number: 2, name: "B", needs: [%{number: 1}]}]
      iex> Switchback.Planning.Layout.move_hints(rows)
      [%{up: nil, down: "B"}, %{up: "A", down: nil}]
  """
  @spec move_hints([map()]) :: [%{up: String.t() | nil, down: String.t() | nil}]
  def move_hints(entries) do
    for {entry, index} <- Enum.with_index(entries) do
      previous = if index > 0, do: Enum.at(entries, index - 1)
      following = Enum.at(entries, index + 1)

      %{
        up: if(previous && needs?(entry, previous.number), do: previous.name),
        down: if(following && needs?(following, entry.number), do: following.name)
      }
    end
  end

  defp needs?(entry, number), do: Enum.any?(entry.needs, &(&1.number == number))

  defp row(step, number, item, {plan, graph, numbers, flags}) do
    held_level = step.held_level || 0
    estimate = plan.estimates[step.skill_id]
    credit = item && item.skip_credit
    carry = credit_hours(estimate)

    already =
      base(graph, step.skill_id, 0, step.target_level) -
        base(graph, step.skill_id, held_level, step.target_level)

    %{
      skill: ref(graph, step.skill_id, step.skill_name),
      number: number,
      status: if(held_level > 0, do: :partial, else: :missing),
      auto?: step.auto_added,
      held: held_level,
      estimate?: held_level > 0 and flags[step.skill_id] != nil,
      held_source: if(held_level > 0, do: flags[step.skill_id]),
      target: step.target_level,
      needs_first: needs_first(graph, step.skill_id, numbers),
      helper: credit && helper(graph, credit, flags),
      saves: carry + already,
      already: already,
      zero: estimate.total + estimate.logged + carry + already,
      carry: carry,
      hours: estimate.total,
      reason: (item && item.reason) || step.reason
    }
  end

  defp credit_hours(%Estimate{credit: nil}), do: 0
  defp credit_hours(%Estimate{credit: credit}), do: credit.hours

  defp needs_first(graph, id, numbers) do
    for pre <- graph.hard |> Map.get(id, []) |> Enum.uniq(), n = numbers[pre] do
      graph |> ref(pre, nil) |> Map.put(:number, n)
    end
    |> Enum.sort_by(& &1.number)
  end

  defp helper(graph, credit, flags) do
    graph
    |> ref(credit.skill_id, credit.skill_name)
    |> Map.merge(%{
      level: credit.level,
      estimate?: flags[credit.skill_id] != nil,
      source: flags[credit.skill_id],
      percent: credit.percent,
      family: family(graph, credit.skill_id),
      basis: Map.get(credit, :basis, "generic"),
      verdict: Map.get(credit, :verdict),
      check_source: Map.get(credit, :check_source)
    })
  end

  defp family(graph, id) do
    case graph.skills[graph.parents[id]] do
      %{name: name} -> "#{name} family"
      nil -> kind_family(graph.skills[id])
    end
  end

  defp kind_family(%{kind: kind}) when not is_nil(kind),
    do: "#{kind |> to_string() |> String.capitalize()} family"

  defp kind_family(_skill), do: "Other family"

  defp base(graph, id, from, to) do
    hours = (graph.skills[id] && graph.skills[id].base_hours) || 0
    if from >= to, do: 0, else: Estimate.estimate(hours, from, to).base
  end

  defp ref(graph, id, fallback) do
    case Map.get(graph.skills, id) do
      nil ->
        %{
          skill_id: id,
          name: fallback || "Skill #{id}",
          icon: nil,
          kind: :practice,
          custom?: false
        }

      skill ->
        %{
          skill_id: id,
          name: skill.name,
          icon: skill.icon,
          kind: skill.kind,
          custom?: skill.learner_id != nil
        }
    end
  end

  defp estimate_flags(profile) do
    for %{level: level, confirmed: false} = row <- profile, level > 0, into: %{} do
      {row.skill_id, row.source}
    end
  end

  defp held_levels(profile) do
    profile
    |> Enum.filter(&(&1.level > 0))
    |> Enum.group_by(& &1.skill_id, & &1.level)
    |> Map.new(fn {id, levels} -> {id, Enum.max(levels)} end)
  end
end
