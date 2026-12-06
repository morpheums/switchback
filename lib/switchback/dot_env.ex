defmodule Switchback.DotEnv do
  @moduledoc """
  Reads a `.env` file into the OS environment, so `mix phx.server` picks up the
  keys in dev without a shell step. `config/runtime.exs` calls it in dev only.
  """

  @name ~r/\A[A-Za-z_][A-Za-z0-9_]*\z/

  @doc """
  Parses `KEY=value` lines. Skips comments, blank lines, lines that are not
  assignments and empty values; strips `export` and matching quotes.
  """
  @spec parse(String.t()) :: %{String.t() => String.t()}
  def parse(text) when is_binary(text) do
    text
    |> String.split(["\r\n", "\n"])
    |> Enum.flat_map(&pair/1)
    |> Map.new()
  end

  @doc """
  Sets every variable from `path` the shell has not already set. A missing file
  does nothing; a file that exists but cannot be read is returned as an error.
  """
  @spec load(Path.t()) :: :ok | {:error, File.posix()}
  def load(path) do
    case File.read(path) do
      {:ok, text} ->
        for {key, value} <- parse(text), System.get_env(key) in [nil, ""] do
          System.put_env(key, value)
        end

        :ok

      {:error, :enoent} ->
        :ok

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp pair(line) do
    line = line |> String.trim() |> String.replace_prefix("export ", "")

    with [key, value] <- String.split(line, "=", parts: 2),
         key = String.trim(key),
         true <- Regex.match?(@name, key),
         value when value != "" <- value |> String.trim() |> unquote_value() do
      [{key, value}]
    else
      _ -> []
    end
  end

  defp unquote_value(<<q, rest::binary>> = value) when q in [?", ?'] do
    if String.ends_with?(rest, <<q>>), do: String.slice(rest, 0..-2//1), else: value
  end

  defp unquote_value(value), do: value
end
