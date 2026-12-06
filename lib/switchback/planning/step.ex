defmodule Switchback.Planning.Step do
  @moduledoc "One step of the learning path; embedded so stored path versions reuse it as is."

  use Ecto.Schema

  @enforce_keys [:skill_id, :skill_name, :position, :reason]
  @primary_key false
  embedded_schema do
    field :skill_id, :integer
    field :skill_name, :string
    field :position, :integer
    field :held_level, :integer
    field :target_level, :integer
    field :auto_added, :boolean, default: false
    field :reason, :string
  end

  @type t :: %__MODULE__{
          skill_id: pos_integer(),
          skill_name: String.t() | nil,
          position: pos_integer(),
          held_level: 0..5 | nil,
          target_level: 1..5 | nil,
          auto_added: boolean(),
          reason: String.t()
        }

  @doc "Whether the step still has something to learn: the held level is below the target."
  @spec open?(t()) :: boolean()
  def open?(%__MODULE__{held_level: held, target_level: target}), do: (held || 0) < target
end
