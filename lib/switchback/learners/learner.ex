defmodule Switchback.Learners.Learner do
  @moduledoc "One person's record. There are no accounts: the id lives in a signed cookie or a resume token."

  use Ecto.Schema
  import Ecto.Changeset

  schema "learners" do
    field :display_name, :string
    field :home_stack, :string
    field :minutes_per_day, :integer, default: 20
    field :weekdays, {:array, :integer}, default: [1, 2, 3, 4, 5]
    field :order_preferences, {:array, :integer}, default: []
    field :last_seen_at, :utc_datetime

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(learner, attrs) do
    learner
    |> cast(attrs, [
      :display_name,
      :home_stack,
      :minutes_per_day,
      :weekdays,
      :order_preferences,
      :last_seen_at
    ])
    |> validate_length(:display_name, max: 80)
    |> validate_length(:home_stack, max: 80)
    |> validate_number(:minutes_per_day, greater_than: 0, less_than_or_equal_to: 480)
    |> validate_subset(:weekdays, Enum.to_list(1..7))
  end
end
