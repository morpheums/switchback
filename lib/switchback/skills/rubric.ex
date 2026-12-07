defmodule Switchback.Skills.Rubric do
  @moduledoc """
  The 1 to 5 level rubric, read from `priv/data/level_rubric.json` at compile time: years,
  depth and recency for each level. Pure: no Repo and no HTTP.
  """

  @path Path.expand("../../../priv/data/level_rubric.json", __DIR__)
  @external_resource @path
  @data @path |> File.read!() |> Jason.decode!()

  @levels for l <- @data["levels"],
              do: %{
                level: l["level"],
                name: l["name"],
                years: l["years"],
                min_years: l["min_years"],
                depth: l["depth"],
                recency: l["recency"]
              }

  @type level :: %{
          level: 1..5,
          name: String.t(),
          years: String.t(),
          min_years: number(),
          depth: String.t(),
          recency: String.t()
        }

  @doc "The five levels, lowest first."
  @spec levels() :: [level()]
  def levels, do: @levels

  @doc "The level names, lowest first."
  @spec names() :: [String.t()]
  def names, do: Enum.map(@levels, & &1.name)

  @doc ~s(One reply button per level, lowest first: its years without "about", as in "4 to 7 years".)
  @spec year_replies() :: [String.t()]
  def year_replies do
    for %{years: years} <- @levels do
      {first, rest} = years |> String.replace_prefix("about ", "") |> String.split_at(1)
      String.upcase(first) <> rest
    end
  end

  @doc "The level a number of years reads as on its own, from each level's `min_years`."
  @spec level_for_years(number()) :: 1..5
  def level_for_years(years) when is_number(years) and years >= 0 do
    @levels |> Enum.filter(&(years >= &1.min_years)) |> List.last() |> Map.fetch!(:level)
  end

  @doc "The line under the levels: years are one input, never the whole score."
  @spec note() :: String.t()
  def note, do: @data["note"]

  @doc "One level as a line of text, as the coach reads it."
  @spec line(level()) :: String.t()
  def line(%{level: n, name: name, years: years, depth: depth, recency: recency}),
    do: "#{n} #{name}: #{years}; #{depth}; #{recency}."

  @doc "The whole rubric as text: one line per level, then the note."
  @spec text() :: String.t()
  def text, do: Enum.map_join(@levels, "\n", &line/1) <> "\n" <> note()
end
