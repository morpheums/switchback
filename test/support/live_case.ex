defmodule Switchback.LiveCase do
  @moduledoc """
  Tests against the real Anthropic API and GitHub, tagged `:live` and excluded by default. Run
  them with `mix switchback.live`, which reads `.env` and needs `ANTHROPIC_API_KEY`.

  Each test takes the key from the environment into the app config and drops the `Req.Test`
  plug from the coach's and GitHub's Req options, restoring both on exit. The coach uses the
  app's model (`COACH_MODEL`) at low effort, as the app does. Each case has its own call budget under
  a run-wide ceiling (`Switchback.LiveGate`), so an early case cannot starve a later one.
  """

  use ExUnit.CaseTemplate

  alias Mix.Tasks.Switchback.Live
  alias Switchback.Coach
  alias Switchback.Coach.Error
  alias Switchback.{LiveGate, LiveUnavailable}

  @max_turns 8
  @unavailable [:rate_limited, :spend_limit, :server, :timeout, :connection, :deadline]
  @call_cap "call_cap: the case's call budget or the run's ceiling was reached"
  @restored [:anthropic_api_key, Switchback.Coach.Anthropic, Switchback.GitHub]

  using do
    quote do
      import Switchback.LiveCase,
        only: [coach!: 3, coach!: 4, record: 2, unavailable!: 1, unavailable_or_fail!: 1]

      alias Switchback.Repo

      @moduletag :live
      @moduletag :capture_log
      @moduletag timeout: 300_000
    end
  end

  setup tags do
    Switchback.DataCase.setup_sandbox(tags)
    go_live()
  end

  @doc "Whether this run includes the `:live` tag."
  def included? do
    ExUnit.configuration()
    |> Keyword.get(:include, [])
    |> Enum.any?(&(&1 == :live or match?({:live, _}, &1)))
  end

  @doc "Refuses to start without a key, then starts the call cap and the artifacts folder."
  def start! do
    if System.get_env("ANTHROPIC_API_KEY") in [nil, ""] do
      Mix.raise(
        "ANTHROPIC_API_KEY is not set, so the live tests cannot run. " <>
          "Run them with mix switchback.live, which reads .env."
      )
    end

    LiveGate.start!(Live.call_ceiling(), Live.call_budget())
    File.mkdir_p!(Live.artifacts_dir())
  end

  @doc "Points the coach and GitHub at the real services for this test, restoring on exit."
  def go_live do
    if LiveGate.cap_reached?(),
      do:
        unavailable!(
          "call_cap: the run's ceiling of #{Live.call_ceiling()} model calls was reached"
        )

    LiveGate.begin_case()
    previous = Application.get_all_env(:switchback)
    on_exit(fn -> Enum.each(@restored, &restore(previous, &1)) end)

    Application.put_env(:switchback, :anthropic_api_key, System.get_env("ANTHROPIC_API_KEY"))
    real_http(Switchback.Coach.Anthropic, &Keyword.put(&1, :adapter, LiveGate))
    real_http(Switchback.GitHub, & &1)
    :ok
  end

  defp restore(previous, name) do
    case Keyword.fetch(previous, name) do
      {:ok, value} -> Application.put_env(:switchback, name, value)
      :error -> Application.delete_env(:switchback, name)
    end
  end

  defp real_http(client, extra) do
    config = Application.get_env(:switchback, client, [])
    options = config |> Keyword.get(:req_options, []) |> Keyword.delete(:plug) |> extra.()
    Application.put_env(:switchback, client, Keyword.put(config, :req_options, options))
  end

  @doc """
  Runs one coach turn and returns its result with the tools it ran, as `%{tool:, outcome:}`.
  A failure the service caused raises `Switchback.LiveUnavailable`; any other fails the test.
  """
  def coach!(scope, history, message, opts \\ []) do
    ref = make_ref()
    turns = min(@max_turns, LiveGate.remaining())
    if turns <= 0, do: unavailable!(@call_cap)

    case Coach.run(
           scope,
           history,
           message,
           Keyword.merge([ref: ref, max_turns: turns], Keyword.put_new(opts, :replied, true))
         ) do
      {:ok, result} ->
        Map.put(result, :tools, tools(ref))

      {:error, %Error{kind: :loop_cap}, _done} when turns < @max_turns ->
        unavailable!(@call_cap)

      {:error, %Error{} = error, _done} ->
        unavailable_or_fail!(error)
    end
  end

  defp tools(ref) do
    receive do
      {:coach_progress, ^ref, {:tool, name, tick}} -> [%{tool: name, outcome: tick} | tools(ref)]
      {:coach_progress, ^ref, _other} -> tools(ref)
    after
      0 -> []
    end
  end

  @doc "Raises for a coach error: UNAVAILABLE for 429, 5xx, timeouts, connection errors and the call cap, else FAIL."
  def unavailable_or_fail!(%Error{kind: kind, status: status, message: message}) do
    text = "coach #{kind} (status #{inspect(status)}): #{message}"

    cond do
      kind == :connection and LiveGate.refused?() -> unavailable!(@call_cap)
      kind in @unavailable -> unavailable!(text)
      true -> ExUnit.Assertions.flunk(text)
    end
  end

  @doc "Stops the test as UNAVAILABLE."
  def unavailable!(reason), do: raise(LiveUnavailable, message: reason)

  @doc "Writes `data` as JSON to `_build/live/<test name>.json` for the owner to read."
  def record(%{test: test}, data) do
    name = test |> to_string() |> String.replace(~r/[^A-Za-z0-9]+/, "-") |> String.trim("-")
    File.mkdir_p!(Live.artifacts_dir())
    path = Path.join(Live.artifacts_dir(), name <> ".json")
    File.write!(path, Jason.encode!(data, pretty: true))
  end
end
