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
    field :order_waivers, {:array, {:array, :integer}}, default: []
    field :coach_on, :boolean, default: true
    field :last_seen_at, :utc_datetime

    timestamps(type: :utc_datetime)
  end

  @type t :: %__MODULE__{}

  @doc "Profile fields only. The time budget goes through `budget_changeset/2`; waivers and `coach_on` are never cast."
  def changeset(learner, attrs) do
    learner
    |> cast(attrs, [:display_name, :home_stack, :order_preferences])
    |> validate_length(:display_name, max: 80)
    |> validate_length(:home_stack, max: 80)
  end

  @doc "Time budget: 10 to 240 minutes a day on at least one weekday (1 is Monday)."
  def budget_changeset(learner, attrs) do
    learner
    |> cast(attrs, [:minutes_per_day, :weekdays])
    |> validate_required([:minutes_per_day, :weekdays])
    |> validate_number(:minutes_per_day, greater_than_or_equal_to: 10, less_than_or_equal_to: 240)
    |> validate_length(:weekdays, min: 1)
    |> validate_subset(:weekdays, Enum.to_list(1..7))
    |> update_change(:weekdays, &(&1 |> Enum.uniq() |> Enum.sort()))
  end
end
