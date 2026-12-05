defmodule Switchback.Paths do
  @moduledoc "Loads one learner's data through the contexts and plans their path."

  import Ecto.Query

  alias Switchback.{Clock, Learners, Planning, Repo, Skills}
  alias Switchback.Learners.Scope
  alias Switchback.Paths.SessionLog

  @doc "The learner's current plan, or `{:error, :no_goal}` when they have no goal."
  @spec current(Scope.t()) :: {:ok, Planning.Plan.t()} | {:error, :no_goal}
  def current(%Scope{learner: learner} = scope) do
    case Learners.get_goal(scope) do
      nil ->
        {:error, :no_goal}

      goal ->
        learner = Learners.get_learner(learner.id)

        prefs = %{
          minutes_per_day: learner.minutes_per_day,
          weekdays: learner.weekdays,
          order_preferences: learner.order_preferences,
          home_stack: learner.home_stack,
          logged_minutes: logged_minutes(scope)
        }

        goal = %{skills: Learners.list_goal_skills(scope), target_stack: goal.target_stack}

        plan =
          Planning.plan(
            Learners.list_profile(scope),
            goal,
            Skills.graph(scope),
            prefs,
            Clock.today()
          )

        {:ok, plan}
    end
  end

  @doc "Logs one session of the learner's daily minutes against the current step."
  @spec record_session(Scope.t(), Date.t()) ::
          {:ok, SessionLog.t()} | {:error, :no_goal | :no_step}
  def record_session(%Scope{learner: learner} = scope, %Date{} = today) do
    with {:ok, plan} <- current(scope),
         %{skill_id: skill_id} <- current_step(plan) do
      minutes = Learners.get_learner(learner.id).minutes_per_day

      Repo.insert(%SessionLog{
        learner_id: learner.id,
        skill_id: skill_id,
        on: today,
        minutes: minutes
      })
    else
      nil -> {:error, :no_step}
      {:error, _} = error -> error
    end
  end

  @doc """
  Where the current step stands: `:in_progress`, or `:done_or_more` once its planned time is used.
  """
  @spec session_state(Scope.t(), Date.t()) :: {:ok, map()} | {:error, :no_goal | :no_step}
  def session_state(%Scope{} = scope, %Date{} = today) do
    with {:ok, plan} <- current(scope),
         %{skill_id: skill_id} = step <- current_step(plan) do
      estimate = plan.estimates[skill_id]
      logged = Map.get(logged_minutes(scope), skill_id, 0)

      {:ok,
       %{
         step: step,
         state: if(estimate.total == 0, do: :done_or_more, else: :in_progress),
         planned_minutes: (estimate.total + estimate.logged) * 60,
         logged_minutes: logged,
         remaining_hours: estimate.total,
         logged_today?: logged_on?(scope, skill_id, today)
       }}
    else
      nil -> {:error, :no_step}
      {:error, _} = error -> error
    end
  end

  @doc "Raises the profile level for a step's skill to its target. The goal's `level_at_add` is kept."
  @spec complete_step(Scope.t(), pos_integer()) ::
          {:ok, struct()} | {:error, :no_goal | :not_a_step | term()}
  def complete_step(%Scope{} = scope, skill_id) do
    with {:ok, plan} <- current(scope),
         %{target_level: target, held_level: held} <-
           Enum.find(plan.steps, &(&1.skill_id == skill_id)) do
      level = max(target, held)
      Learners.put_profile_skill(scope, %{skill_id: skill_id, level: level}, confirm: true)
    else
      nil -> {:error, :not_a_step}
      {:error, _} = error -> error
    end
  end

  defp current_step(plan), do: Enum.find(plan.steps, &(&1.held_level < &1.target_level))

  defp logged_minutes(%Scope{learner: %{id: id}}) do
    from(s in SessionLog,
      where: s.learner_id == ^id,
      group_by: s.skill_id,
      select: {s.skill_id, sum(s.minutes)}
    )
    |> Repo.all()
    |> Map.new()
  end

  defp logged_on?(%Scope{learner: %{id: id}}, skill_id, day) do
    Repo.exists?(
      from s in SessionLog,
        where: s.learner_id == ^id and s.skill_id == ^skill_id and s.on == ^day
    )
  end
end
