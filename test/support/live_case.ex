defmodule Switchback.LiveCase do
  @moduledoc """
  Tests against the real Anthropic API and GitHub, tagged `:live` and excluded by default. Run
  them with `mix switchback.live`, which reads `.env` and needs `ANTHROPIC_API_KEY`.

  Each test takes the key from the environment into the app config and drops the `Req.Test`
  plug from the coach's and GitHub's Req options, restoring both on exit. The coach uses the
  app's model (`COACH_MODEL`) at low effort, as the app does. A run is capped at 20 model calls
  (`Switchback.LiveGate`).
  """

  use ExUnit.CaseTemplate

  alias Mix.Tasks.Switchback.Live
  alias Switchback.Coach
  alias Switchback.Coach.Error
  alias Switchback.{LiveGate, LiveUnavailable}

  @cap 20
  @max_turns 8
  @unavailable [:rate_limited, :spend_limit, :server, :timeout, :connection, :deadline]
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

    LiveGate.start!(@cap)
    File.mkdir_p!(Live.artifacts_dir())
  end

  @doc "Points the coach and GitHub at the real services for this test, restoring on exit."
  def go_live do
    if LiveGate.cap_reached?(),
      do: unavailable!("the run's cap of #{@cap} model calls was reached")

    previous = Application.get_all_env(:switchback)
    Application.put_env(:switchback, :anthropic_api_key, System.get_env("ANTHROPIC_API_KEY"))
    real_http(Switchback.Coach.Anthropic, &Keyword.put(&1, :adapter, LiveGate))
    real_http(Switchback.GitHub, & &1)

    on_exit(fn -> Enum.each(@restored, &restore(previous, &1)) end)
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
    turns = min(@max_turns, @cap - LiveGate.calls())
    if turns <= 0, do: unavailable!("the run's cap of #{@cap} model calls was reached")

    case Coach.run(scope, history, message, [ref: ref, max_turns: turns] ++ opts) do
      {:ok, result} ->
        Map.put(result, :tools, tools(ref))

      {:error, %Error{kind: :loop_cap}, _done} when turns < @max_turns ->
        unavailable!("the run's cap of #{@cap} model calls was reached mid-turn")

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

  @doc "Raises for a coach error: UNAVAILABLE for 429, 5xx, timeouts and connection errors, else FAIL."
  def unavailable_or_fail!(%Error{kind: kind, status: status, message: message}) do
    text = "coach #{kind} (status #{inspect(status)}): #{message}"
    if kind in @unavailable, do: unavailable!(text), else: ExUnit.Assertions.flunk(text)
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
