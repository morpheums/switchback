defmodule SwitchbackWeb.Params do
  @moduledoc "Reads ids that arrive from the browser, which can be anything."

  @doc "Parses a positive integer id from a string or integer, or returns `:error`."
  @spec parse_id(term()) :: {:ok, pos_integer()} | :error
  def parse_id(id) when is_integer(id) and id > 0, do: {:ok, id}

  def parse_id(id) when is_binary(id) do
    case Integer.parse(id) do
      {n, ""} when n > 0 -> {:ok, n}
      _ -> :error
    end
  end

  def parse_id(_), do: :error
end
