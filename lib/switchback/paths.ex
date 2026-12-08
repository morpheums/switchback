defmodule Switchback.Paths do
  @moduledoc "Plans one learner's path, and is the one public API for its stored versions and study sessions."

  require Logger

  alias Switchback.{Clock, Learners, Planning, Skills}
  alias Switchback.Learners.Scope
  alias Switchback.Paths.{PlanVersion, SessionLog, Sessions, Versions}
  alias Switchback.Planning.{Diff, Layout, Plan, Planner, Step}

  @known_level 3

  @doc "The learner's current plan, or `{:error, :no_goal}` when they have no goal. Stores nothing."
  @spec current(Scope.t()) :: {:ok, Planning.Plan.t()} | {:error, :no_goal}
  def current(%Scope{} = scope) do
    with {:ok, inputs} <- inputs(scope) do
      {:ok, build(inputs, Sessions.logged_minutes(scope))}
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
  defdelegate current_with_version(scope, opts \\ []), to: Versions

  @doc """
  Clears the learner's check for `skill_id` and stores the resulting plan version, in one transaction.

  Returns the deleted check, so Undo can put it back; nothing changes on an error.
  """
  @spec clear_skip_check(Scope.t(), integer()) ::
          {:ok, Learners.SkipCheck.t()} | {:error, :not_found | :no_goal | term()}
  defdelegate clear_skip_check(scope, skill_id), to: Versions

  @doc "Puts back a check `clear_skip_check/2` returned and stores the resulting plan version, in one transaction."
  @spec restore_skip_check(Scope.t(), Learners.SkipCheck.t()) ::
          {:ok, Learners.SkipCheck.t()}
          | {:error, Ecto.Changeset.t() | :unknown_skill | :no_goal | term()}
  defdelegate restore_skip_check(scope, row), to: Versions

  @doc false
  def inputs(%Scope{} = scope) do
    with {:ok, goal} <- Learners.fetch_goal(scope) do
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

  @doc false
  def build(inputs, logged) do
    prefs = Map.put(inputs.prefs, :logged_minutes, logged)
    Planning.plan(inputs.profile, inputs.goal, inputs.graph, prefs, Clock.today())
  end

  @doc """
  Moves a step to `position` after the rule check the coach uses.

  A free move, or a recommended-order move with `insist: true`, is stored as the learner's order
  preferences and returns the new plan. An insisted move also records a waiver for each
  recommended edge it breaks, so the planner honours it; this is the only writer of waivers. A hard-prerequisite move is refused with its chain and
  routes, and a recommended-order move is pushed back; neither stores anything.
  """
  @spec reorder(Scope.t(), pos_integer(), integer(), keyword()) ::
          {:ok, Plan.t()}
          | {:refused, [map()], [map()]}
          | {:pushback, String.t(), map()}
          | {:error, :no_goal | :not_in_path | :unknown_skill}
  def reorder(%Scope{} = scope, skill_id, position, opts \\ []) do
    with {:ok, inputs} <- inputs(scope) do
      plan = build(inputs, Sessions.logged_minutes(scope))

      case Planner.classify_move(plan.steps, skill_id, position, inputs.graph, opts) do
        :allowed -> apply_move(scope, inputs, plan, {skill_id, position}, opts)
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

  defp apply_move(scope, inputs, plan, {skill_id, position}, opts) do
    ids = plan.steps |> Planner.move(skill_id, position) |> Enum.map(& &1.skill_id)
    existing = live_waivers(inputs, plan)

    candidates =
      if Keyword.get(opts, :insist, false),
        do: existing ++ edges_of(skill_id, ids, inputs.graph),
        else: existing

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

  @doc false
  def prune_waivers(scope, inputs, plan) do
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
      {:ok, build(%{inputs | prefs: prefs}, Sessions.logged_minutes(scope))}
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

      {:ok, build(put_in(inputs.goal.skills, skills), Sessions.logged_minutes(scope))}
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

      {:ok, build(%{inputs | profile: profile}, Sessions.logged_minutes(scope))}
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
  defdelegate store_version(scope, plan, cause, opts \\ []), to: Versions

  @doc "The learner's newest stored versions, newest first; `:limit` defaults to 100."
  @spec versions(Scope.t(), keyword()) :: [PlanVersion.t()]
  defdelegate versions(scope, opts \\ []), to: Versions

  @doc "Whether the learner has a profile and a stored path: the facts the shell's stage marks come from."
  @spec stage_facts(Scope.t()) :: %{profile?: boolean(), path?: boolean()}
  defdelegate stage_facts(scope), to: Versions

  @doc "Whether the learner has a goal and a stored path."
  @spec has_path?(Scope.t()) :: boolean()
  defdelegate has_path?(scope), to: Versions

  @doc """
  The learner's stored versions, newest first, each with the diff to the version before it.

  Entries are `%{version:, diff:, current?:}`; `diff` is nil for the first version. `:limit`
  (default 20) bounds how many are shown; one more is read so the oldest shown
  still has its diff.
  """
  @spec list_versions(Scope.t(), keyword()) :: [
          %{version: PlanVersion.t(), diff: Diff.t() | nil, current?: boolean()}
        ]
  defdelegate list_versions(scope, opts \\ []), to: Versions

  @doc "The version history as `%{number:, note:, current?:}`, newest first; the note says what changed."
  @spec history(Scope.t()) :: [%{number: pos_integer(), note: String.t(), current?: boolean()}]
  defdelegate history(scope), to: Versions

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
  defdelegate restore_version(scope, number), to: Versions

  @doc "Subscribes the caller to `{:plan_changed, version}` for this learner."
  @spec subscribe(Scope.t()) :: :ok | {:error, term()}
  defdelegate subscribe(scope), to: Versions

  @doc """
  Logs one session of the learner's daily minutes against the current step.

  One per skill per day: a second call the same day returns the session already logged.
  """
  @spec record_session(Scope.t(), Date.t(), keyword()) ::
          {:ok, SessionLog.t()} | {:error, :no_goal | :no_step | Ecto.Changeset.t()}
  defdelegate record_session(scope, today, opts \\ []), to: Sessions

  @doc """
  Sets the minutes spent on a skill on `day`, replacing any logged for that day so a repeat
  does not double-count. The skill must be one the learner can see.

  Options: `:source` (`:you` by default, `:coach` or `:editor`) and a short `:evidence` note.
  The latest writer of the day's row is the one named.
  """
  @spec record_minutes(Scope.t(), term(), term(), Date.t(), keyword()) ::
          {:ok, SessionLog.t()} | {:error, :unknown_skill | Ecto.Changeset.t()}
  defdelegate record_minutes(scope, skill_id, minutes, day, opts \\ []), to: Sessions

  @doc "Takes back the sessions logged for the current step on `day`; nothing logged is still `:ok`."
  @spec undo_session(Scope.t(), Date.t()) :: :ok | {:error, :no_goal | :no_step}
  defdelegate undo_session(scope, day), to: Sessions

  @doc "The distinct days the learner logged a session, oldest first."
  @spec session_days(Scope.t()) :: [Date.t()]
  defdelegate session_days(scope), to: Sessions

  @doc """
  Everything the Progress page reads, as one snapshot: the current plan with its version and
  diff, `progress/3` for it and `since_last_visit/2`.

  Returns `{:error, :no_steps}` when the plan has nothing to learn, so the page shows its empty state.
  """
  @spec load(Scope.t(), Date.t()) :: {:ok, map()} | {:error, :no_steps | :no_goal | term()}
  defdelegate load(scope, today), to: Sessions

  @doc """
  Everything the Progress page shows for the given plan, ready to render: the current
  session, one row per step still to learn, the week strip and its sum, the study days
  behind, the next session date and, once nothing is left to learn, the finished summary.
  `today_info` is `today/3` for the same plan.
  """
  @spec progress(Scope.t(), Date.t(), Plan.t()) :: map()
  defdelegate progress(scope, today, plan), to: Sessions

  @doc """
  Today's session for the learner's plan, or nil when they have no goal.

  `session` is nil once nothing is left to learn. `day_off?` is true on a day that is not a
  study day, or before the first step starts, and `next_session` is the next study day.
  `step_number` is the current step's place among all `steps` of the path, finished ones included.
  """
  @spec today(Scope.t(), Date.t()) :: map() | nil
  defdelegate today(scope, today), to: Sessions

  @doc "Same as `today/2`, for a plan the caller already holds."
  @spec today(Scope.t(), Date.t(), Plan.t()) :: map()
  defdelegate today(scope, today, plan), to: Sessions

  @doc """
  What changed while the learner was away, or nil when nothing did.

  The scope's `last_seen_at` is the visit before this one. `missed` is the study days after
  the later of the last logged session and that visit; `moved` is how far the finish
  slipped, in study days (the schedule only moves forward). `diff` is the path change
  stored since that visit.
  """
  @spec since_last_visit(Scope.t(), Date.t()) :: map() | nil
  defdelegate since_last_visit(scope, today), to: Sessions

  @doc """
  Where the current step stands: `:in_progress`, or `:done_or_more` once its planned time is used.
  """
  @spec session_state(Scope.t(), Date.t()) :: {:ok, map()} | {:error, :no_goal | :no_step}
  defdelegate session_state(scope, today), to: Sessions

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

  @doc false
  def completion_level(%Step{} = step), do: max(step.target_level, step.held_level || 0)
end
