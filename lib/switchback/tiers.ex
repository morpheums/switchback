defmodule Switchback.Tiers do
  @moduledoc """
  How far one stack is from another, read from `STACK_TIERS.md` at compile time.

  Pure: no Repo and no HTTP.
  """

  @external_resource Path.expand("../../STACK_TIERS.md", __DIR__)

  norm = fn name -> name |> String.trim() |> String.downcase() end

  rows =
    @external_resource
    |> File.stream!()
    |> Stream.filter(&String.starts_with?(&1, "| "))
    |> Stream.map(fn line ->
      line |> String.trim() |> String.trim("|") |> String.split("|") |> Enum.map(&String.trim/1)
    end)
    |> Stream.reject(fn [home | _] -> home == "Home stack" end)
    |> Enum.to_list()

  @stacks Enum.map(rows, fn [home | _] -> home end)

  @table Map.new(rows, fn [home, close, medium, far] ->
           targets =
             [close: close, medium: medium, far: far]
             |> Enum.flat_map(fn {tier, cell} ->
               cell |> String.split(",") |> Enum.map(&{norm.(&1), tier})
             end)
             |> Map.new()

           {norm.(home), targets}
         end)

  # "TypeScript" reads as the row "TypeScript (Node.js)".
  @aliases for [home | _] <- rows,
               bare = home |> String.split(" (") |> hd(),
               bare != home,
               into: %{},
               do: {norm.(bare), norm.(home)}

  @factors %{same: 1.0, close: 1.05, medium: 1.1, far: 1.25, unknown: 1.0}

  @typedoc "Distance between two stacks."
  @type distance :: :same | :close | :medium | :far | :unknown

  @doc """
  Distance from a home stack to a target stack.

      iex> Switchback.Tiers.distance("TypeScript (Node.js)", "Elixir")
      :far
      iex> Switchback.Tiers.distance("TypeScript", "Elixir")
      :far
      iex> Switchback.Tiers.distance("Elixir", "Clojure")
      :close
      iex> Switchback.Tiers.distance("Elixir", "Elixir")
      :same
      iex> Switchback.Tiers.distance("Elixir", "Fortran")
      :unknown
  """
  @spec distance(term(), term()) :: distance()
  def distance(home, target) when is_binary(home) and is_binary(target) do
    home_key = key(home)
    target_key = key(target)

    case Map.fetch(@table, home_key) do
      {:ok, _} when home_key == target_key -> :same
      {:ok, targets} -> Map.get(targets, target_key, :unknown)
      :error -> :unknown
    end
  end

  def distance(_home, _target), do: :unknown

  @doc """
  Distance from a home stack to a goal's target stack, which may read "Learn Elixir".
  Nil when either side is missing or the two are the same or unknown, so nothing is measured.

      iex> Switchback.Tiers.distance_to_stack("TypeScript (Node.js)", "Learn Elixir")
      :far
      iex> Switchback.Tiers.distance_to_stack("Elixir", "Learn Elixir")
      nil
      iex> Switchback.Tiers.distance_to_stack(nil, "Elixir")
      nil
  """
  @spec distance_to_stack(term(), term()) :: :close | :medium | :far | nil
  def distance_to_stack(home, target) when is_binary(home) and is_binary(target) do
    case distance(home, target_name(target)) do
      d when d in [:close, :medium, :far] -> d
      _ -> nil
    end
  end

  def distance_to_stack(_home, _target), do: nil

  @doc """
  A goal title or target stack without its "Learn " prefix.

      iex> Switchback.Tiers.target_name("Learn Elixir")
      "Elixir"
      iex> Switchback.Tiers.target_name("Ship the API")
      "Ship the API"
  """
  @spec target_name(String.t()) :: String.t()
  def target_name(title), do: String.replace_prefix(title, "Learn ", "")

  @doc """
  Time multiplier for a distance. Unknown distances cost nothing extra.

      iex> Switchback.Tiers.factor(:far)
      1.25
      iex> Switchback.Tiers.factor(:unknown)
      1.0
  """
  @spec factor(term()) :: float()
  def factor(distance), do: Map.get(@factors, distance, 1.0)

  @doc "Home stacks the table covers, in table order."
  @spec stacks() :: [String.t()]
  def stacks, do: @stacks

  @doc """
  The home stack in the table that a language belongs to, or nil when no row has it.

      iex> Switchback.Tiers.stack_for_language("C#")
      "C# (.NET)"
      iex> Switchback.Tiers.stack_for_language("C++")
      "C / C++"
      iex> Switchback.Tiers.stack_for_language("Elixir")
      "Elixir"
      iex> Switchback.Tiers.stack_for_language("SQL")
      nil
  """
  @spec stack_for_language(String.t()) :: String.t() | nil
  def stack_for_language(language) when language in ["C", "C++"], do: "C / C++"

  def stack_for_language(language) when is_binary(language),
    do: Enum.find(@stacks, &(key(&1) == key(language)))

  defp key(name) do
    key = name |> String.trim() |> String.downcase()
    Map.get(@aliases, key, key)
  end
end
