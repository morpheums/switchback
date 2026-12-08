defmodule Switchback.Paths.Versions do
  @moduledoc "Plan versions for `Switchback.Paths`: sync, versioned writes, history, restore and the change feed."

  import Ecto.Query

  alias Switchback.{Learners, Paths, Repo}
  alias Switchback.Learners.Scope
  alias Switchback.Paths.{PlanVersion, Sessions}
  alias Switchback.Planning.{Diff, Plan, Planner}

  @history_cap 100
  @default_history 20

  def current_with_version(%Scope{} = scope, opts \\ []),
    do: sync(scope, "plan changed", author: Keyword.get(opts, :author, :you))

  def clear_skip_check(%Scope{} = scope, skill_id),
    do: with_version(scope, fn -> Learners.clear_skip_check(scope, skill_id) end)

  def restore_skip_check(%Scope{} = scope, %Learners.SkipCheck{} = row),
    do: with_version(scope, fn -> Learners.restore_skip_check(scope, row) end)

  defp with_version(scope, write) do
    before = latest_number(scope)

    result =
      Repo.transact(
        fn ->
          with {:ok, value} <- write.(),
               {:ok, %{version: version}} <- sync(scope, "plan changed", broadcast: false) do
            {:ok, {value, version}}
          end
        end,
        mode: :immediate
      )

    with {:ok, {value, version}} <- result do
      if version.number > before, do: broadcast(scope, version)
      {:ok, value}
    end
  end

  defp latest_number(%Scope{learner: %{id: id}}),
    do: Repo.one(from v in PlanVersion, where: v.learner_id == ^id, select: max(v.number)) || 0

  defp sync(scope, cause, opts) do
    with {:ok, inputs} <- Paths.inputs(scope) do
      logged = Sessions.logged_minutes(scope)
      plan = Paths.build(inputs, logged)
      Paths.prune_waivers(scope, inputs, plan)
      baseline = if logged == %{}, do: plan, else: Paths.build(inputs, %{})
      store_and_broadcast(scope, plan, baseline, cause, opts)
    end
  end

  defp store_and_broadcast(scope, plan, baseline, cause, opts) do
    with {:ok, {version, previous, stored?}} <-
           store_if_changed(scope, baseline, cause, Keyword.get(opts, :author, :you)) do
      if stored? and Keyword.get(opts, :broadcast, true), do: broadcast(scope, version)
      {:ok, synced(plan, version, previous, baseline)}
    end
  end

  defp synced(plan, version, previous, baseline),
    do: %{
      plan: plan,
      version: version,
      diff: Diff.between(previous && previous.snapshot, baseline)
    }

  def store_version(%Scope{} = scope, %Plan{} = plan, cause, opts \\ []) do
    result =
      Repo.transact(
        fn -> insert_next(scope, plan, cause, Keyword.get(opts, :author, :you)) end,
        mode: :immediate
      )

    with {:ok, version} <- result do
      if Keyword.get(opts, :broadcast, true), do: broadcast(scope, version)
      {:ok, version}
    end
  end

  defp insert_next(%Scope{learner: %{id: id}} = scope, plan, cause, author) do
    Repo.insert(PlanVersion.build(id, latest_number(scope) + 1, plan, cause, author))
  end

  defp broadcast(scope, version),
    do: Phoenix.PubSub.broadcast(Switchback.PubSub, topic(scope), {:plan_changed, version})

  def versions(%Scope{} = scope, opts \\ []),
    do: recent_versions(scope, Keyword.get(opts, :limit, @history_cap))

  def stage_facts(%Scope{} = scope),
    do: %{profile?: Learners.has_profile?(scope), path?: has_path?(scope)}

  def has_path?(%Scope{learner: %{id: id}} = scope) do
    Learners.get_goal(scope) != nil and
      Repo.exists?(from v in PlanVersion, where: v.learner_id == ^id)
  end

  def list_versions(%Scope{} = scope, opts \\ []) do
    limit = Keyword.get(opts, :limit, @default_history)
    versions = recent_versions(scope, limit + 1)

    versions
    |> Enum.chunk_every(2, 1, [nil])
    |> Enum.take(limit)
    |> Enum.with_index()
    |> Enum.map(fn {[version, previous], index} ->
      %{
        version: version,
        diff: previous && Diff.between(previous.snapshot, version.snapshot),
        current?: index == 0
      }
    end)
  end

  def history(%Scope{} = scope) do
    for %{version: version, diff: diff, current?: current?} <- list_versions(scope) do
      %{number: version.number, note: history_note(version, diff), current?: current?}
    end
  end

  defp history_note(_version, nil), do: "First path from the gap analysis."

  defp history_note(%{cause: "Restored " <> _ = cause} = version, diff),
    do: "#{cause}. #{Diff.describe(diff, %{})} #{by(version.author)}"

  defp history_note(version, diff), do: "#{Diff.describe(diff, %{})} #{by(version.author)}"

  defp by(:coach), do: "By the coach."
  defp by(:editor), do: "By your coding agent."
  defp by(_you), do: "By you."

  def restore_version(%Scope{learner: %{id: id}} = scope, number) do
    with %PlanVersion{} = old <- Repo.get_by(PlanVersion, learner_id: id, number: number),
         {:ok, current} <- Paths.current(scope) do
      live = MapSet.new(current.steps, & &1.skill_id)
      order = old |> PlanVersion.restore() |> Map.fetch!(:snapshot) |> Map.fetch!(:steps)
      ids = for step <- order, step.skill_id in live, do: step.skill_id

      if ids == Enum.map(current.steps, & &1.skill_id),
        do: {:error, :no_change},
        else: apply_restore(scope, ids, number)
    else
      nil -> {:error, :not_found}
      {:error, _} = error -> error
    end
  end

  defp apply_restore(scope, ids, number) do
    result =
      Repo.transact(
        fn ->
          with {:ok, inputs} <- Paths.inputs(scope),
               waivers = restored_waivers(inputs, ids),
               {:ok, _learner} <-
                 Learners.set_order(scope, ids, Enum.map(waivers, &Tuple.to_list/1)),
               {:ok, %{version: version}} <- sync(scope, "Restored v#{number}", broadcast: false) do
            {:ok, version}
          end
        end,
        mode: :immediate
      )

    with {:ok, version} <- result do
      broadcast(scope, version)
      {:ok, version}
    end
  end

  defp restored_waivers(inputs, ids) do
    live =
      Planner.live_waivers(inputs.prefs.order_waivers, ids, inputs.graph)

    broken = Planner.broken_edges(ids, inputs.graph)
    Enum.filter(live, &(&1 in broken))
  end

  def subscribe(%Scope{} = scope), do: Phoenix.PubSub.subscribe(Switchback.PubSub, topic(scope))

  @doc false
  def path_change_since(_scope, nil), do: nil

  def path_change_since(scope, seen) do
    with [latest] <- recent_versions(scope, 1),
         [%{number: number} = before] when number < latest.number <- versions_before(scope, seen),
         diff = Diff.between(before.snapshot, latest.snapshot),
         false <- Diff.empty?(diff) do
      diff
    else
      _ -> nil
    end
  end

  defp versions_before(%Scope{learner: %{id: id}}, seen) do
    from(v in PlanVersion,
      where: v.learner_id == ^id and v.inserted_at <= ^seen,
      order_by: [desc: v.number],
      limit: 1
    )
    |> Repo.all()
    |> Enum.map(&PlanVersion.restore/1)
  end

  defp topic(%Scope{learner: %{id: id}}), do: "learner:#{id}:plan"

  # An immediate transaction takes SQLite's write lock before the read, so no writer can slip in between.
  defp store_if_changed(scope, plan, cause, author) do
    Repo.transact(fn -> compare_and_store(scope, plan, cause, author) end, mode: :immediate)
  end

  defp compare_and_store(scope, plan, cause, author) do
    case recent_versions(scope, 2) do
      [] ->
        with {:ok, version} <- insert_next(scope, plan, "first plan", author),
             do: {:ok, {version, nil, true}}

      [latest | rest] ->
        if PlanVersion.comparable(plan) == PlanVersion.comparable(latest.snapshot),
          do: {:ok, {latest, List.first(rest), false}},
          else: insert_changed(scope, plan, cause, author, latest)
    end
  end

  defp insert_changed(scope, plan, cause, author, latest) do
    with {:ok, version} <- insert_next(scope, plan, cause, author),
         do: {:ok, {version, latest, true}}
  end

  defp recent_versions(%Scope{learner: %{id: id}}, limit) do
    from(v in PlanVersion,
      where: v.learner_id == ^id,
      order_by: [desc: v.number],
      limit: ^limit
    )
    |> Repo.all()
    |> Enum.map(&PlanVersion.restore/1)
  end
end
