defmodule Switchback.Learners.SkipCheck do
  @moduledoc "One coach check of a skip credit: the verdict, the question, the quoted answer and why."

  use Ecto.Schema
  import Ecto.Changeset

  @verdicts [:shown, :partly, :not_shown]
  @sources [:coach, :editor]

  schema "skip_checks" do
    field :verdict, Ecto.Enum, values: @verdicts
    field :question, :string
    field :answer, :string
    field :reason, :string
    field :source, Ecto.Enum, values: @sources, default: :coach

    belongs_to :learner, Switchback.Learners.Learner
    belongs_to :skill, Switchback.Skills.Skill

    timestamps(type: :utc_datetime)
  end

  @type t :: %__MODULE__{}

  @doc "Verdicts a check can carry."
  def verdicts, do: @verdicts

  @doc "Where a check can come from."
  def sources, do: @sources

  @doc "Casts the verdict and the words; learner, skill and source are set by the server, never cast."
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(check, attrs) do
    check
    |> cast(attrs, [:verdict, :question, :answer, :reason])
    |> validate_required([:verdict, :question, :answer, :reason])
    |> validate_length(:question, max: 500)
    |> validate_length(:answer, max: 500)
    |> validate_length(:reason, max: 300)
    |> unique_constraint([:learner_id, :skill_id])
  end
end
