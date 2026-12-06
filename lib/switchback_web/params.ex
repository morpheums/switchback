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

  @doc """
  Reads a `?step=` step number against a map of id to number, as `{id, missing}`.

  A number nobody holds comes back as `{nil, number}`; anything that is not a number is `{nil, nil}`.
  """
  @spec step_from_number(term(), %{optional(pos_integer()) => pos_integer()}) ::
          {pos_integer() | nil, pos_integer() | nil}
  def step_from_number(raw, numbers) do
    with true <- is_binary(raw),
         {:ok, number} <- parse_id(raw) do
      case Enum.find(numbers, fn {_id, n} -> n == number end) do
        {id, _} -> {id, nil}
        nil -> {nil, number}
      end
    else
      _ -> {nil, nil}
    end
  end
end
