defmodule Switchback.Planning.GapItem do
  @moduledoc "One row of the gap analysis; embedded so stored snapshots reuse it as is."

  use Ecto.Schema

  @statuses [:missing, :partial, :held]

  @enforce_keys [:skill_id, :skill_name, :held_level, :target_level, :status]
  @primary_key false
  embedded_schema do
    field :skill_id, :integer
    field :skill_name, :string
    field :held_level, :integer
    field :target_level, :integer
    field :status, Ecto.Enum, values: @statuses
    field :auto_added, :boolean, default: false
    field :reason, :string
    field :skip_credit, :map
  end

  @type status :: :missing | :partial | :held
  @type t :: %__MODULE__{
          skill_id: pos_integer(),
          skill_name: String.t() | nil,
          held_level: 0..5,
          target_level: 1..5,
          status: status(),
          auto_added: boolean(),
          reason: String.t() | nil,
          skip_credit: map() | nil
        }

  @doc """
  Status from the held and target levels.

      iex> Switchback.Planning.GapItem.status(0, 3)
      :missing
      iex> Switchback.Planning.GapItem.status(2, 3)
      :partial
      iex> Switchback.Planning.GapItem.status(3, 3)
      :held
  """
  @spec status(non_neg_integer(), pos_integer()) :: status()
  def status(held, _target) when held <= 0, do: :missing
  def status(held, target) when held < target, do: :partial
  def status(_held, _target), do: :held
end
