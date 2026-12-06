defmodule Switchback.Planning.Diff do
  @moduledoc """
  What changed between two plans: steps kept, added, removed and moved, and why.

  Entries are maps with `:skill_id`, `:skill_name`, `:from`, `:to` (positions, nil when
  absent on that side) and `:reason` (nil for kept steps). Kept, added and moved are in new
  position order, removed in old position order. A step is moved only when its order
  relative to the other surviving steps changed, so removing one step does not move the rest.
  """

  alias Switchback.Planning.{Plan, Step}

  defstruct kept: [],
            added: [],
            removed: [],
            moved: [],
            finish_shift_days: nil,
            hours_delta: 0

  @type entry :: %{
          skill_id: pos_integer(),
          skill_name: String.t() | nil,
          from: pos_integer() | nil,
          to: pos_integer() | nil,
          reason: String.t() | nil
        }
  @type t :: %__MODULE__{
          kept: [entry()],
          added: [entry()],
          removed: [entry()],
          moved: [entry()],
          finish_shift_days: integer() | nil,
          hours_delta: integer()
        }

  @doc """
  Diffs `old` (nil for a first plan) against `new`.

      iex> alias Switchback.Planning.{Diff, Plan, Step}
      iex> step = fn id, pos -> %Step{skill_id: id, skill_name: "S\#{id}", position: pos, reason: "r"} end
      iex> old = %Plan{steps: [step.(1, 1), step.(2, 2)], finish_date: ~D[2027-01-10], total_hours: 10}
      iex> new = %Plan{steps: [step.(1, 1), step.(3, 2)], finish_date: ~D[2027-01-12], total_hours: 12}
      iex> diff = Diff.between(old, new)
      iex> {Enum.map(diff.kept, & &1.skill_id), Enum.map(diff.added, & &1.skill_id), Enum.map(diff.removed, & &1.skill_id)}
      {[1], [3], [2]}
      iex> {diff.finish_shift_days, diff.hours_delta}
      {2, 2}

  A swap is reported as moves, with the positions:

      iex> alias Switchback.Planning.{Diff, Plan, Step}
      iex> step = fn id, pos -> %Step{skill_id: id, skill_name: "S\#{id}", position: pos, reason: "r"} end
      iex> old = %Plan{steps: [step.(1, 1), step.(2, 2)]}
      iex> new = %Plan{steps: [step.(2, 1), step.(1, 2)]}
      iex> Enum.map(Diff.between(old, new).moved, &{&1.skill_id, &1.from, &1.to})
      [{2, 2, 1}, {1, 1, 2}]

  Equal plans give an empty diff:

      iex> alias Switchback.Planning.{Diff, Plan, Step}
      iex> plan = %Plan{steps: [%Step{skill_id: 1, skill_name: "S1", position: 1, reason: "r"}]}
      iex> Diff.empty?(Diff.between(plan, plan))
      true
  """
  @spec between(Plan.t() | nil, Plan.t()) :: t()
  def between(old, %Plan{} = new) do
    old_steps = if old, do: sorted(old.steps), else: []
    new_steps = sorted(new.steps)
    old_by_id = Map.new(old_steps, &{&1.skill_id, &1})
    new_ids = MapSet.new(new_steps, & &1.skill_id)

    survivors = Enum.filter(old_steps, &MapSet.member?(new_ids, &1.skill_id))
    old_rank = survivors |> Enum.with_index() |> Map.new(fn {s, i} -> {s.skill_id, i} end)

    new_rank =
      new_steps
      |> Enum.filter(&Map.has_key?(old_by_id, &1.skill_id))
      |> Enum.with_index()
      |> Map.new(fn {s, i} -> {s.skill_id, i} end)

    {kept, added, moved} =
      Enum.reduce(new_steps, {[], [], []}, fn step, {k, a, m} ->
        case Map.fetch(old_by_id, step.skill_id) do
          :error ->
            {k, [entry(nil, step, added_reason(step)) | a], m}

          {:ok, prev} ->
            classify(prev, step, old_rank, new_rank, {k, a, m})
        end
      end)

    removed =
      old_steps
      |> Enum.reject(&MapSet.member?(new_ids, &1.skill_id))
      |> Enum.map(&entry(&1, nil, removed_reason(&1, new)))

    %__MODULE__{
      kept: Enum.reverse(kept),
      added: Enum.reverse(added),
      removed: removed,
      moved: Enum.reverse(moved),
      finish_shift_days: finish_shift(old, new),
      hours_delta: new.total_hours - if(old, do: old.total_hours, else: 0)
    }
  end

  @doc "What a diff did, as a sentence; moved steps use `numbers` (skill id to step number) when known."
  @spec describe(t(), map()) :: String.t()
  def describe(%__MODULE__{} = diff, numbers) do
    parts =
      Enum.map(diff.moved, &"#{&1.skill_name} moved to step #{numbers[&1.skill_id] || &1.to}") ++
        Enum.map(diff.added, &"#{&1.skill_name} added") ++
        Enum.map(diff.removed, &"#{&1.skill_name} removed")

    case parts do
      [] -> "the hours changed."
      parts -> Enum.join(parts, ", ") <> "."
    end
  end

  @doc "True when nothing was added, removed or moved and the finish date and hours are unchanged."
  @spec empty?(t()) :: boolean()
  def empty?(%__MODULE__{} = d) do
    d.added == [] and d.removed == [] and d.moved == [] and d.hours_delta == 0 and
      d.finish_shift_days in [nil, 0]
  end

  defp classify(prev, step, old_rank, new_rank, {k, a, m}) do
    id = step.skill_id

    cond do
      old_rank[id] == new_rank[id] -> {[entry(prev, step, nil) | k], a, m}
      new_rank[id] < old_rank[id] -> {k, a, [entry(prev, step, moved_reason(:earlier)) | m]}
      true -> {k, a, [entry(prev, step, moved_reason(:later)) | m]}
    end
  end

  defp sorted(steps), do: Enum.sort_by(steps, & &1.position)

  defp entry(old, new, reason) do
    ref = new || old

    %{
      skill_id: ref.skill_id,
      skill_name: ref.skill_name,
      from: old && old.position,
      to: new && new.position,
      reason: reason
    }
  end

  defp added_reason(%Step{auto_added: true}), do: "added because another skill now needs it"
  defp added_reason(%Step{}), do: "added because your goal now includes it"

  defp removed_reason(%Step{skill_id: id}, new) do
    held = Enum.find(new.gap_items, &(&1.skill_id == id and &1.status == :held))

    if held,
      do: "removed: you already know it at level #{held.held_level}",
      else: "removed: your goal no longer needs it"
  end

  defp moved_reason(direction),
    do: "moved #{direction}: your order or the prerequisites changed"

  defp finish_shift(%Plan{finish_date: %Date{} = o}, %Plan{finish_date: %Date{} = n}),
    do: Date.diff(n, o)

  defp finish_shift(_, _), do: nil
end
