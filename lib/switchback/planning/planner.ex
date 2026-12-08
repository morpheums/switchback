defmodule Switchback.Planning.Planner do
  @moduledoc """
  Orders gap items into a path, gives each step its reason, and classifies requested moves.

  Order: hard prerequisites first, then recommended order, then the learner's preferences.
  A waiver `{dependent, prerequisite}` drops that one recommended edge (an insisted move);
  hard prerequisites are never waived. A step already at its target takes the best rank of the
  steps that wait for it, so it never holds back a step the learner moved ahead of it.
  Among skills still tied, the lower skill id goes first, so the same input always gives the
  same plan whatever order the items arrive in. A hard cycle in the data is broken at the
  skill with the best preference rank, then lowest id, and that step's reason says so.
  Pure: no Repo and no HTTP.
  """

  alias Switchback.Planning.{GapItem, Step}
  alias Switchback.Skills.Graph

  @unranked 1_000_000

  @type move ::
          :allowed
          | {:refused, [map()], [map()]}
          | {:pushback, String.t(), map()}
          | {:error, :not_in_path}

  @doc """
  Steps for the items, in order, numbered from 1.

      iex> alias Switchback.Skills.{Graph, Skill}
      iex> alias Switchback.Planning.{GapItem, Planner}
      iex> graph = %Graph{
      ...>   skills: %{1 => %Skill{id: 1, name: "Phoenix"}, 2 => %Skill{id: 2, name: "OTP"}},
      ...>   hard: %{1 => [2]}, recommended: %{}, transfers: [], parents: %{}
      ...> }
      iex> items = for {id, name} <- [{1, "Phoenix"}, {2, "OTP"}], do:
      ...>   %GapItem{skill_id: id, skill_name: name, held_level: 0, target_level: 3, status: :missing}
      iex> Enum.map(Planner.plan(items, graph, []), &{&1.skill_name, &1.reason})
      [{"OTP", "Nothing else in your path has to come before it"}, {"Phoenix", "After OTP, which it needs"}]
  """
  @spec plan([GapItem.t()], Graph.t(), [pos_integer()], [{pos_integer(), pos_integer()}]) ::
          [Step.t()]
  def plan(items, %Graph{} = graph, preferences, waivers \\ []) do
    by_id = items |> Enum.sort_by(& &1.skill_id) |> Map.new(&{&1.skill_id, &1})
    ids = by_id |> Map.keys() |> Enum.sort()
    ranks = ranks(preferences)
    hard = in_path(graph.hard, ids)
    soft = graph.recommended |> waive(waivers) |> in_path(ids)
    finished = for {id, item} <- by_id, item.held_level >= item.target_level, do: id

    ids
    |> order(hard, soft, lift(ranks, finished, hard, soft), [], MapSet.new())
    |> Enum.with_index(1)
    |> Enum.map(fn {{id, cycle?}, position} ->
      item = Map.fetch!(by_id, id)
      reason = reason(item, id, cycle?, hard, soft, ranks, graph)

      %Step{
        skill_id: id,
        skill_name: item.skill_name || skill_name(graph, id),
        position: position,
        held_level: item.held_level,
        target_level: item.target_level,
        auto_added: item.auto_added,
        reason: reason
      }
    end)
  end

  @doc """
  Classifies moving `skill_id` to `new_position` (1-based, clamped to the path).

  Returns `:allowed`, `{:refused, chain, routes}` against a hard prerequisite, where `chain`
  runs from the dependent skill to its prerequisite and `routes` are the legitimate ways out,
  or `{:pushback, reason, alternative}` against a recommended order. With `insist: true` a
  recommended-order pushback is complied with; a hard refusal never is. Only open steps count:
  a step already at its target never refuses or pushes back a move, though a hard chain may
  pass through one, as the planner's order does.
  """
  @spec classify_move([Step.t()], pos_integer(), integer(), Graph.t(), keyword()) :: move()
  def classify_move(steps, skill_id, new_position, %Graph{} = graph, opts \\ []) do
    if Enum.any?(steps, &(&1.skill_id == skill_id)) do
      moved = steps |> move(skill_id, new_position) |> Enum.map(& &1.skill_id)
      open = for s <- steps, Step.open?(s), do: s.skill_id
      hard = in_path(graph.hard, Enum.map(steps, & &1.skill_id))
      insist? = Keyword.get(opts, :insist, false)

      case hard_violation(Enum.filter(moved, &(&1 in open)), skill_id, hard) do
        nil when insist? -> :allowed
        nil -> recommended(moved, skill_id, in_path(graph.recommended, open), graph)
        chain -> {:refused, chain_data(chain, graph), routes(chain, graph)}
      end
    else
      {:error, :not_in_path}
    end
  end

  @doc "The waivers whose recommended edge still exists between two skills in `skill_ids`."
  @spec live_waivers([{pos_integer(), pos_integer()}], [pos_integer()], Graph.t()) ::
          [{pos_integer(), pos_integer()}]
  def live_waivers(waivers, skill_ids, %Graph{} = graph) do
    Enum.filter(waivers, fn {dependent, prerequisite} ->
      dependent in skill_ids and prerequisite in skill_ids and
        prerequisite in Map.get(graph.recommended, dependent, [])
    end)
  end

  @doc "Recommended edges `{dependent, prerequisite}` that `order` puts the wrong way round."
  @spec broken_edges([pos_integer()], Graph.t()) :: [{pos_integer(), pos_integer()}]
  def broken_edges(order, %Graph{} = graph) do
    index = order |> Enum.with_index() |> Map.new()

    for dependent <- order,
        prerequisite <- graph.recommended |> Map.get(dependent, []) |> Enum.sort(),
        Map.has_key?(index, prerequisite),
        index[dependent] < index[prerequisite],
        do: {dependent, prerequisite}
  end

  @doc "Moves a step to `new_position` and renumbers; the step's reason says the learner chose it."
  @spec move([Step.t()], pos_integer(), integer()) :: [Step.t()]
  def move(steps, skill_id, new_position) do
    {[step], rest} = Enum.split_with(steps, &(&1.skill_id == skill_id))
    index = new_position |> max(1) |> min(length(steps)) |> Kernel.-(1)

    rest
    |> List.insert_at(index, %{step | reason: "You moved it here"})
    |> Enum.with_index(1)
    |> Enum.map(fn {s, position} -> %{s | position: position} end)
  end

  defp waive(edges, waivers) do
    Enum.reduce(waivers, edges, fn {dependent, prerequisite}, acc ->
      Map.update(acc, dependent, [], &List.delete(&1, prerequisite))
    end)
  end

  defp ranks(preferences) do
    preferences |> Enum.with_index() |> Enum.reverse() |> Map.new()
  end

  defp rank(ranks, id), do: Map.get(ranks, id, @unranked)

  defp lift(ranks, finished, hard, soft) do
    waiting =
      for {id, prereqs} <- Map.merge(hard, soft, fn _id, a, b -> a ++ b end),
          pre <- prereqs,
          reduce: %{} do
        acc -> Map.update(acc, pre, [id], &[id | &1])
      end

    Map.merge(ranks, Map.new(finished, &{&1, best_rank(&1, waiting, ranks)}))
  end

  defp best_rank(id, waiting, ranks) do
    [id]
    |> reach(waiting, MapSet.new())
    |> Enum.map(&rank(ranks, &1))
    |> Enum.min()
  end

  defp reach([], _waiting, seen), do: seen

  defp reach([id | rest], waiting, seen) do
    if MapSet.member?(seen, id),
      do: reach(rest, waiting, seen),
      else: reach(Map.get(waiting, id, []) ++ rest, waiting, MapSet.put(seen, id))
  end

  defp in_path(edges, ids) do
    set = MapSet.new(ids)

    Map.new(ids, fn id ->
      prereqs = edges |> Map.get(id, []) |> Enum.filter(&(&1 != id and MapSet.member?(set, &1)))
      {id, prereqs |> Enum.uniq() |> Enum.sort()}
    end)
  end

  defp order([], _hard, _soft, _ranks, acc, _placed), do: Enum.reverse(acc)

  defp order(remaining, hard, soft, ranks, acc, placed) do
    ready = Enum.filter(remaining, &placed?(hard[&1], placed))

    {pool, cycle?} =
      case ready do
        [] -> {remaining, true}
        _ -> {preferred(ready, soft, placed), false}
      end

    next = Enum.min_by(pool, &{rank(ranks, &1), &1})

    order(
      List.delete(remaining, next),
      hard,
      soft,
      ranks,
      [{next, cycle?} | acc],
      MapSet.put(placed, next)
    )
  end

  defp preferred(ready, soft, placed) do
    case Enum.filter(ready, &placed?(soft[&1], placed)) do
      [] -> ready
      following -> following
    end
  end

  defp placed?(prereqs, placed), do: Enum.all?(prereqs, &MapSet.member?(placed, &1))

  defp reason(item, id, cycle?, hard, soft, ranks, graph) do
    parts =
      if cycle? do
        ["Its prerequisites loop back on it, so it goes by your order, then by id"]
      else
        [
          list_reason("After ", hard[id], ", which it needs", graph),
          list_reason("After ", soft[id], ", which is recommended first", graph),
          if(rank(ranks, id) < @unranked, do: "You asked for it early")
        ]
      end

    case Enum.reject(parts, &is_nil/1) do
      [] -> lead(item, "Nothing else in your path has to come before it")
      found -> lead(item, Enum.join(found, "; "))
    end
  end

  defp lead(%GapItem{auto_added: true, reason: lead}, text) when is_binary(lead),
    do: "#{lead}. #{text}"

  defp lead(_item, text), do: text

  defp list_reason(_prefix, [], _suffix, _graph), do: nil

  defp list_reason(prefix, ids, suffix, graph),
    do: prefix <> Enum.map_join(ids, ", ", &skill_name(graph, &1)) <> suffix

  defp skill_name(graph, id) do
    case Map.fetch(graph.skills, id) do
      {:ok, %{name: name}} when is_binary(name) -> name
      _ -> "skill #{id}"
    end
  end

  defp hard_violation(order, skill_id, hard) do
    case Enum.split_while(order, &(&1 != skill_id)) do
      {_order, []} ->
        nil

      {before, [_ | after_]} ->
        Enum.find_value(order -- [skill_id], fn other ->
          cond do
            other in after_ -> follow(hard, skill_id, other)
            other in before -> follow(hard, other, skill_id)
          end
        end)
    end
  end

  defp follow(edges, from, to), do: follow(edges, [[from]], to, MapSet.new([from]))

  defp follow(_edges, [], _to, _seen), do: nil

  defp follow(edges, [[node | _] = path | queue], to, seen) do
    next = edges |> Map.get(node, []) |> Enum.sort() |> Enum.reject(&MapSet.member?(seen, &1))

    if to in next do
      Enum.reverse([to | path])
    else
      paths = Enum.map(next, &[&1 | path])
      follow(edges, queue ++ paths, to, Enum.reduce(next, seen, &MapSet.put(&2, &1)))
    end
  end

  defp chain_data(chain, graph),
    do: Enum.map(chain, &%{skill_id: &1, name: skill_name(graph, &1)})

  defp routes(chain, graph) do
    dependent = hd(chain)
    prerequisite = List.last(chain)

    [
      %{action: :mark_known, skill_id: prerequisite, skill_name: skill_name(graph, prerequisite)},
      %{action: :drop_skill, skill_id: dependent, skill_name: skill_name(graph, dependent)}
    ]
  end

  defp recommended(order, skill_id, soft, graph) do
    index = Enum.find_index(order, &(&1 == skill_id))
    rest = List.delete(order, skill_id)
    {before, after_} = Enum.split(order, index)
    after_ = tl(after_)

    late = Enum.filter(Map.get(soft, skill_id, []), &(&1 in after_))
    early = Enum.filter(before, &(skill_id in Map.get(soft, &1, [])))

    cond do
      late != [] ->
        prerequisite = Enum.max_by(late, &Enum.find_index(rest, fn id -> id == &1 end))
        position = Enum.find_index(rest, &(&1 == prerequisite)) + 2
        pushback(skill_id, prerequisite, position, graph, :needs)

      early != [] ->
        dependent = Enum.min_by(early, &Enum.find_index(rest, fn id -> id == &1 end))
        position = Enum.find_index(rest, &(&1 == dependent)) + 1
        pushback(skill_id, dependent, position, graph, :feeds)

      true ->
        :allowed
    end
  end

  defp pushback(skill_id, other, position, graph, kind) do
    me = skill_name(graph, skill_id)
    them = skill_name(graph, other)

    reason =
      case kind do
        :needs -> "#{me} is recommended after #{them}; it builds on it"
        :feeds -> "#{them} is recommended after #{me}, and this puts #{me} behind it"
      end

    alternative = %{
      skill_id: skill_id,
      position: position,
      text: "Put #{me} at position #{position} instead"
    }

    {:pushback, reason, alternative}
  end
end
