defmodule Switchback.Paths.PlanVersion do
  @moduledoc "One stored version of a learner's plan; the snapshot is the embedded `%Plan{}` as JSON."

  use Ecto.Schema
  import Ecto.Changeset

  alias Switchback.Planning.{GapItem, Plan}

  # Keeps the credit keys loaded as atoms before `String.to_existing_atom/1` meets them.
  @credit_keys [:basis, :verdict, :check_source, :generic_percent]

  schema "plan_versions" do
    field :number, :integer
    field :cause, :string
    field :author, Ecto.Enum, values: [:you, :coach, :editor], default: :you
    embeds_one :snapshot, Plan, on_replace: :update
    belongs_to :learner, Switchback.Learners.Learner

    timestamps(type: :utc_datetime, updated_at: false)
  end

  @type t :: %__MODULE__{}

  @doc "A new version of `plan` for the learner; learner, number and author are set here, never cast."
  @spec build(pos_integer(), pos_integer(), Plan.t(), String.t(), :you | :coach | :editor) ::
          Ecto.Changeset.t()
  def build(learner_id, number, %Plan{} = plan, cause, author \\ :you) do
    %__MODULE__{learner_id: learner_id, snapshot: content(plan), author: author}
    |> change(number: number)
    |> changeset(%{cause: cause})
  end

  @doc "Validates a version; the number and snapshot are set by `build/4`, never cast."
  @spec changeset(t() | Ecto.Changeset.t(), map()) :: Ecto.Changeset.t()
  def changeset(version, attrs) do
    version
    |> cast(attrs, [:cause])
    |> validate_required([:cause, :number, :snapshot])
    |> validate_number(:number, greater_than: 0)
    |> unique_constraint([:learner_id, :number])
  end

  @doc "The plan without the fields a version does not keep (they are rebuilt from live data)."
  @spec content(Plan.t()) :: Plan.t()
  def content(%Plan{} = plan), do: %{plan | schedule: nil, estimates: nil}

  @doc "The plan content that decides whether a new version is due; the finish date moves with today."
  @spec comparable(Plan.t()) :: Plan.t()
  def comparable(%Plan{} = plan) do
    plan = content(plan)
    %{plan | finish_date: nil, gap_items: Enum.map(plan.gap_items, &generic_defaults/1)}
  end

  # A credit stored before checks existed reads as the same generic credit, so it stores no new version.
  defp generic_defaults(%GapItem{skip_credit: %{percent: percent} = credit} = item) do
    defaults = %{basis: "generic", verdict: nil, check_source: nil, generic_percent: percent}
    %{item | skip_credit: Map.merge(defaults, credit)}
  end

  defp generic_defaults(item), do: item

  @doc "Puts back the atom keys JSON turned into strings."
  @spec restore(t()) :: t()
  def restore(%__MODULE__{snapshot: %Plan{} = plan} = version) do
    items = Enum.map(plan.gap_items, &restore_item/1)
    %{version | snapshot: %{plan | gap_items: items}}
  end

  defp restore_item(%GapItem{skip_credit: %{} = credit} = item) do
    %{item | skip_credit: Map.new(credit, fn {k, v} -> {to_existing_atom(k), v} end)}
  end

  defp restore_item(item), do: item

  defp to_existing_atom(key) when is_binary(key),
    do: Enum.find(@credit_keys, &(Atom.to_string(&1) == key)) || String.to_existing_atom(key)

  defp to_existing_atom(key), do: key
end
