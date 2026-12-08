defmodule Switchback.Coach.Loop do
  @moduledoc """
  The coach tool loop (design 6.2, 6.3). A plain function, so the LiveView can run it under
  `start_async`.

  Options: `:ref` (tags every progress message), `:caller` (pid, default self), `:now`
  (0-arity, monotonic ms), `:max_turns`, `:deadline_ms`, `:source` (how profile skills are
  labelled, default `:coach`), `:replied` (a person typed or clicked this message, which lets a basis `answer` set
  confirm a row and a skip check be recorded; default false), `:reply` (the person's own words, which the skip
  check's rules read when `message` carries more, such as the page line; default `message`), plus the
  `Coach.Anthropic` options.
  Progress goes to the caller as `{:coach_progress, ref, {:tool, name, tick}}`, where `tick` is
  `:ok`, `:error`, or `:refused` or `:pushback` for a reorder that moved nothing, and
  `{:coach_progress, ref, {:retrying, error, n, delay_ms}}`.
  """

  alias Switchback.Coach.Anthropic
  alias Switchback.Coach.Error
  alias Switchback.Coach.Prompt
  alias Switchback.Coach.SkipCheck
  alias Switchback.Coach.Tools
  alias Switchback.Coach.ToolSpecs

  @max_turns 8
  @deadline_ms 120_000
  @max_tokens 16_000
  @effort "low"

  @type result ::
          {:ok, %{history: [map()], text: String.t(), replies: [String.t()], code: [map()]}}
          | {:error, Error.t(), [String.t()]}

  @doc """
  Sends `message` after `history` and runs tools until the model finishes.

  Returns the history with the new messages only on `{:ok, _}`, and as text every assistant
  message's text from this run, joined by a blank line. On failure it returns the error and
  the names of the tools that already ran, and the caller keeps its old history.
  """
  @spec run(Switchback.Learners.Scope.t(), [map()], String.t() | [map()], keyword()) :: result()
  def run(scope, history, message, opts \\ []) do
    now = Keyword.get(opts, :now, fn -> System.monotonic_time(:millisecond) end)

    state = %{
      scope: scope,
      opts: opts,
      now: now,
      stop_at: now.() + Keyword.get(opts, :deadline_ms, @deadline_ms),
      max_turns: Keyword.get(opts, :max_turns, @max_turns),
      replied: opts[:replied] == true,
      reply: Keyword.get(opts, :reply, message),
      last_shown: SkipCheck.last_shown(history),
      ref: opts[:ref],
      caller: Keyword.get(opts, :caller, self())
    }

    new = [%{"role" => "user", "content" => message}]
    turn(state, history, new, 0, [], %{replies: [], code: []})
  end

  defp turn(state, history, new, n, done, out) do
    cond do
      n >= state.max_turns -> fail(:loop_cap, "The coach reached its step limit.", done)
      state.now.() >= state.stop_at -> fail(:deadline, "The coach ran out of time.", done)
      true -> request(state, history, new, n, done, out)
    end
  end

  defp request(state, history, new, n, done, out) do
    case Anthropic.messages(body(history ++ new, state.opts), api_opts(state)) do
      {:ok, response} -> handle(response, state, history, new, n, done, out)
      {:error, error} -> {:error, error, Enum.reverse(done)}
    end
  end

  defp handle(
         %{"content" => content, "stop_reason" => reason},
         state,
         history,
         new,
         n,
         done,
         out
       )
       when is_list(content) do
    assistant = %{"role" => "assistant", "content" => content}
    calls = Enum.filter(content, &(is_map(&1) and &1["type"] == "tool_use"))

    case {reason, calls} do
      {"tool_use", [_ | _]} ->
        {results, done, out} = run_tools(state, calls, done, out)
        next = new ++ [assistant, %{"role" => "user", "content" => results}]
        turn(state, history, next, n + 1, done, out)

      {stop, _} when stop in ["end_turn", "stop_sequence"] ->
        run = new ++ [assistant]
        {:ok, Map.merge(out, %{history: history ++ run, text: run_text(run)})}

      {"refusal", _} ->
        fail(:refusal, "The coach declined to answer that.", done)

      {"max_tokens", _} ->
        fail(:truncated, "The reply was cut short.", done)

      _ ->
        malformed(done)
    end
  end

  defp handle(_response, _state, _history, _new, _n, done, _out), do: malformed(done)

  defp run_tools(state, calls, done, out) do
    Enum.reduce(calls, {[], done, out}, fn call, {results, done, out} ->
      name = to_string(call["name"])

      {block, tick, out} =
        case Tools.dispatch(
               state.scope,
               name,
               call["input"],
               source: state.opts[:source],
               replied: state.replied,
               message: state.reply,
               last_shown: state.last_shown
             ) do
          {:ok, result} ->
            {result_block(call, Jason.encode!(result), false), tick(result),
             collect(name, result, out)}

          {:error, message} ->
            {result_block(call, to_string(message), true), :error, out}
        end

      progress(state, {:tool, name, tick})
      {results ++ [block], [name | done], out}
    end)
  end

  # A refused or pushed-back reorder is a valid answer for the model but changed nothing.
  defp tick(%{status: "refused"}), do: :refused
  defp tick(%{status: "pushback"}), do: :pushback
  defp tick(_result), do: :ok

  defp collect("show_code", result, out),
    do: %{
      out
      | code: out.code ++ [Map.take(result, [:skill_id, :language, :code, :caption, :label])]
    }

  defp collect(name, result, out), do: %{out | replies: offered(name, result, out.replies)}

  defp offered("offer_replies", %{replies: list}, _replies) when is_list(list), do: list

  defp offered("reorder", %{status: "refused", routes: routes}, []),
    do: routes |> Enum.map(&String.slice(&1.label, 0, 60)) |> Enum.take(4)

  defp offered(_name, _result, replies), do: replies

  defp result_block(call, content, error?) do
    block = %{"type" => "tool_result", "tool_use_id" => call["id"], "content" => content}
    if error?, do: Map.put(block, "is_error", true), else: block
  end

  # A question can sit in an earlier message of the run, beside its offer_replies call.
  defp run_text(messages) do
    kept =
      for %{"role" => "assistant", "content" => content} <- messages,
          trimmed = content |> text() |> String.trim(),
          trimmed != "",
          do: trimmed

    Enum.join(kept, "\n\n")
  end

  defp text(content) do
    for %{"type" => "text", "text" => text} <- content, into: "", do: text
  end

  defp body(messages, opts) do
    %{
      "max_tokens" => @max_tokens,
      "output_config" => %{"effort" => Keyword.get(opts, :effort, @effort)},
      "system" => Prompt.system(),
      "tools" => ToolSpecs.specs(),
      "tool_choice" => %{"type" => "auto"},
      "messages" => messages
    }
  end

  defp api_opts(state) do
    state.opts
    |> Keyword.take([:api_key, :sleep, :receive_timeout])
    |> Keyword.put(:notify, &progress(state, &1))
    |> Keyword.put(:remaining, fn -> state.stop_at - state.now.() end)
  end

  defp progress(%{caller: caller, ref: ref}, event),
    do: send(caller, {:coach_progress, ref, event})

  defp malformed(done), do: fail(:malformed, "The coach's reply was not understood.", done)

  defp fail(kind, message, done),
    do: {:error, Error.new(kind, message: message), Enum.reverse(done)}
end
