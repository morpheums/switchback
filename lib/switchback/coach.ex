defmodule Switchback.Coach do
  @moduledoc "Entry point for the AI coach: whether it is configured, and one loop run."

  alias Switchback.Coach.Loop

  @doc """
  `:ready` when an API key is configured or a dev demo switch is on, else `:off`. Reads config
  only, never the key's value.
  """
  @spec status() :: :ready | :off
  def status do
    case Application.get_env(:switchback, :anthropic_api_key) do
      key when key in [nil, ""] ->
        if Switchback.Coach.Anthropic.demo_active?(), do: :ready, else: :off

      _ ->
        :ready
    end
  end

  @doc "Run options from app config (`:coach_run_opts`), which tests and dev use to stub the client."
  @spec run_opts() :: keyword()
  def run_opts, do: Application.get_env(:switchback, :coach_run_opts, [])

  @doc "Runs the coach on one learner message. See `Switchback.Coach.Loop.run/4`."
  @spec run(Switchback.Learners.Scope.t(), [map()], String.t() | [map()], keyword()) ::
          Loop.result()
  def run(scope, history, message, opts \\ []), do: Loop.run(scope, history, message, opts)
end
