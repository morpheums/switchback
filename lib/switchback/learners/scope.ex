defmodule Switchback.Learners.Scope do
  @moduledoc "The caller's identity, passed first to every context function and coach tool."

  alias Switchback.Learners.Learner

  @enforce_keys [:learner]
  defstruct [:learner]

  @type t :: %__MODULE__{learner: Learner.t()}

  @doc "Builds a scope for a learner, or nil when there is none."
  @spec for_learner(Learner.t() | nil) :: t() | nil
  def for_learner(%Learner{} = learner), do: %__MODULE__{learner: learner}
  def for_learner(nil), do: nil
end
