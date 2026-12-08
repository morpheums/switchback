defmodule Switchback.Planning.Schedule.Slot do
  @moduledoc "One step with its session count and dates; a step with no hours has none."

  @enforce_keys [:step, :hours, :sessions, :dates]
  defstruct [:step, :hours, :sessions, :start_date, :end_date, :dates]

  @type t :: %__MODULE__{
          step: Switchback.Planning.Step.t(),
          hours: number(),
          sessions: non_neg_integer(),
          start_date: Date.t() | nil,
          end_date: Date.t() | nil,
          dates: [Date.t()]
        }
end
