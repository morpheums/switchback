defmodule Switchback.Learners.Scope do
  @moduledoc "The caller's identity, passed first to every context function and coach tool."

  alias Switchback.Learners.Learner

  defstruct learner: nil

  @type t :: %__MODULE__{learner: Learner.t() | nil}

  @doc "Builds a scope for a learner, or nil when there is none."
  def for_learner(%Learner{} = learner), do: %__MODULE__{learner: learner}
  def for_learner(nil), do: nil
end
