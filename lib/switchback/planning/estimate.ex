defmodule Switchback.Planning.Estimate do
  @moduledoc """
  Hours for one gap item, with the breakdown the UI prints.

  Base hours are the authored hours for level 0 to 5. The level curve gives the share of them
  needed to reach each level, so held-to-target costs the difference. A far stack adds a share
  of that, then skip credit takes a percentage of the result. A credit that rounds to no hours
  is left out of `credit`, and the reason still names it. Pure: no Repo and no HTTP.
  """

  alias Switchback.Tiers

  @curve %{0 => 0.0, 1 => 0.10, 2 => 0.25, 3 => 0.40, 4 => 0.70, 5 => 1.0}
  @full_credit_level 3
  @minimum_hours 1

  @enforce_keys [:base, :distance, :distance_addition, :credit, :logged, :total, :reason]
  defstruct @enforce_keys

  @type credit :: %{
          optional(:skill_id) => pos_integer(),
          optional(:source) => String.t(),
          optional(:reason) => String.t(),
          skill_name: String.t(),
          level: 1..5,
          percent: 1..90,
          hours: non_neg_integer()
        }
  @type t :: %__MODULE__{
          base: non_neg_integer(),
          distance: Tiers.distance(),
          distance_addition: non_neg_integer(),
          credit: credit() | nil,
          logged: non_neg_integer(),
          total: non_neg_integer(),
          reason: String.t()
        }

  @doc """
  Hours from `held` to `target`, with the breakdown.

  Options: `:distance` (default `:same`), `:credit` (a `Switchback.Planning.SkipCredit`, at least
  `%{skill_name:, level:, percent:}`) and `:logged_minutes` already spent on this skill.

      iex> e = Switchback.Planning.Estimate.estimate(70, 0, 3, distance: :far)
      iex> {e.base, e.distance_addition, e.total}
      {28, 7, 35}
      iex> Switchback.Planning.Estimate.estimate(70, 3, 3).total
      0
      iex> Switchback.Planning.Estimate.estimate(20, 2, 3).total
      3
  """
  @spec estimate(number(), 0..5, 1..5, keyword()) :: t()
  def estimate(base_hours, held, target, opts \\ []) do
    distance = Keyword.get(opts, :distance, :same)
    logged = opts |> Keyword.get(:logged_minutes, 0) |> max(0) |> Kernel./(60) |> round()

    if held >= target do
      done(distance)
    else
      raw = base_hours * (Map.fetch!(@curve, target) - Map.fetch!(@curve, held))
      base = max(round(raw), @minimum_hours)
      adjusted = max(round(raw * Tiers.factor(distance)), base)
      source = Keyword.get(opts, :credit)
      credit = credit(source, adjusted)
      credit_hours = if credit, do: credit.hours, else: 0
      net = max(adjusted - credit_hours, @minimum_hours)

      build(
        %{
          base: base,
          distance: distance,
          distance_addition: adjusted - base,
          credit: credit,
          logged: logged,
          total: max(net - logged, 0)
        },
        source
      )
    end
  end

  defp done(distance) do
    build(%{base: 0, distance: distance, distance_addition: 0, credit: nil, logged: 0, total: 0})
  end

  defp credit(nil, _adjusted), do: nil

  defp credit(%{percent: percent, level: level} = source, adjusted) do
    scale = min(level, @full_credit_level) / @full_credit_level

    hours =
      adjusted |> Kernel.*(percent / 100 * scale) |> round() |> min(adjusted - @minimum_hours)

    if hours > 0, do: Map.put(source, :hours, hours)
  end

  defp build(fields, source \\ nil),
    do: struct!(__MODULE__, Map.put(fields, :reason, reason(fields, source)))

  defp reason(%{total: 0, base: 0}, _source), do: "Already at the target level."

  defp reason(e, source) do
    far = if e.distance_addition > 0, do: " + #{e.distance_addition} h for a #{e.distance} stack"

    case {e.credit, source} do
      {nil, %{skill_name: name, level: level}} ->
        "#{e.base} h base#{far}. You know #{name} at level #{level}, which saves less than an hour."

      {nil, nil} when is_nil(far) ->
        "#{e.base} h base. Nothing you know shortens it."

      {nil, nil} ->
        "#{e.base} h base#{far}"

      {c, _source} ->
        "#{e.base} h base#{far} - #{c.hours} h, you know #{c.skill_name} at level #{c.level}"
    end
  end
end
