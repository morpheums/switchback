defmodule Switchback.Paths do
  @moduledoc "Loads one learner's data through the contexts and plans their path."

  alias Switchback.{Clock, Learners, Planning, Skills}
  alias Switchback.Learners.Scope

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
          home_stack: learner.home_stack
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
end
