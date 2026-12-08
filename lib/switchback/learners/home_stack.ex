defmodule Switchback.Learners.HomeStack do
  @moduledoc """
  Reads a home stack from a skill profile, whatever its source: a CV, answers or skills added by hand.

  Pure: no Repo and no HTTP.
  """

  alias Switchback.Tiers

  @typedoc "A profile row with its skill: the fields this reads."
  @type row :: %{
          skill: %{name: String.t(), kind: atom()},
          level: integer(),
          years: number() | nil
        }

  @doc """
  The tiers-table stack of the language the profile rates highest, or nil when no language on
  it is a stack the table has. A tie on level goes to more years, then to the later stack name.
  """
  @spec from_profile([row()]) :: String.t() | nil
  def from_profile(rows) when is_list(rows) do
    rows
    |> Enum.filter(&(&1.skill.kind == :language))
    |> Enum.map(&{Tiers.stack_for_language(&1.skill.name), &1})
    |> Enum.reject(fn {stack, _row} -> is_nil(stack) end)
    |> Enum.max_by(fn {stack, row} -> {row.level, row.years || 0, stack} end, fn -> nil end)
    |> case do
      nil -> nil
      {stack, _row} -> stack
    end
  end
end
