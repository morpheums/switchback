defmodule Switchback.Learners.Goal do
  @moduledoc "A learner's one goal: a role, a project or a new stack."

  use Ecto.Schema
  import Ecto.Changeset

  @kinds [:role, :project, :stack]

  schema "goals" do
    field :kind, Ecto.Enum, values: @kinds
    field :title, :string
    field :template_key, :string
    field :target_stack, :string

    belongs_to :learner, Switchback.Learners.Learner
    has_many :goal_skills, Switchback.Learners.GoalSkill

    timestamps(type: :utc_datetime)
  end

  @type t :: %__MODULE__{}

  @doc "Goal kinds."
  def kinds, do: @kinds

  @doc false
  def changeset(goal, attrs) do
    goal
    |> cast(attrs, [:kind, :title, :template_key, :target_stack])
    |> validate_required([:kind, :title])
    |> validate_length(:title, max: 160)
    |> validate_length(:template_key, max: 80)
    |> validate_length(:target_stack, max: 80)
    |> unique_constraint(:learner_id)
  end
end
