defmodule Switchback.Learners do
  @moduledoc "Public API for learners: resume token, profile, goal, time budget and order preferences."

  import Ecto.Query, only: [from: 2]

  require Logger

  alias Switchback.Learners.{Goal, GoalSkill, Learner, ProfileSkill, Scope, SkipCheck}
  alias Switchback.Repo
  alias Switchback.Skills

  @salt "switchback resume token"
  @max_age 180 * 24 * 60 * 60

  @type learner_result :: {:ok, Learner.t()} | {:error, Ecto.Changeset.t() | :unknown_skill}
  @type profile_result ::
          {:ok, ProfileSkill.t()} | {:error, Ecto.Changeset.t() | :unknown_skill | :not_found}

  @doc "Creates a learner with the defaults: 20 minutes a day, Monday to Friday."
  @spec create_learner() :: {:ok, Learner.t()} | {:error, Ecto.Changeset.t()}
  def create_learner, do: Repo.insert(Learner.changeset(%Learner{}, %{}))

  @doc """
  Deletes a learner made for an import that failed, with everything it saved. Refuses a learner
  that has a goal, so a person who has started is never removed.
  """
  @spec discard_unstarted(Scope.t()) :: :ok | {:error, :has_goal | Ecto.Changeset.t()}
  def discard_unstarted(%Scope{learner: %Learner{} = learner} = scope) do
    result =
      transaction(scope, fn ->
        case get_goal(scope) do
          nil -> Repo.delete(learner, allow_stale: true)
          %Goal{} -> {:error, :has_goal}
        end
      end)

    with {:ok, _} <- result, do: :ok
  end

  @doc """
  Fetches a learner by id, or nil. Auth only: it builds a scope from a cookie or a token, so it
  takes no scope. Everything else reads the learner through `refresh_learner/1`.
  """
  @spec get_learner(term()) :: Learner.t() | nil
  def get_learner(id) when is_integer(id), do: Repo.get(Learner, id)
  def get_learner(_), do: nil

  @doc "The scope's learner as stored now; the scope's own copy can be stale after a write."
  @spec refresh_learner(Scope.t()) :: Learner.t()
  def refresh_learner(%Scope{learner: %Learner{id: id}}), do: Repo.get!(Learner, id)

  @doc "Records a visit at `at`, which defaults to now."
  @spec touch_last_seen(Scope.t(), DateTime.t()) ::
          {:ok, Learner.t()} | {:error, Ecto.Changeset.t()}
  def touch_last_seen(%Scope{learner: %Learner{} = learner}, at \\ DateTime.utc_now()) do
    learner
    |> Ecto.Changeset.change(last_seen_at: DateTime.truncate(at, :second))
    |> Repo.update()
  end

  @doc "Signs a token for the scope's learner. `secret` is an endpoint or secret key base."
  @spec sign_resume_token(Scope.t(), term()) :: String.t()
  def sign_resume_token(%Scope{learner: %Learner{id: id}}, secret),
    do: Phoenix.Token.sign(secret, @salt, id, max_age: @max_age)

  @doc "Verifies a token and returns the learner it names."
  @spec verify_resume_token(term(), term()) ::
          {:ok, Learner.t()} | {:error, :not_found | :missing | :invalid | :expired}
  def verify_resume_token(secret, token) when is_binary(token) do
    with {:ok, id} <- Phoenix.Token.verify(secret, @salt, token, max_age: @max_age),
         %Learner{} = learner <- get_learner(id) do
      {:ok, learner}
    else
      nil -> {:error, :not_found}
      {:error, _} = error -> error
    end
  end

  def verify_resume_token(_secret, _token), do: {:error, :missing}

  @doc "The scope's profile rows, in skill order."
  @spec list_profile(Scope.t()) :: [ProfileSkill.t()]
  def list_profile(%Scope{learner: %Learner{id: id}}) do
    Repo.all(
      from p in ProfileSkill,
        where: p.learner_id == ^id,
        order_by: p.skill_id,
        preload: :skill
    )
  end

  @doc "Whether the scope has any profile row."
  @spec has_profile?(Scope.t()) :: boolean()
  def has_profile?(%Scope{learner: %Learner{id: id}}),
    do: Repo.exists?(from p in ProfileSkill, where: p.learner_id == ^id)

  @doc "The scope's profile row for `skill_id`, with its skill."
  @spec fetch_profile_skill(Scope.t(), integer()) ::
          {:ok, ProfileSkill.t()} | {:error, :not_found}
  def fetch_profile_skill(%Scope{learner: %Learner{id: id}}, skill_id) do
    query =
      from p in ProfileSkill,
        where: p.learner_id == ^id and p.skill_id == ^skill_id,
        preload: :skill

    case Repo.one(query) do
      nil -> {:error, :not_found}
      row -> {:ok, row}
    end
  end

  @doc """
  Inserts or updates the learner's row for `attrs.skill_id` from what the learner typed.

  New rows are `:manual` estimates; source, confidence and evidence in `attrs` are ignored.
  `confirm: true` stores the row confirmed and `confirm: false` makes a confirmed row an
  estimate again; without the option an existing row keeps its state. The skill must be in
  the graph or be this learner's own custom skill.
  """
  @spec put_profile_skill(Scope.t(), map(), keyword()) :: profile_result()
  def put_profile_skill(scope, attrs, opts \\ []) when is_map(attrs) do
    upsert_profile_skill(scope, attrs, &ProfileSkill.changeset/2, opts)
  end

  @doc "Like `put_profile_skill/3`, for the coach and the GitHub import: also sets source, confidence and evidence."
  @spec record_profile_skill(Scope.t(), map(), keyword()) :: profile_result()
  def record_profile_skill(scope, attrs, opts \\ []) when is_map(attrs) do
    upsert_profile_skill(scope, attrs, &ProfileSkill.program_changeset/2, opts)
  end

  defp upsert_profile_skill(%Scope{learner: %Learner{id: id}} = scope, attrs, changeset_fun, opts) do
    skill_id = attrs[:skill_id]

    if Skills.visible?(scope, skill_id) do
      row =
        Repo.get_by(ProfileSkill, learner_id: id, skill_id: skill_id) ||
          %ProfileSkill{learner_id: id}

      changeset = changeset_fun.(row, attrs)

      changeset =
        case Keyword.fetch(opts, :confirm) do
          {:ok, confirmed} -> Ecto.Changeset.put_change(changeset, :confirmed, confirmed)
          :error -> changeset
        end

      Repo.insert_or_update(changeset)
    else
      {:error, :unknown_skill}
    end
  end

  @doc """
  Runs `fun` in one transaction. It returns `{:ok, value}` or `{:error, reason}`, and an error
  rolls back everything `fun` wrote.
  """
  @spec transaction(Scope.t(), (-> {:ok, term()} | {:error, term()})) ::
          {:ok, term()} | {:error, term()}
  def transaction(%Scope{learner: %Learner{}}, fun) when is_function(fun, 0),
    do: Repo.transact(fun)

  @doc """
  Saves GitHub-import rows (`record_profile_skill/3` attrs, each with `skill_id`) in one write.

  Rows the learner confirmed or typed are kept as they are. A row that fails validation is
  counted in `failed` and the valid rows still go in, in a single statement: either all of
  them are saved or none. Every skill must be one the scope can see, as in `put_profile_skill/3`.
  """
  @spec import_profile_skills(Scope.t(), [map()]) ::
          %{saved: non_neg_integer(), kept: non_neg_integer(), failed: non_neg_integer()}
  def import_profile_skills(%Scope{learner: %Learner{id: id}} = scope, rows) when is_list(rows) do
    held = scope |> list_profile() |> Map.new(&{&1.skill_id, &1})
    visible = Skills.visible_ids(scope, Enum.map(rows, & &1.skill_id))
    {kept, open} = Enum.split_with(rows, &kept?(Map.get(held, &1.skill_id)))

    {valid, invalid} =
      open |> Enum.map(&validate_import_row(id, &1, visible)) |> Enum.split_with(&is_map/1)

    case insert_imported(valid) do
      :ok -> %{saved: length(valid), kept: length(kept), failed: length(invalid)}
      :error -> %{saved: 0, kept: length(kept), failed: length(invalid) + length(valid)}
    end
  end

  defp kept?(%ProfileSkill{source: source, confirmed: confirmed}),
    do: source != :github or confirmed

  defp kept?(nil), do: false

  defp validate_import_row(learner_id, attrs, visible) do
    changeset = ProfileSkill.program_changeset(%ProfileSkill{learner_id: learner_id}, attrs)

    if MapSet.member?(visible, attrs.skill_id) and changeset.valid? do
      now = DateTime.truncate(DateTime.utc_now(), :second)

      changeset
      |> Ecto.Changeset.apply_changes()
      |> Map.take([
        :learner_id,
        :skill_id,
        :level,
        :years,
        :last_used_on,
        :source,
        :confidence,
        :evidence
      ])
      |> Map.merge(%{confirmed: false, inserted_at: now, updated_at: now})
    else
      :invalid
    end
  end

  defp insert_imported([]), do: :ok

  defp insert_imported(entries) do
    replace = [:level, :years, :last_used_on, :source, :confidence, :evidence, :updated_at]

    Repo.insert_all(ProfileSkill, entries,
      on_conflict: {:replace, replace},
      conflict_target: [:learner_id, :skill_id]
    )

    :ok
  rescue
    e in [Exqlite.Error, DBConnection.ConnectionError] ->
      # Only the first line: a bind-time error can quote a value.
      first_line = e |> Exception.message() |> String.split("\n", parts: 2) |> hd()
      Logger.warning("GitHub import: skills not saved: #{first_line}")
      :error
  end

  @doc "Deletes the learner's row for `skill_id`."
  @spec remove_profile_skill(Scope.t(), term()) :: profile_result()
  def remove_profile_skill(%Scope{} = scope, skill_id) do
    with {:ok, row} <- fetch_profile_skill(scope, skill_id), do: Repo.delete(row)
  end

  @doc "Puts back a row `remove_profile_skill/2` returned, with everything it carried."
  @spec restore_profile_skill(Scope.t(), ProfileSkill.t()) :: profile_result()
  def restore_profile_skill(%Scope{learner: %Learner{id: id}}, %ProfileSkill{} = row) do
    %ProfileSkill{
      learner_id: id,
      source: row.source,
      confidence: row.confidence,
      evidence: row.evidence,
      confirmed: row.confirmed
    }
    |> ProfileSkill.changeset(%{
      skill_id: row.skill_id,
      level: row.level,
      years: row.years,
      last_used_on: row.last_used_on
    })
    |> Repo.insert()
  end

  @doc "Puts the scope's own row back to an earlier copy of itself, source and confirmed state included."
  @spec revert_profile_skill(Scope.t(), ProfileSkill.t()) :: profile_result()
  def revert_profile_skill(%Scope{learner: %Learner{id: id}} = scope, %ProfileSkill{} = before) do
    with %ProfileSkill{learner_id: ^id} <- before,
         {:ok, row} <- fetch_profile_skill(scope, before.skill_id) do
      row
      |> ProfileSkill.program_changeset(
        Map.take(before, [:level, :years, :last_used_on, :source, :confidence, :evidence])
      )
      |> Ecto.Changeset.put_change(:confirmed, before.confirmed)
      |> Repo.update()
    else
      %ProfileSkill{} -> {:error, :not_found}
      error -> error
    end
  end

  @doc "Marks one row as confirmed by the learner."
  @spec confirm_profile_skill(Scope.t(), term()) :: profile_result()
  def confirm_profile_skill(%Scope{} = scope, skill_id) do
    with {:ok, row} <- fetch_profile_skill(scope, skill_id) do
      row |> Ecto.Changeset.change(confirmed: true) |> Repo.update()
    end
  end

  @doc "Confirms every unconfirmed row and returns how many changed."
  @spec confirm_all(Scope.t()) :: non_neg_integer()
  def confirm_all(%Scope{learner: %Learner{id: id}}) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)
    query = from p in ProfileSkill, where: p.learner_id == ^id and not p.confirmed

    {count, _} = Repo.update_all(query, set: [confirmed: true, updated_at: now])
    count
  end

  @doc "The scope's goal, or nil."
  @spec get_goal(Scope.t()) :: Goal.t() | nil
  def get_goal(%Scope{learner: %Learner{id: id}}), do: Repo.get_by(Goal, learner_id: id)

  @doc "The scope's goal as `{:ok, goal}`, or `{:error, :no_goal}` when the learner has none."
  @spec fetch_goal(Scope.t()) :: {:ok, Goal.t()} | {:error, :no_goal}
  def fetch_goal(%Scope{} = scope) do
    case get_goal(scope) do
      nil -> {:error, :no_goal}
      goal -> {:ok, goal}
    end
  end

  @doc "The goal's skills in skill order. Soft-removed rows are left out unless `include_removed: true`."
  @spec list_goal_skills(Scope.t(), keyword()) :: [GoalSkill.t()]
  def list_goal_skills(%Scope{} = scope, opts \\ []) do
    case get_goal(scope) do
      nil ->
        []

      goal ->
        query =
          from g in GoalSkill,
            where: g.goal_id == ^goal.id,
            order_by: g.skill_id,
            preload: :skill

        query = if opts[:include_removed], do: query, else: from(g in query, where: not g.removed)
        Repo.all(query)
    end
  end

  @doc "The goal's row for `skill_id`, with its skill. A soft-removed row, or no goal, is not found."
  @spec fetch_goal_skill(Scope.t(), integer()) :: {:ok, GoalSkill.t()} | {:error, :not_found}
  def fetch_goal_skill(%Scope{learner: %Learner{id: id}}, skill_id) do
    query =
      from g in GoalSkill,
        join: goal in assoc(g, :goal),
        where: goal.learner_id == ^id and g.skill_id == ^skill_id and not g.removed,
        preload: :skill

    case Repo.one(query) do
      nil -> {:error, :not_found}
      row -> {:ok, row}
    end
  end

  @doc """
  Replaces the learner's goal.

  Pass `%{template: slug}` for a role or stack template, `%{template: role, stack: stack}` for a
  role in a stack, or `%{kind:, title:}` with an optional `:target_stack` and `:skills` (maps of
  `skill_id` and `target_level`) for a manual goal. Nothing changes when any part is rejected.
  """
  @spec set_goal(Scope.t(), map()) :: {:ok, Goal.t()} | {:error, term()}
  def set_goal(%Scope{} = scope, %{template: role, stack: stack})
      when is_binary(role) and is_binary(stack),
      do: template_goal(scope, Skills.get_template(role, stack))

  def set_goal(%Scope{} = scope, %{template: slug}) when is_binary(slug),
    do: template_goal(scope, Skills.get_template(slug))

  def set_goal(%Scope{} = scope, attrs) when is_map(attrs) do
    {skills, attrs} = Map.pop(attrs, :skills, [])
    rows = for s <- skills, do: {s[:skill_id], s[:target_level]}
    replace_goal(scope, attrs, rows)
  end

  defp template_goal(_scope, nil), do: {:error, :unknown_template}

  defp template_goal(scope, template) do
    attrs = %{
      kind: template.kind,
      title: template.name,
      template_key: template.slug,
      target_stack: template_stack(template)
    }

    known = template.skills |> Enum.map(& &1.skill) |> Skills.by_names()

    rows =
      for %{skill: name, level: level} <- template.skills,
          %{id: skill_id} <- [known[name]],
          do: {skill_id, level}

    replace_goal(scope, attrs, rows)
  end

  defp template_stack(%{target_stack: stack}), do: stack
  defp template_stack(%{kind: :stack, name: name}), do: name
  defp template_stack(_template), do: nil

  @doc "The changeset a goal form validates against; nothing is written."
  @spec change_goal(Scope.t(), map()) :: Ecto.Changeset.t()
  def change_goal(%Scope{learner: %Learner{id: id}}, attrs) when is_map(attrs),
    do: Goal.changeset(%Goal{learner_id: id}, attrs)

  @doc "The changeset a target-level edit validates against; nothing is written."
  @spec change_goal_skill(map()) :: Ecto.Changeset.t()
  def change_goal_skill(attrs) when is_map(attrs), do: GoalSkill.changeset(%GoalSkill{}, attrs)

  @doc "Adds a goal skill, or brings back a removed one at the new level. The goal must exist."
  @spec add_goal_skill(Scope.t(), map()) :: {:ok, GoalSkill.t()} | {:error, term()}
  def add_goal_skill(%Scope{learner: %Learner{id: id}} = scope, attrs) when is_map(attrs) do
    with {:ok, goal} <- fetch_goal(scope),
         skill_id = attrs[:skill_id],
         true <- Skills.visible?(scope, skill_id) || {:error, :unknown_skill} do
      row = Repo.get_by(GoalSkill, goal_id: goal.id, skill_id: skill_id)

      case row do
        nil ->
          %GoalSkill{goal_id: goal.id, level_at_add: held_level(id, skill_id)}
          |> GoalSkill.changeset(attrs)
          |> Repo.insert()

        row ->
          row
          |> GoalSkill.changeset(attrs)
          |> Ecto.Changeset.change(removed: false)
          |> Repo.update()
      end
    end
  end

  @doc "Soft-removes a goal skill, so a removed prerequisite is not added again."
  @spec remove_goal_skill(Scope.t(), term()) :: {:ok, GoalSkill.t()} | {:error, term()}
  def remove_goal_skill(%Scope{} = scope, skill_id) do
    with {:ok, goal} <- fetch_goal(scope),
         %GoalSkill{} = row <-
           Repo.get_by(GoalSkill, goal_id: goal.id, skill_id: skill_id) || {:error, :not_found} do
      row |> Ecto.Changeset.change(removed: true) |> Repo.update()
    end
  end

  @doc "Stores the learner's home stack, at most 80 characters. Returns the updated learner."
  @spec set_home_stack(Scope.t(), term()) :: learner_result()
  def set_home_stack(%Scope{} = scope, stack) do
    scope |> refresh_learner() |> Learner.changeset(%{home_stack: stack}) |> Repo.update()
  end

  @doc "The time-budget changeset for `attrs`, validated but not stored: the one place the budget's rules live."
  @spec change_time_budget(Scope.t(), map()) :: Ecto.Changeset.t()
  def change_time_budget(%Scope{} = scope, attrs) when is_map(attrs) do
    scope |> refresh_learner() |> Learner.budget_changeset(attrs)
  end

  @doc "Sets minutes a day and weekdays (1 is Monday). Returns the updated learner."
  @spec set_time_budget(Scope.t(), map()) :: learner_result()
  def set_time_budget(%Scope{} = scope, attrs) when is_map(attrs) do
    scope |> change_time_budget(attrs) |> Repo.update()
  end

  @doc "Stores whether the learner keeps the AI coach on. Returns the updated learner, or `:not_found` once it is gone."
  @spec set_coach_on(Scope.t(), boolean()) ::
          {:ok, Learner.t()} | {:error, :not_found | Ecto.Changeset.t()}
  def set_coach_on(%Scope{learner: %Learner{id: id}}, on?) when is_boolean(on?) do
    case Repo.get(Learner, id) do
      nil -> {:error, :not_found}
      learner -> learner |> Ecto.Changeset.change(coach_on: on?) |> Repo.update()
    end
  end

  @doc "Stores the learner's preferred skill order as skill ids. Returns the updated learner."
  @spec set_order_preferences(Scope.t(), [pos_integer()]) :: learner_result()
  def set_order_preferences(%Scope{} = scope, skill_ids) when is_list(skill_ids) do
    if valid_order?(scope, skill_ids) do
      scope
      |> refresh_learner()
      |> Ecto.Changeset.change(order_preferences: skill_ids)
      |> Repo.update()
    else
      {:error, :unknown_skill}
    end
  end

  @doc """
  Stores the preferred order and the insisted waivers (`[[dependent, prerequisite]]`) together.

  The only writer of `order_waivers`; the changeset never casts it.
  """
  @spec set_order(Scope.t(), [pos_integer()], [[pos_integer()]]) :: learner_result()
  def set_order(%Scope{} = scope, skill_ids, waivers)
      when is_list(skill_ids) and is_list(waivers) do
    if valid_order?(scope, skill_ids) and Enum.all?(waivers, &waiver_in?(&1, skill_ids)) do
      scope
      |> refresh_learner()
      |> Ecto.Changeset.change(order_preferences: skill_ids, order_waivers: waivers)
      |> Repo.update()
    else
      {:error, :unknown_skill}
    end
  end

  defp waiver_in?([dependent, prerequisite], skill_ids)
       when is_integer(dependent) and is_integer(prerequisite),
       do: dependent in skill_ids and prerequisite in skill_ids

  defp waiver_in?(_waiver, _skill_ids), do: false

  defp valid_order?(scope, skill_ids) do
    skill_ids == Enum.uniq(skill_ids) and Enum.all?(skill_ids, &is_integer/1) and
      MapSet.size(Skills.visible_ids(scope, skill_ids)) == length(skill_ids)
  end

  defp replace_goal(%Scope{learner: %Learner{id: learner_id}} = scope, attrs, rows) do
    changeset = Goal.changeset(%Goal{learner_id: learner_id}, attrs)

    with {:ok, _goal} <- Ecto.Changeset.apply_action(changeset, :insert),
         {:ok, resolved} <- resolve_rows(scope, rows) do
      Repo.transact(fn -> write_goal(changeset, learner_id, resolved) end)
    end
  end

  defp write_goal(changeset, learner_id, resolved) do
    Repo.delete_all(from g in Goal, where: g.learner_id == ^learner_id)

    case Repo.insert(changeset) do
      {:ok, goal} ->
        insert_goal_skills(goal, learner_id, resolved)
        {:ok, goal}

      {:error, reason} ->
        Repo.rollback(reason)
    end
  end

  defp resolve_rows(scope, rows) do
    visible = Skills.visible_ids(scope, Enum.map(rows, &elem(&1, 0)))

    Enum.reduce_while(rows, {:ok, []}, fn {skill_id, level}, {:ok, acc} ->
      changeset = GoalSkill.changeset(%GoalSkill{}, %{skill_id: skill_id, target_level: level})

      cond do
        not MapSet.member?(visible, skill_id) ->
          {:halt, {:error, :unknown_skill}}

        not changeset.valid? ->
          {:halt, {:error, changeset}}

        true ->
          {:cont, {:ok, [{skill_id, Ecto.Changeset.get_field(changeset, :target_level)} | acc]}}
      end
    end)
    |> case do
      {:ok, acc} -> {:ok, acc |> Enum.reverse() |> highest_level_per_skill()}
      error -> error
    end
  end

  defp highest_level_per_skill(rows) do
    maxima =
      Enum.reduce(rows, %{}, fn {id, level}, acc ->
        Map.update(acc, id, level, &max(&1, level))
      end)

    rows |> Enum.uniq_by(&elem(&1, 0)) |> Enum.map(fn {id, _} -> {id, Map.fetch!(maxima, id)} end)
  end

  # The rows were validated and deduplicated by resolve_rows, so one insert_all is enough.
  defp insert_goal_skills(goal, learner_id, rows) do
    held = held_levels(learner_id, Enum.map(rows, &elem(&1, 0)))
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    entries =
      for {skill_id, level} <- rows do
        %{
          goal_id: goal.id,
          skill_id: skill_id,
          target_level: level,
          level_at_add: Map.get(held, skill_id, 0),
          auto_added: false,
          removed: false,
          inserted_at: now,
          updated_at: now
        }
      end

    Repo.insert_all(GoalSkill, entries)
  end

  defp held_levels(learner_id, skill_ids) do
    from(p in ProfileSkill,
      where: p.learner_id == ^learner_id and p.skill_id in ^skill_ids,
      select: {p.skill_id, p.level}
    )
    |> Repo.all()
    |> Map.new()
  end

  defp held_level(learner_id, skill_id) do
    Repo.one(
      from p in ProfileSkill,
        where: p.learner_id == ^learner_id and p.skill_id == ^skill_id,
        select: p.level
    ) || 0
  end

  @doc """
  Records the learner's check of `attrs.skill_id`, replacing any earlier one for that skill.

  `skill_id` and `source` are read from atom keys only (server facts); the changeset casts
  the verdict and the words. The skill must be in the graph or be this learner's own.
  """
  @spec record_skip_check(Scope.t(), map()) ::
          {:ok, SkipCheck.t()} | {:error, Ecto.Changeset.t() | :unknown_skill | :unknown_source}
  def record_skip_check(%Scope{learner: %Learner{id: id}} = scope, attrs) when is_map(attrs) do
    skill_id = Map.get(attrs, :skill_id)
    source = Map.get(attrs, :source, :coach)

    cond do
      source not in SkipCheck.sources() ->
        {:error, :unknown_source}

      not Skills.visible?(scope, skill_id) ->
        {:error, :unknown_skill}

      true ->
        %SkipCheck{learner_id: id, skill_id: skill_id, source: source}
        |> SkipCheck.changeset(Map.drop(attrs, [:skill_id, :source]))
        |> insert_skip_check()
    end
  end

  defp insert_skip_check(changeset) do
    Repo.insert(changeset,
      on_conflict: {:replace, [:verdict, :question, :answer, :reason, :source, :updated_at]},
      conflict_target: [:learner_id, :skill_id],
      returning: true
    )
  end

  @doc "The learner's checks."
  @spec list_skip_checks(Scope.t()) :: [SkipCheck.t()]
  def list_skip_checks(%Scope{learner: %Learner{id: id}}),
    do: Repo.all(from c in SkipCheck, where: c.learner_id == ^id, order_by: c.id)

  @doc "Deletes the learner's check for `skill_id` and returns it, so Undo can put it back."
  @spec clear_skip_check(Scope.t(), integer()) ::
          {:ok, SkipCheck.t()} | {:error, :not_found | Ecto.Changeset.t()}
  def clear_skip_check(%Scope{learner: %Learner{id: id}}, skill_id) when is_integer(skill_id) do
    case Repo.get_by(SkipCheck, learner_id: id, skill_id: skill_id) do
      nil -> {:error, :not_found}
      row -> Repo.delete(row)
    end
  end

  @doc "Puts back a check `clear_skip_check/2` returned, with its source; `:unknown_skill` when the skill is gone."
  @spec restore_skip_check(Scope.t(), SkipCheck.t()) ::
          {:ok, SkipCheck.t()} | {:error, Ecto.Changeset.t() | :unknown_skill}
  def restore_skip_check(%Scope{learner: %Learner{id: id}} = scope, %SkipCheck{} = row) do
    if Skills.visible?(scope, row.skill_id) do
      %SkipCheck{learner_id: id, skill_id: row.skill_id, source: row.source}
      |> SkipCheck.changeset(Map.take(row, [:verdict, :question, :answer, :reason]))
      |> insert_skip_check()
    else
      {:error, :unknown_skill}
    end
  end
end
