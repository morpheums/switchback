defmodule Switchback.Coach do
  @moduledoc "Entry point for the AI coach: whether it is configured, and one loop run."

  alias Switchback.Coach.Loop

  @doc "`:ready` when an API key is configured, else `:off`. Reads config only, never the key's value."
  @spec status() :: :ready | :off
  def status do
    case Application.get_env(:switchback, :anthropic_api_key) do
      key when key in [nil, ""] -> :off
      _ -> :ready
    end
  end

  @doc "Runs the coach on one learner message. See `Switchback.Coach.Loop.run/4`."
  @spec run(Switchback.Learners.Scope.t(), [map()], String.t() | [map()], keyword()) ::
          Loop.result()
  def run(scope, history, message, opts \\ []), do: Loop.run(scope, history, message, opts)
end
