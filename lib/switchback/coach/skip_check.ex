defmodule Switchback.Coach.SkipCheck do
  @moduledoc """
  The skip check (addition 6.4): the fixed starter and the request that carries the Gap
  page's button to the coach on the same transport, plus the pure rules the tools apply:
  parsing coach-written Elixir without creating atoms, matching a quote to the learner's
  reply, and the skill whose code was last shown.
  """

  alias Switchback.Learners.Scope
  alias Switchback.Paths
  alias Switchback.Planning.Step

  @dont_know "I don't know"
  @shown "Check what I can skip"
  @max_steps 3

  @doc "What the learner sees as their message."
  @spec shown() :: String.t()
  def shown, do: @shown

  @doc "The message sent to the coach, or `:none` when no open step has an unchecked skip credit."
  @spec starter(Scope.t()) :: {:ok, String.t()} | :none
  def starter(%Scope{} = scope) do
    case candidates(scope) do
      [] -> :none
      rows -> {:ok, text(Enum.map(rows, &line/1))}
    end
  end

  defp candidates(scope) do
    case Paths.current(scope) do
      {:ok, plan} ->
        for step <- plan.steps,
            Step.open?(step),
            item = Enum.find(plan.gap_items, &(&1.skill_id == step.skill_id)),
            %{} = credit <- [item.skip_credit],
            Map.get(credit, :basis) != "checked" do
          {step, credit, plan.estimates[step.skill_id].total}
        end
        |> Enum.sort_by(fn {step, _credit, hours} -> {-hours, step.position} end)
        |> Enum.take(@max_steps)

      {:error, :no_goal} ->
        []
    end
  end

  defp line({step, credit, _hours}) do
    "- #{step.skill_name} (skill_id #{step.skill_id}): skip #{credit.percent}% " <>
      "from #{credit.skill_name}"
  end

  defp text(lines) do
    """
    #{@shown}. These steps carry a skip credit that nobody has checked:
    #{Enum.join(lines, "\n")}

    Go through them one at a time, largest first. For each: call show_code with a short piece \
    of the target skill (a config file, a command or a short scenario for a skill that is not \
    code), then ask one question that real carry-over would answer. Do not teach before my \
    answer. After my reply, call record_skip_check with a verdict, the words of mine that \
    decided it, quoted, and one sentence why.\
    """
  end

  @doc "Asks the coach on `transport` to start the check."
  @spec request(pid()) :: :ok | {:error, term()}
  def request(transport),
    do: Phoenix.PubSub.broadcast(Switchback.PubSub, topic(transport), :check_skips)

  @doc "Subscribes the calling process to skip-check requests on this transport."
  @spec subscribe(pid()) :: :ok | {:error, term()}
  def subscribe(transport), do: Phoenix.PubSub.subscribe(Switchback.PubSub, topic(transport))

  defp topic(transport), do: "coach_skip_check:" <> inspect(transport)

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
