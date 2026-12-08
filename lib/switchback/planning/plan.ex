defmodule Switchback.Planning.Plan do
  @moduledoc """
  A derived learning path: the gap, the ordered steps and the schedule's totals.

  The embedded fields are what a stored version keeps. `schedule` and `estimates` are
  rebuilt by `Switchback.Planning.plan/5`, so they are virtual.
  """

  use Ecto.Schema

  alias Switchback.Planning.{Estimate, GapItem, Schedule, Step}

  @primary_key false
  embedded_schema do
    embeds_many :gap_items, GapItem
    embeds_many :steps, Step
    field :finish_date, :date
    field :total_hours, :integer, default: 0
    field :total_sessions, :integer, default: 0
    field :weeks, :integer, default: 0
    field :schedule, :any, virtual: true
    field :estimates, :any, virtual: true
  end

  @type t :: %__MODULE__{
          gap_items: [GapItem.t()],
          steps: [Step.t()],
          finish_date: Date.t() | nil,
          total_hours: non_neg_integer(),
          total_sessions: non_neg_integer(),
          weeks: non_neg_integer(),
          schedule: Schedule.t() | nil,
          estimates: %{pos_integer() => Estimate.t()} | nil
        }
end
