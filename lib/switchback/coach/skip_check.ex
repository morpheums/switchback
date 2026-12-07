defmodule Switchback.Coach.SkipCheck do
  @moduledoc """
  The pure rules of the skip check (addition 6.4): parsing coach-written Elixir without
  creating atoms, matching a quote to the learner's reply, and the skill whose code was
  last shown. The tools in `Switchback.Coach.Tools` apply them.
  """

  @dont_know "I don't know"

  @doc "The reply button for a learner who cannot answer; its text is the reply, so it meets the quote rule."
  @spec dont_know() :: String.t()
  def dont_know, do: @dont_know

  @doc """
  Parses Elixir without creating atoms: the encoder keeps every static atom a string, and
  `existing_atoms_only` covers atoms with interpolation.
  """
  @spec parse_elixir(String.t()) :: :ok | {:error, String.t()}
  def parse_elixir(code) when is_binary(code) do
    opts = [
      static_atoms_encoder: fn name, _meta -> {:ok, {:atom, name}} end,
      existing_atoms_only: true
    ]

    case Code.string_to_quoted(code, opts) do
      {:ok, _ast} -> :ok
      {:error, {meta, message, token}} -> {:error, parse_message(meta, message, token)}
    end
  rescue
    error -> {:error, Exception.message(error)}
  end

  defp parse_message(meta, message, token) do
    line = if is_list(meta), do: Keyword.get(meta, :line), else: meta
    "line #{line}: #{message}#{token}"
  end

  @doc "Whether `quote` appears in `reply`, compared without case and with whitespace collapsed."
  @spec quote_in_reply?(term(), term()) :: boolean()
  def quote_in_reply?(quote, reply) when is_binary(quote) and is_binary(reply) do
    needle = normalize(quote)
    needle != "" and String.contains?(normalize(reply), needle)
  end

  def quote_in_reply?(_quote, _reply), do: false

  @doc "Whether `reply` is exactly the \"I don't know\" button, whatever its case or spacing."
  @spec dont_know?(term()) :: boolean()
  def dont_know?(reply) when is_binary(reply), do: normalize(reply) == normalize(@dont_know)
  def dont_know?(_reply), do: false

  defp normalize(text), do: text |> String.downcase() |> String.split() |> Enum.join(" ")

  @doc """
  The skill id of the last `show_code` call in `history` that was not refused, or nil.
  `history` is the conversation before the learner's current message.
  """
  @spec last_shown([map()]) :: pos_integer() | nil
  def last_shown(history) when is_list(history) do
    failed = failed_ids(history)

    for %{"role" => "assistant", "content" => content} <- history,
        is_list(content),
        %{"type" => "tool_use", "name" => "show_code", "id" => id, "input" => input} <- content,
        id not in failed,
        is_map(input),
        reduce: nil do
      acc -> skill_id(input["skill_id"]) || acc
    end
  end

  def last_shown(_history), do: nil

  defp failed_ids(history) do
    for %{"role" => "user", "content" => content} <- history,
        is_list(content),
        %{"type" => "tool_result", "is_error" => true, "tool_use_id" => id} <- content,
        do: id
  end

  defp skill_id(id) when is_integer(id) and id > 0, do: id

  defp skill_id(id) when is_binary(id) do
    case Integer.parse(id) do
      {n, ""} when n > 0 -> n
      _ -> nil
    end
  end

  defp skill_id(_id), do: nil
end
