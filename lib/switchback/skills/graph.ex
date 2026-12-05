defmodule Switchback.Skills.Graph do
  @moduledoc "The skill graph as plain data, for the pure planning core."

  alias Switchback.Skills.{Skill, Transfer}

  @enforce_keys [:skills, :hard, :recommended, :transfers, :parents]
  defstruct [:skills, :hard, :recommended, :transfers, :parents]

  @type id :: pos_integer()
  @type t :: %__MODULE__{
          skills: %{id() => %Skill{}},
          hard: %{id() => [id()]},
          recommended: %{id() => [id()]},
          transfers: [%Transfer{}],
          parents: %{id() => id()}
        }
end
