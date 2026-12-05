defmodule Switchback.Learners do
  @moduledoc "Public API for learners: resume token, profile, goal, time budget and order preferences."

  import Ecto.Query, only: [from: 2]

  alias Switchback.Learners.{Goal, GoalSkill, Learner, ProfileSkill, Scope}
  alias Switchback.Repo
  alias Switchback.Skills
  alias Switchback.Skills.Skill

  @salt "switchback resume token"
  @max_age 180 * 24 * 60 * 60

  @doc "Creates a learner with the defaults: 20 minutes a day, Monday to Friday."
  def create_learner, do: Repo.insert(Learner.changeset(%Learner{}, %{}))

  @doc "Fetches a learner by id, or nil. Used to build a scope, so it takes no scope."
  def get_learner(id) when is_integer(id), do: Repo.get(Learner, id)
  def get_learner(_), do: nil

  @doc "Records a visit at `at`, which defaults to now."
  def touch_last_seen(%Scope{learner: %Learner{} = learner}, at \\ DateTime.utc_now()) do
    learner
    |> Learner.changeset(%{last_seen_at: DateTime.truncate(at, :second)})
    |> Repo.update()
  end

  @doc "Signs a token for the scope's learner. `secret` is an endpoint or secret key base."
  def sign_resume_token(%Scope{learner: %Learner{id: id}}, secret),
    do: Phoenix.Token.sign(secret, @salt, id, max_age: @max_age)

  @doc "Verifies a token and returns the learner it names."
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
  def list_profile(%Scope{learner: %Learner{id: id}}) do
    Repo.all(from p in ProfileSkill, where: p.learner_id == ^id, order_by: p.skill_id)
  end

  @doc """
  Inserts or updates the learner's row for `attrs.skill_id`.

  The skill must be in the graph or be this learner's own custom skill.
  """
  def put_profile_skill(%Scope{learner: %Learner{id: id}}, attrs) when is_map(attrs) do
    skill_id = attrs[:skill_id] || attrs["skill_id"]

    if skill_visible?(id, skill_id) do
      row =
        Repo.get_by(ProfileSkill, learner_id: id, skill_id: skill_id) ||
          %ProfileSkill{learner_id: id}

      row
      |> ProfileSkill.changeset(attrs)
      |> Repo.insert_or_update()
    else
      {:error, :unknown_skill}
    end
  end

  @doc "Deletes the learner's row for `skill_id`."
  def remove_profile_skill(%Scope{} = scope, skill_id) do
    with {:ok, row} <- fetch_profile_skill(scope, skill_id), do: Repo.delete(row)
  end

  @doc "Marks one row as confirmed by the learner."
  def confirm_profile_skill(%Scope{} = scope, skill_id) do
    with {:ok, row} <- fetch_profile_skill(scope, skill_id) do
      row |> Ecto.Changeset.change(confirmed: true) |> Repo.update()
    end
  end

  @doc "Confirms every unconfirmed row and returns how many changed."
  def confirm_all(%Scope{learner: %Learner{id: id}}) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)
    query = from p in ProfileSkill, where: p.learner_id == ^id and not p.confirmed

    {count, _} = Repo.update_all(query, set: [confirmed: true, updated_at: now])
    count
  end

  @doc "The scope's goal, or nil."
  def get_goal(%Scope{learner: %Learner{id: id}}), do: Repo.get_by(Goal, learner_id: id)

  @doc "The goal's skills in skill order. Soft-removed rows are left out unless `include_removed: true`."
  def list_goal_skills(%Scope{} = scope, opts \\ []) do
    case get_goal(scope) do
      nil ->
        []

      goal ->
        query = from g in GoalSkill, where: g.goal_id == ^goal.id, order_by: g.skill_id
        query = if opts[:include_removed], do: query, else: from(g in query, where: not g.removed)
        Repo.all(query)
    end
  end

  @doc """
  Replaces the learner's goal.

  Pass `%{template: slug}` for a role or stack template, or `%{kind:, title:}` with an
  optional `:target_stack` and `:skills` (maps of `skill_id` and `target_level`) for a manual goal.
  Nothing changes when any part is rejected.
  """
  def set_goal(%Scope{learner: %Learner{id: id}}, %{template: slug}) when is_binary(slug) do
    case Skills.get_template(slug) do
      nil ->
        {:error, :unknown_template}

      template ->
        attrs = %{
          kind: template.kind,
          title: template.name,
          template_key: slug,
          target_stack: if(template.kind == :stack, do: template.name)
        }

        rows =
          for %{skill: name, level: level} <- template.skills,
              %Skill{id: skill_id} <- [Skills.get_by_name(name)],
              do: {skill_id, level}

        replace_goal(id, attrs, rows)
    end
  end

  def set_goal(%Scope{learner: %Learner{id: id}}, attrs) when is_map(attrs) do
    {skills, attrs} = Map.pop(attrs, :skills, [])
    rows = for s <- skills, do: {s[:skill_id], s[:target_level]}
    replace_goal(id, attrs, rows)
  end

  @doc "Adds a goal skill, or brings back a removed one at the new level. The goal must exist."
  def add_goal_skill(%Scope{learner: %Learner{id: id}} = scope, attrs) when is_map(attrs) do
    with %Goal{} = goal <- get_goal(scope) || {:error, :no_goal},
         skill_id = attrs[:skill_id] || attrs["skill_id"],
         true <- skill_visible?(id, skill_id) || {:error, :unknown_skill} do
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
  def remove_goal_skill(%Scope{} = scope, skill_id) do
    with %Goal{} = goal <- get_goal(scope) || {:error, :no_goal},
         %GoalSkill{} = row <-
           Repo.get_by(GoalSkill, goal_id: goal.id, skill_id: skill_id) || {:error, :not_found} do
      row |> Ecto.Changeset.change(removed: true) |> Repo.update()
    end
  end

  @doc "Sets minutes a day and weekdays (1 is Monday). Returns the updated learner."
  def set_time_budget(%Scope{learner: %Learner{id: id}}, attrs) when is_map(attrs) do
    Learner |> Repo.get!(id) |> Learner.budget_changeset(attrs) |> Repo.update()
  end

  @doc "Stores the learner's preferred skill order as skill ids. Returns the updated learner."
  def set_order_preferences(%Scope{learner: %Learner{id: id}}, skill_ids)
      when is_list(skill_ids) do
    if skill_ids == Enum.uniq(skill_ids) and Enum.all?(skill_ids, &skill_visible?(id, &1)) do
      Learner
      |> Repo.get!(id)
      |> Ecto.Changeset.change(order_preferences: skill_ids)
      |> Repo.update()
    else
      {:error, :unknown_skill}
    end
  end

  defp replace_goal(learner_id, attrs, rows) do
    changeset = Goal.changeset(%Goal{learner_id: learner_id}, attrs)

    with {:ok, resolved} <- resolve_rows(learner_id, rows, changeset.valid?),
         true <- changeset.valid? || {:error, %{changeset | action: :insert}} do
      Repo.transaction(fn ->
        Repo.delete_all(from g in Goal, where: g.learner_id == ^learner_id)
        goal = Repo.insert!(changeset)
        Enum.each(resolved, &insert_goal_skill(goal, learner_id, &1))
        goal
      end)
    end
  end

  defp resolve_rows(_learner_id, _rows, false), do: {:ok, []}

  defp resolve_rows(learner_id, rows, true) do
    Enum.reduce_while(rows, {:ok, []}, fn {skill_id, level}, {:ok, acc} ->
      changeset = GoalSkill.changeset(%GoalSkill{}, %{skill_id: skill_id, target_level: level})

      cond do
        not skill_visible?(learner_id, skill_id) -> {:halt, {:error, :unknown_skill}}
        not changeset.valid? -> {:halt, {:error, changeset}}
        true -> {:cont, {:ok, [{skill_id, level} | acc]}}
      end
    end)
    |> case do
      {:ok, acc} -> {:ok, Enum.reverse(acc)}
      error -> error
    end
  end

  defp insert_goal_skill(goal, learner_id, {skill_id, level}) do
    %GoalSkill{goal_id: goal.id, level_at_add: held_level(learner_id, skill_id)}
    |> GoalSkill.changeset(%{skill_id: skill_id, target_level: level})
    |> Repo.insert!()
  end

  defp held_level(learner_id, skill_id) do
    Repo.one(
      from p in ProfileSkill,
        where: p.learner_id == ^learner_id and p.skill_id == ^skill_id,
        select: p.level
    ) || 0
  end

  defp fetch_profile_skill(%Scope{learner: %Learner{id: id}}, skill_id) do
    case Repo.get_by(ProfileSkill, learner_id: id, skill_id: skill_id) do
      nil -> {:error, :not_found}
      row -> {:ok, row}
    end
  end

  defp skill_visible?(learner_id, skill_id) when is_integer(skill_id) do
    Repo.exists?(
      from s in Skill,
        where: s.id == ^skill_id and (is_nil(s.learner_id) or s.learner_id == ^learner_id)
    )
  end

  defp skill_visible?(_learner_id, _skill_id), do: false
end
