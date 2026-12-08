defmodule Switchback.LiveGate do
  @moduledoc """
  The live suite's call caps: a budget per case under a run-wide ceiling. A telemetry handler
  counts every coach request, and as the coach's Req adapter this module refuses a request past
  either limit before it reaches the network.
  """

  @key {__MODULE__, :run}
  @handler "switchback-live-call-cap"
  @event [:switchback, :coach, :request, :start]

  # Counter slots: 1 run total, 2 total at the case's start, 3 requests refused in this case.
  @doc "Starts counting this run's model calls against `ceiling` and `case_budget` per case."
  def start!(ceiling, case_budget \\ nil) do
    stop()
    counter = :counters.new(3, [])
    :persistent_term.put(@key, {counter, ceiling, case_budget || ceiling})
    :ok = :telemetry.attach(@handler, @event, &__MODULE__.count/4, counter)
  end

  @doc "Starts a new case: its budget counts from the calls made so far."
  def begin_case do
    {counter, _ceiling, _budget} = :persistent_term.get(@key)
    :counters.put(counter, 2, :counters.get(counter, 1))
    :counters.put(counter, 3, 0)
  end

  @doc "Stops counting and forgets the run."
  def stop do
    :telemetry.detach(@handler)
    :persistent_term.erase(@key)
    :ok
  end

  @doc false
  def count(_event, _measurements, _metadata, counter), do: :counters.add(counter, 1, 1)

  @doc "Model calls started in this run."
  def calls do
    {counter, _ceiling, _budget} = :persistent_term.get(@key)
    :counters.get(counter, 1)
  end

  @doc "Model calls started in the current case."
  def case_calls do
    {counter, _ceiling, _budget} = :persistent_term.get(@key)
    :counters.get(counter, 1) - :counters.get(counter, 2)
  end

  @doc "Calls the current case may still start, within its budget and the run's ceiling."
  def remaining do
    {_counter, ceiling, budget} = :persistent_term.get(@key)
    max(min(ceiling - calls(), budget - case_calls()), 0)
  end

  @doc "True once the run has used every call, so a new case cannot start one."
  def cap_reached? do
    {_counter, ceiling, _budget} = :persistent_term.get(@key)
    calls() >= ceiling
  end

  @doc "True while the request being sent is within both limits; its own start is already counted."
  def allow? do
    {_counter, ceiling, budget} = :persistent_term.get(@key)
    calls() <= ceiling and case_calls() <= budget
  end

  @doc "True when this case had a request refused for the cap."
  def refused? do
    case :persistent_term.get(@key, nil) do
      {counter, _ceiling, _budget} -> :counters.get(counter, 3) > 0
      nil -> false
    end
  end

  @doc "Req adapter: sends the request with Finch, or refuses it past a limit."
  def run(request) do
    if allow?() do
      Req.Finch.run(request)
    else
      {counter, _ceiling, _budget} = :persistent_term.get(@key)
      :counters.add(counter, 3, 1)
      {request, Req.TransportError.exception(reason: :call_cap)}
    end
  end
end
