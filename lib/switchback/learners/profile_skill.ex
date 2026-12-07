defmodule Switchback.Learners.ProfileSkill do
  @moduledoc "One skill a learner has, with how well, where we learned it and whether they confirmed it."

  use Ecto.Schema
  import Ecto.Changeset

  @sources [:manual, :github, :cv, :answer, :coach]

  schema "profile_skills" do
    field :level, :integer
    field :years, :float
    field :last_used_on, :date
    field :source, Ecto.Enum, values: @sources, default: :manual
    field :confidence, :integer, default: 100
    field :evidence, :string
    field :confirmed, :boolean, default: false

    belongs_to :learner, Switchback.Learners.Learner
    belongs_to :skill, Switchback.Skills.Skill

    timestamps(type: :utc_datetime)
  end

  @type t :: %__MODULE__{}

  @doc "Evidence sources a profile row can carry."
  def sources, do: @sources

  @doc "Changeset for what the learner types; source, confidence and evidence are never cast."
  def changeset(profile_skill, attrs) do
    profile_skill
    |> cast(attrs, [:skill_id, :level, :years, :last_used_on])
    |> validate_required([:skill_id, :level])
    |> validate_number(:level, greater_than_or_equal_to: 1, less_than_or_equal_to: 5)
    |> validate_number(:years,
      greater_than_or_equal_to: 0,
      less_than_or_equal_to: 80,
      message: "Not saved: enter 0 to 80 years."
    )
    |> unique_constraint([:learner_id, :skill_id])
  end

  @doc "Changeset for the coach and the GitHub import: also casts source, confidence and evidence."
  def program_changeset(profile_skill, attrs) do
    profile_skill
    |> changeset(attrs)
    |> cast(attrs, [:source, :confidence, :evidence])
    |> validate_number(:confidence, greater_than_or_equal_to: 0, less_than_or_equal_to: 100)
    |> validate_length(:evidence, max: 2000)
  end
end
