defmodule Switchback.Paths.SessionLog do
  @moduledoc "Minutes a learner spent on one skill on one day; progress is keyed by skill, not by step."

  use Ecto.Schema

  schema "session_logs" do
    field :on, :date
    field :minutes, :integer

    belongs_to :learner, Switchback.Learners.Learner
    belongs_to :skill, Switchback.Skills.Skill

    timestamps(type: :utc_datetime, updated_at: false)
  end
end
