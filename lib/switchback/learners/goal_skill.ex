defmodule Switchback.Learners.GoalSkill do
  @moduledoc "One skill the goal needs, with the level held when it was added so finished steps stay done."

  use Ecto.Schema
  import Ecto.Changeset

  schema "goal_skills" do
    field :target_level, :integer
    field :level_at_add, :integer, default: 0
    field :auto_added, :boolean, default: false
    field :removed, :boolean, default: false

    belongs_to :goal, Switchback.Learners.Goal
    belongs_to :skill, Switchback.Skills.Skill

    timestamps(type: :utc_datetime)
  end

  @type t :: %__MODULE__{}

  @doc false
  def changeset(goal_skill, attrs) do
    goal_skill
    |> cast(attrs, [:skill_id, :target_level])
    |> validate_required([:skill_id, :target_level])
    |> validate_number(:target_level, greater_than_or_equal_to: 1, less_than_or_equal_to: 5)
    |> unique_constraint([:goal_id, :skill_id])
  end
end
