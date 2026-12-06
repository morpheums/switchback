defmodule Switchback.Paths.SessionLog do
  @moduledoc "Minutes a learner spent on one skill on one day; progress is keyed by skill, not by step."

  use Ecto.Schema
  import Ecto.Changeset

  schema "session_logs" do
    field :on, :date
    field :minutes, :integer

    belongs_to :learner, Switchback.Learners.Learner
    belongs_to :skill, Switchback.Skills.Skill

    timestamps(type: :utc_datetime, updated_at: false)
  end

  @type t :: %__MODULE__{}

  @doc "A session for the day; learner and skill are set by the caller, never cast."
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(log, attrs) do
    log
    |> cast(attrs, [:on, :minutes])
    |> validate_required([:on, :minutes])
    |> validate_number(:minutes, greater_than: 0)
    |> unique_constraint([:learner_id, :skill_id, :on])
  end
end
