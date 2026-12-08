defmodule Switchback.Paths do
  @moduledoc "Loads one learner's data through the contexts and plans their path."

  import Ecto.Query

  require Logger

  alias Switchback.{Clock, Learners, Planning, Repo, Skills}
  alias Switchback.Learners.Scope
  alias Switchback.Paths.{PlanVersion, SessionLog, StudyDays}
  alias Switchback.Planning.{Diff, Layout, Plan, Planner, Step}

  @known_level 3
  @plain_icon %{icon: nil, kind: :practice, custom?: false}

  @doc "The learner's current plan, or `{:error, :no_goal}` when they have no goal. Stores nothing."
  @spec current(Scope.t()) :: {:ok, Planning.Plan.t()} | {:error, :no_goal}
  def current(%Scope{} = scope) do
    with {:ok, inputs} <- inputs(scope) do
      {:ok, build(inputs, logged_minutes(scope))}
    end
  end

  @doc "The route rows for `plan`, built against the learner's visible skills and profile."
  @spec route(Scope.t(), Plan.t()) :: Layout.t()
  def route(%Scope{} = scope, %Plan{} = plan),
    do: Layout.build(plan, Skills.graph(scope), Learners.list_profile(scope))

  @doc "The schedule slots still to learn: steps already at target are left out."
  @spec path_steps(Planning.Plan.t()) :: [struct()]
  def path_steps(plan), do: Layout.open_slots(plan)

  @doc """
  The current plan with its stored version and the diff to the version before it.

  Versions snapshot the plan without logged progress, so studying is not a path change; a
  new one is stored (and broadcast) only when that differs from the latest. The diff is
  against the previous version, nil on the first. `author:` (default `:you`) is recorded on a new version.
  """
  @spec current_with_version(Scope.t(), keyword()) ::
          {:ok, %{plan: Plan.t(), version: PlanVersion.t(), diff: Diff.t()}}
          | {:error, :no_goal | Ecto.Changeset.t()}
  def current_with_version(%Scope{} = scope, opts \\ []),
    do: sync(scope, "plan changed", true, Keyword.get(opts, :author, :you))

  @doc """
  Clears the learner's check for `skill_id` and stores the resulting plan version, in one transaction.

  Returns the deleted check, so Undo can put it back; nothing changes on an error.
  """
  @spec clear_skip_check(Scope.t(), integer()) ::
          {:ok, Learners.SkipCheck.t()} | {:error, :not_found | :no_goal | term()}
  def clear_skip_check(%Scope{} = scope, skill_id),
    do: with_version(scope, fn -> Learners.clear_skip_check(scope, skill_id) end)

  @doc "Puts back a check `clear_skip_check/2` returned and stores the resulting plan version, in one transaction."
  @spec restore_skip_check(Scope.t(), Learners.SkipCheck.t()) ::
          {:ok, Learners.SkipCheck.t()}
          | {:error, Ecto.Changeset.t() | :unknown_skill | :no_goal | term()}
  def restore_skip_check(%Scope{} = scope, %Learners.SkipCheck{} = row),
    do: with_version(scope, fn -> Learners.restore_skip_check(scope, row) end)

  defp with_version(scope, write) do
    before = latest_number(scope)

    result =
      Repo.transact(
        fn ->
          with {:ok, value} <- write.(),
               {:ok, %{version: version}} <- sync(scope, "plan changed", false) do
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

  defp sync(scope, cause, broadcast?, author \\ :you) do
    with {:ok, inputs} <- inputs(scope) do
      logged = logged_minutes(scope)
      plan = build(inputs, logged)
      prune_waivers(scope, inputs, plan)
      baseline = if logged == %{}, do: plan, else: build(inputs, %{})
      store_and_broadcast(scope, plan, baseline, {cause, author}, broadcast?)
    end
  end

  defp store_and_broadcast(scope, plan, baseline, {cause, author}, broadcast?) do
    with {:ok, {version, previous, stored?}} <-
           store_if_changed(scope, baseline, cause, author) do
      if stored? and broadcast?, do: broadcast(scope, version)
      {:ok, synced(plan, version, previous, baseline)}
    end
  end

  defp synced(plan, version, previous, baseline),
    do: %{
      plan: plan,
      version: version,
      diff: Diff.between(previous && previous.snapshot, baseline)
    }

  defp inputs(%Scope{} = scope) do
    case Learners.get_goal(scope) do
      nil ->
        {:error, :no_goal}

      goal ->
        learner = Learners.refresh_learner(scope)

        {:ok,
         %{
           profile: Learners.list_profile(scope),
           goal: %{skills: Learners.list_goal_skills(scope), target_stack: goal.target_stack},
           graph: Skills.graph(scope),
           prefs: %{
             minutes_per_day: learner.minutes_per_day,
             weekdays: learner.weekdays,
             order_preferences: learner.order_preferences,
             order_waivers: Enum.map(learner.order_waivers, &List.to_tuple/1),
             home_stack: learner.home_stack,
             skip_checks:
               Map.new(
                 Learners.list_skip_checks(scope),
                 &{&1.skill_id, %{verdict: &1.verdict, source: &1.source}}
               )
           }
         }}
    end
  end

  defp build(inputs, logged) do
    prefs = Map.put(inputs.prefs, :logged_minutes, logged)
    Planning.plan(inputs.profile, inputs.goal, inputs.graph, prefs, Clock.today())
  end

  @doc """
  Moves a step to `position` after the rule check the coach uses.

  A free move, or a recommended-order move with `insist?`, is stored as the learner's order
  preferences and returns the new plan. An insisted move also records a waiver for each
  recommended edge it breaks, so the planner honours it; this is the only writer of waivers. A hard-prerequisite move is refused with its chain and
  routes, and a recommended-order move is pushed back; neither stores anything.
  """
  @spec reorder(Scope.t(), pos_integer(), integer(), boolean()) ::
          {:ok, Plan.t()}
          | {:refused, [map()], [map()]}
          | {:pushback, String.t(), map()}
          | {:error, :no_goal | :not_in_path | :unknown_skill}
  def reorder(%Scope{} = scope, skill_id, position, insist? \\ false) do
    with {:ok, inputs} <- inputs(scope) do
      plan = build(inputs, logged_minutes(scope))

      case Planner.classify_move(plan.steps, skill_id, position, inputs.graph, insist: insist?) do
        :allowed -> apply_move(scope, inputs, plan, {skill_id, position}, insist?)
        other -> other
      end
    end
  end

  @doc "The refusal for moving `skill_id` against a hard prerequisite; `chain` runs dependent first."
  @spec refusal_text([map()], pos_integer()) :: String.t()
  def refusal_text(chain, skill_id) do
    dependent = hd(chain)
    prerequisite = List.last(chain)

    if dependent.skill_id == skill_id do
      "#{dependent.name} needs #{prerequisite.name} first. That is a hard prerequisite, so #{dependent.name} can't move ahead of #{prerequisite.name}. To start #{dependent.name} sooner, move other steps after it."
    else
      "#{prerequisite.name} has to come before #{dependent.name}. That is a hard prerequisite, so #{prerequisite.name} can't move behind #{dependent.name}. To move #{prerequisite.name} later, move #{dependent.name} after it first."
    end
  end

  @doc "The button text for a refusal route."
  @spec route_label(map()) :: String.t()
  def route_label(%{action: :mark_known, skill_name: name}), do: "I already know #{name}"
  def route_label(%{action: :drop_skill, skill_name: name}), do: "Drop #{name} from my goal"

  @doc "Takes a refusal route: marks the prerequisite as known, or drops the dependent skill."
  @spec take_route(Scope.t(), map()) :: :ok | {:error, term()}
  def take_route(%Scope{} = scope, %{action: :mark_known, skill_id: skill_id}) do
    level =
      Enum.find_value(Learners.list_goal_skills(scope), @known_level, fn g ->
        g.skill_id == skill_id && g.target_level
      end)

    case Learners.put_profile_skill(scope, %{skill_id: skill_id, level: level}, confirm: true) do
      {:ok, _row} -> :ok
      {:error, _} = error -> error
    end
  end

  def take_route(%Scope{} = scope, %{action: :drop_skill, skill_id: skill_id}) do
    case Learners.remove_goal_skill(scope, skill_id) do
      {:ok, _row} -> :ok
      {:error, _} = error -> error
    end
  end

  defp apply_move(scope, inputs, plan, {skill_id, position}, insist?) do
    ids = plan.steps |> Planner.move(skill_id, position) |> Enum.map(& &1.skill_id)
    existing = live_waivers(inputs, plan)
    candidates = if insist?, do: existing ++ edges_of(skill_id, ids, inputs.graph), else: existing
    waivers = ids |> Planner.broken_edges(inputs.graph) |> Enum.filter(&(&1 in candidates))

    with {:ok, _learner} <- Learners.set_order(scope, ids, Enum.map(waivers, &Tuple.to_list/1)),
         do: current(scope)
  end

  defp edges_of(skill_id, ids, graph),
    do: ids |> Planner.broken_edges(graph) |> Enum.filter(&(skill_id in Tuple.to_list(&1)))

  defp live_waivers(inputs, plan),
    do:
      Planner.live_waivers(
        inputs.prefs.order_waivers,
        Enum.map(plan.steps, & &1.skill_id),
        inputs.graph
      )

  defp prune_waivers(scope, inputs, plan) do
    live = live_waivers(inputs, plan)

    if live != inputs.prefs.order_waivers do
      scope
      |> Learners.set_order(inputs.prefs.order_preferences, Enum.map(live, &Tuple.to_list/1))
      |> log_prune_failure()
    end
  rescue
    error in Exqlite.Error -> log_prune_failure({:error, error})
  end

  defp log_prune_failure({:ok, _learner}), do: :ok

  # The kind only: a message can quote the learner's words.
  defp log_prune_failure({:error, reason}) do
    kind = if is_struct(reason), do: reason.__struct__, else: reason
    Logger.warning("stale waivers not pruned: #{inspect(kind)}")
  end

  @doc "The plan as it would be with `attrs` (`:minutes_per_day`, `:weekdays`) in place of the saved budget."
  @spec preview(Scope.t(), map()) :: {:ok, Plan.t()} | {:error, :no_goal}
  def preview(%Scope{} = scope, attrs) when is_map(attrs) do
    with {:ok, inputs} <- inputs(scope) do
      changes =
        attrs |> Map.take([:minutes_per_day, :weekdays]) |> Map.reject(&(&1 == {:weekdays, []}))

      prefs = Map.merge(inputs.prefs, changes)
      {:ok, build(%{inputs | prefs: prefs}, logged_minutes(scope))}
    end
  end

  @doc "The plan as it would be with one goal skill at `level`; the saved target is untouched."
  @spec preview_target(Scope.t(), pos_integer(), 1..5) ::
          {:ok, Plan.t()} | {:error, :no_goal | :not_in_goal}
  def preview_target(%Scope{} = scope, skill_id, level) do
    with {:ok, inputs} <- inputs(scope),
         true <-
           Enum.any?(inputs.goal.skills, &(&1.skill_id == skill_id)) || {:error, :not_in_goal} do
      skills =
        Enum.map(
          inputs.goal.skills,
          &if(&1.skill_id == skill_id, do: %{&1 | target_level: level}, else: &1)
        )

      {:ok, build(put_in(inputs.goal.skills, skills), logged_minutes(scope))}
    end
  end

  @doc "The plan as it would be once `skill_id` is marked done, as `complete_step/2` would leave it; nothing is stored."
  @spec preview_completion(Scope.t(), pos_integer()) ::
          {:ok, Plan.t()} | {:error, :no_goal | :not_a_step}
  def preview_completion(%Scope{} = scope, skill_id) do
    with {:ok, inputs} <- inputs(scope),
         {:ok, plan} <- current(scope),
         %Step{} = step <- Enum.find(plan.steps, &(&1.skill_id == skill_id)) do
      level = completion_level(step)

      profile =
        case Enum.split_with(inputs.profile, &(&1.skill_id == skill_id)) do
          {[], rest} ->
            [%Learners.ProfileSkill{skill_id: skill_id, level: level, confirmed: true} | rest]

          {held, rest} ->
            Enum.map(held, &%{&1 | level: level, confirmed: true}) ++ rest
        end

      {:ok, build(%{inputs | profile: profile}, logged_minutes(scope))}
    else
      nil -> {:error, :not_a_step}
      {:error, _} = error -> error
    end
  end

  @doc "Hours and finish date now and with `skill_id` at `level`, as `{now, with_change}` pairs; nothing is stored."
  @spec target_impact(Scope.t(), pos_integer(), 1..5) ::
          {:ok, %{hours: {integer(), integer()}, finish: {Date.t() | nil, Date.t() | nil}}}
          | {:error, :no_goal | :not_in_goal}
  def target_impact(%Scope{} = scope, skill_id, level) do
    with {:ok, now} <- current(scope),
         {:ok, then} <- preview_target(scope, skill_id, level) do
      {:ok,
       %{
         hours: {now.total_hours, then.total_hours},
         finish: {now.finish_date, then.finish_date}
       }}
    end
  end

  @doc """
  Stores `plan` as the learner's next version and broadcasts it.

  Pass `broadcast: false` when the caller is inside its own transaction and broadcasts after it commits.
  """
  @spec store_version(Scope.t(), Plan.t(), String.t(), keyword()) ::
          {:ok, PlanVersion.t()} | {:error, Ecto.Changeset.t()}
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

  @history_cap 100
  @default_history 20

  @doc "The learner's newest stored versions, newest first; `:limit` defaults to #{@history_cap}."
  @spec versions(Scope.t(), keyword()) :: [PlanVersion.t()]
  def versions(%Scope{} = scope, opts \\ []),
    do: recent_versions(scope, Keyword.get(opts, :limit, @history_cap))

  @doc "Whether the learner has a profile and a stored path: the facts the shell's stage marks come from."
  @spec stage_facts(Scope.t()) :: %{profile?: boolean(), path?: boolean()}
  def stage_facts(%Scope{} = scope),
    do: %{profile?: Learners.has_profile?(scope), path?: has_path?(scope)}

  @doc "Whether the learner has a goal and a stored path."
  @spec has_path?(Scope.t()) :: boolean()
  def has_path?(%Scope{learner: %{id: id}} = scope) do
    Learners.get_goal(scope) != nil and
      Repo.exists?(from v in PlanVersion, where: v.learner_id == ^id)
  end

  @doc """
  The learner's stored versions, newest first, each with the diff to the version before it.

  Entries are `%{version:, diff:, current?:}`; `diff` is nil for the first version. `:limit`
  (default #{@default_history}) bounds how many are shown; one more is read so the oldest shown
  still has its diff.
  """
  @spec list_versions(Scope.t(), keyword()) :: [
          %{version: PlanVersion.t(), diff: Diff.t() | nil, current?: boolean()}
        ]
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

  @doc "The version history as `%{number:, note:, current?:}`, newest first; the note says what changed."
  @spec history(Scope.t()) :: [%{number: pos_integer(), note: String.t(), current?: boolean()}]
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

  @doc "The finish date at the other daily budget (40 minutes, or 20 when the budget is 40), or nil without a goal."
  @spec alternative_budget(Scope.t()) :: %{minutes: pos_integer(), finish: Date.t() | nil} | nil
  def alternative_budget(%Scope{} = scope) do
    minutes = if Learners.refresh_learner(scope).minutes_per_day == 40, do: 20, else: 40

    case preview(scope, %{minutes_per_day: minutes}) do
      {:ok, plan} -> %{minutes: minutes, finish: plan.finish_date}
      _ -> nil
    end
  end

  @doc """
  Puts an older version's step order back and stores the result as a new version.

  The new version's cause is `"Restored v<number>"`. `{:error, :no_change}` when the path
  already matches, `{:error, :not_found}` when the learner has no such version. Steps no
  longer in the goal are dropped from the order. The learner's current insisted waivers are
  kept for the edges the restored order still breaks.
  """
  @spec restore_version(Scope.t(), pos_integer()) ::
          {:ok, PlanVersion.t()} | {:error, :not_found | :no_change | :no_goal | term()}
  def restore_version(%Scope{learner: %{id: id}} = scope, number) do
    with %PlanVersion{} = old <- Repo.get_by(PlanVersion, learner_id: id, number: number),
         {:ok, current} <- current(scope) do
      live = MapSet.new(current.steps, & &1.skill_id)
      order = old |> PlanVersion.restore() |> Map.fetch!(:snapshot) |> Map.fetch!(:steps)
      ids = for step <- order, step.skill_id in live, do: step.skill_id

      apply_restore(scope, ids, ids == Enum.map(current.steps, & &1.skill_id), number)
    else
      nil -> {:error, :not_found}
      {:error, _} = error -> error
    end
  end

  defp apply_restore(_scope, _ids, true, _number), do: {:error, :no_change}

  defp apply_restore(scope, ids, false, number) do
    result =
      Repo.transact(
        fn ->
          with {:ok, inputs} <- inputs(scope),
               waivers = restored_waivers(inputs, ids),
               {:ok, _learner} <-
                 Learners.set_order(scope, ids, Enum.map(waivers, &Tuple.to_list/1)),
               {:ok, %{version: version}} <- sync(scope, "Restored v#{number}", false) do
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

  @doc "Subscribes the caller to `{:plan_changed, version}` for this learner."
  @spec subscribe(Scope.t()) :: :ok | {:error, term()}
  def subscribe(%Scope{} = scope), do: Phoenix.PubSub.subscribe(Switchback.PubSub, topic(scope))

  @doc """
  Logs one session of the learner's daily minutes against the current step.

  One per skill per day: a second call the same day returns the session already logged.
  """
  @spec record_session(Scope.t(), Date.t(), keyword()) ::
          {:ok, SessionLog.t()} | {:error, :no_goal | :no_step | Ecto.Changeset.t()}
  def record_session(%Scope{learner: learner} = scope, %Date{} = today, opts \\ []) do
    with {:ok, plan} <- current(scope),
         %{skill_id: skill_id} <- current_step(plan) do
      key = [learner_id: learner.id, skill_id: skill_id, on: today]
      minutes = Learners.refresh_learner(scope).minutes_per_day

      with {:ok, _row} <-
             %SessionLog{learner_id: learner.id, skill_id: skill_id, source: source(opts)}
             |> SessionLog.changeset(%{on: today, minutes: minutes, evidence: opts[:evidence]})
             |> Repo.insert(on_conflict: :nothing, conflict_target: Keyword.keys(key)) do
        {:ok, Repo.get_by!(SessionLog, key)}
      end
    else
      nil -> {:error, :no_step}
      {:error, _} = error -> error
    end
  end

  @doc """
  Sets the minutes spent on a skill on `day`, replacing any logged for that day so a repeat
  does not double-count. The skill must be one the learner can see.

  Options: `:source` (`:you` by default, `:coach` or `:editor`) and a short `:evidence` note.
  The latest writer of the day's row is the one named.
  """
  @spec record_minutes(Scope.t(), term(), term(), Date.t(), keyword()) ::
          {:ok, SessionLog.t()} | {:error, :unknown_skill | Ecto.Changeset.t()}
  def record_minutes(
        %Scope{learner: learner} = scope,
        skill_id,
        minutes,
        %Date{} = day,
        opts \\ []
      ) do
    source = source(opts)
    evidence = opts[:evidence]

    with {:ok, skill} <- visible_skill(scope, skill_id),
         {:ok, _row} <-
           %SessionLog{learner_id: learner.id, skill_id: skill.id, source: source}
           |> SessionLog.changeset(%{on: day, minutes: minutes, evidence: evidence})
           |> Repo.insert(
             on_conflict: [set: [minutes: minutes, source: source, evidence: evidence]],
             conflict_target: [:learner_id, :skill_id, :on]
           ) do
      {:ok, Repo.get_by!(SessionLog, learner_id: learner.id, skill_id: skill.id, on: day)}
    end
  end

  defp source(opts), do: Keyword.get(opts, :source, :you)

  defp visible_skill(scope, skill_id) do
    case Skills.fetch_skill(scope, skill_id) do
      {:ok, skill} -> {:ok, skill}
      {:error, :not_found} -> {:error, :unknown_skill}
    end
  end

  @doc "Takes back the sessions logged for the current step on `day`; nothing logged is still `:ok`."
  @spec undo_session(Scope.t(), Date.t()) :: :ok | {:error, :no_goal | :no_step}
  def undo_session(%Scope{learner: %{id: id}} = scope, %Date{} = day) do
    with {:ok, plan} <- current(scope),
         %{skill_id: skill_id} <- current_step(plan) do
      Repo.delete_all(
        from s in SessionLog,
          where: s.learner_id == ^id and s.skill_id == ^skill_id and s.on == ^day
      )

      :ok
    else
      nil -> {:error, :no_step}
      {:error, _} = error -> error
    end
  end

  @doc "The distinct days the learner logged a session, oldest first."
  @spec session_days(Scope.t()) :: [Date.t()]
  def session_days(%Scope{learner: %{id: id}}) do
    Repo.all(
      from s in SessionLog,
        where: s.learner_id == ^id,
        distinct: true,
        order_by: s.on,
        select: s.on
    )
  end

  @doc """
  Everything the Progress page reads, as one snapshot: the current plan with its version and
  diff, `progress/3` for it and `since_last_visit/2`.

  Returns `{:error, :no_steps}` when the plan has nothing to learn, so the page shows its empty state.
  """
  @spec load(Scope.t(), Date.t()) :: {:ok, map()} | {:error, :no_steps | :no_goal | term()}
  def load(%Scope{} = scope, %Date{} = today) do
    case current_with_version(scope) do
      {:ok, %{plan: %Plan{steps: [_ | _]} = plan} = current} ->
        {:ok,
         Map.merge(current, %{
           progress: progress(scope, today, plan),
           since: since_last_visit(scope, today)
         })}

      {:ok, _empty} ->
        {:error, :no_steps}

      {:error, _reason} = error ->
        error
    end
  end

  @doc """
  Everything the Progress page shows for the given plan, ready to render: the current
  session, one row per step still to learn, the week strip and its sum, the study days
  behind, the next session date and, once nothing is left to learn, the finished summary.
  `today_info` is `today/3` for the same plan.
  """
  @spec progress(Scope.t(), Date.t(), Plan.t()) :: map()
  def progress(%Scope{} = scope, %Date{} = today, %Plan{} = plan) do
    learner = Learners.refresh_learner(scope)
    minutes = learner.minutes_per_day
    weekdays = learner.weekdays
    days = session_days(scope)

    %{session: session, day_off?: day_off?} = today_info = today(scope, today, plan)

    ids = Enum.map(path_steps(plan), & &1.step.skill_id)
    rows = progress_rows(plan, session, minutes, Skills.icon_refs(scope, ids))
    strip = StudyDays.strip(days, today, weekdays, strip_start(plan, days))

    %{
      session: session,
      day_off?: day_off?,
      today_info: today_info,
      rows: rows,
      scale: rows |> Enum.map(& &1.planned) |> Enum.max(fn -> 1 end) |> max(1),
      days: days,
      strip: strip,
      week_sum: StudyDays.week_sum(strip, weekdays),
      behind: StudyDays.behind(days, today, weekdays),
      next_session: StudyDays.next_session(today, weekdays),
      finished: if(rows == [], do: finished_summary(scope, days, today))
    }
  end

  # The earlier of the first scheduled session and the first logged one, so a re-planned path is not a new first week.
  defp strip_start(plan, days) do
    scheduled =
      case path_steps(plan) do
        [%{start_date: %Date{} = first} | _] -> first
        _ -> nil
      end

    [scheduled, List.first(days)] |> Enum.reject(&is_nil/1) |> Enum.min(Date, fn -> nil end)
  end

  @doc """
  Today's session for the learner's plan, or nil when they have no goal.

  `session` is nil once nothing is left to learn. `day_off?` is true on a day that is not a
  study day, or before the first step starts, and `next_session` is the next study day.
  `step_number` is the current step's place among all `steps` of the path, finished ones included.
  """
  @spec today(Scope.t(), Date.t()) :: map() | nil
  def today(%Scope{} = scope, %Date{} = today) do
    case current(scope) do
      {:ok, plan} -> today(scope, today, plan)
      {:error, _} -> nil
    end
  end

  @doc "Same as `today/2`, for a plan the caller already holds."
  @spec today(Scope.t(), Date.t(), Plan.t()) :: map()
  def today(%Scope{} = scope, %Date{} = today, %Plan{} = plan) do
    learner = Learners.refresh_learner(scope)

    session =
      case plan_state(scope, today, plan) do
        {:ok, state} -> progress_session(state, learner.minutes_per_day)
        {:error, _} -> nil
      end

    started? =
      case path_steps(plan) do
        [%{start_date: %Date{} = first} | _] -> Date.compare(first, today) != :gt
        _ -> true
      end

    %{
      session: session,
      steps: length(plan.schedule.steps),
      step_number: step_number(plan, session),
      day_off?:
        session != nil and not (started? and StudyDays.study_day?(today, learner.weekdays)),
      next_session: StudyDays.next_session(today, learner.weekdays)
    }
  end

  defp step_number(_plan, nil), do: nil

  defp step_number(plan, %{step: %{skill_id: id}}) do
    case Enum.find_index(plan.schedule.steps, &(&1.step.skill_id == id)) do
      nil -> nil
      index -> index + 1
    end
  end

  defp progress_session(state, minutes) do
    done = div(state.logged_minutes, minutes)
    planned = div(state.planned_minutes, minutes)
    number = if state.logged_today?, do: done, else: done + 1

    planned = max(planned, number)

    Map.merge(state, %{
      done: done,
      planned: planned,
      remaining: max(planned - done, 0),
      level_after: completion_level(state.step),
      number: number,
      prompt?: state.state == :done_or_more
    })
  end

  defp progress_rows(plan, session, minutes, icons) do
    slots = path_steps(plan)

    for {slot, number} <- Enum.with_index(slots, 1) do
      step = slot.step
      current? = number == 1 and session != nil

      done =
        if current?,
          do: session.done,
          else: div(plan.estimates[step.skill_id].logged * 60, minutes)

      %{
        id: step.skill_id,
        number: number,
        name: step.skill_name,
        skill: Map.get(icons, step.skill_id, @plain_icon),
        slot: slot,
        step: step,
        current?: current?,
        done: done,
        planned: if(current?, do: session.planned, else: done + slot.sessions)
      }
    end
  end

  defp finished_summary(scope, days, today) do
    largest =
      scope
      |> versions()
      |> Enum.map(& &1.snapshot)
      |> Enum.max_by(& &1.total_hours, fn -> nil end)

    %{
      steps: largest && length(largest.steps),
      hours: largest && largest.total_hours,
      from: List.first(days) || today,
      on: List.last(days) || today
    }
  end

  @doc """
  What changed while the learner was away, or nil when nothing did.

  The scope's `last_seen_at` is the visit before this one. `missed` is the study days after
  the later of the last logged session and that visit; `moved` is how far the finish
  slipped, in study days (the schedule only moves forward). `diff` is the path change
  stored since that visit.
  """
  @spec since_last_visit(Scope.t(), Date.t()) :: map() | nil
  def since_last_visit(%Scope{learner: %{last_seen_at: seen}} = scope, %Date{} = today) do
    weekdays = Learners.refresh_learner(scope).weekdays
    days = session_days(scope)
    visit = visit_date(seen, today)
    missed = missed_days(days, visit, today, weekdays)
    diff = path_change_since(scope, seen)

    if missed == [] and is_nil(diff) do
      nil
    else
      %{
        since:
          [visit, List.last(days)] |> Enum.reject(&is_nil/1) |> Enum.max(Date, fn -> nil end),
        missed: missed,
        moved: length(missed),
        finish: finish_date(scope),
        diff: diff
      }
    end
  end

  defp visit_date(nil, _today), do: nil

  defp visit_date(seen, today) do
    date = DateTime.to_date(seen)
    if Date.compare(date, today) == :lt, do: date
  end

  defp missed_days([], _visit, _today, _weekdays), do: []

  defp missed_days(days, visit, today, weekdays) do
    first = Date.add(List.last(days), 1)
    first = if visit, do: Enum.max([first, Date.add(visit, 1)], Date), else: first

    StudyDays.study_days_between(first, Date.add(today, -1), weekdays)
  end

  defp path_change_since(_scope, nil), do: nil

  defp path_change_since(scope, seen) do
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

  defp finish_date(scope) do
    case current(scope) do
      {:ok, plan} -> plan.finish_date
      {:error, _} -> nil
    end
  end

  @doc """
  Where the current step stands: `:in_progress`, or `:done_or_more` once its planned time is used.
  """
  @spec session_state(Scope.t(), Date.t()) :: {:ok, map()} | {:error, :no_goal | :no_step}
  def session_state(%Scope{} = scope, %Date{} = today) do
    with {:ok, plan} <- current(scope), do: plan_state(scope, today, plan)
  end

  defp plan_state(scope, today, plan) do
    case current_step(plan) do
      nil ->
        {:error, :no_step}

      %{skill_id: skill_id} = step ->
        estimate = plan.estimates[skill_id]
        logged = Map.get(logged_minutes(scope), skill_id, 0)
        log = logged_on(scope, skill_id, today)

        {:ok,
         %{
           step: step,
           state: if(estimate.total == 0, do: :done_or_more, else: :in_progress),
           planned_minutes: (estimate.total + estimate.logged) * 60,
           logged_minutes: logged,
           remaining_hours: estimate.total,
           logged_today?: log != nil,
           log: log
         }}
    end
  end

  @doc "Raises the profile level for a step's skill to its target. The goal's `level_at_add` is kept."
  @spec complete_step(Scope.t(), pos_integer()) ::
          {:ok, struct()} | {:error, :no_goal | :not_a_step | term()}
  def complete_step(%Scope{} = scope, skill_id) do
    with {:ok, plan} <- current(scope),
         %Step{} = step <- Enum.find(plan.steps, &(&1.skill_id == skill_id)) do
      level = completion_level(step)
      Learners.put_profile_skill(scope, %{skill_id: skill_id, level: level}, confirm: true)
    else
      nil -> {:error, :not_a_step}
      {:error, _} = error -> error
    end
  end

  defp topic(%Scope{learner: %{id: id}}), do: "learner:#{id}:plan"

  defp completion_level(%Step{} = step), do: max(step.target_level, step.held_level || 0)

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

  defp current_step(plan), do: Enum.find(plan.steps, &Step.open?/1)

  defp logged_minutes(%Scope{learner: %{id: id}}) do
    from(s in SessionLog,
      where: s.learner_id == ^id,
      group_by: s.skill_id,
      select: {s.skill_id, sum(s.minutes)}
    )
    |> Repo.all()
    |> Map.new()
  end

  defp logged_on(%Scope{learner: %{id: id}}, skill_id, day) do
    Repo.one(
      from s in SessionLog,
        where: s.learner_id == ^id and s.skill_id == ^skill_id and s.on == ^day
    )
  end
end
