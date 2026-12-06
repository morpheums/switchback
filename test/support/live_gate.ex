defmodule Switchback.LiveGate do
  @moduledoc """
  The live suite's call cap. A telemetry handler counts every coach request, and as the coach's
  Req adapter this module refuses a request past the cap before it reaches the network.
  """

  @key {__MODULE__, :run}
  @handler "switchback-live-call-cap"
  @event [:switchback, :coach, :request, :start]

  @doc "Starts counting this run's model calls against `cap`."
  def start!(cap) do
    stop()
    counter = :counters.new(1, [])
    :persistent_term.put(@key, {counter, cap})
    :ok = :telemetry.attach(@handler, @event, &__MODULE__.count/4, counter)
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
    {counter, _cap} = :persistent_term.get(@key)
    :counters.get(counter, 1)
  end

  @doc "True once the run has used every call, so a new test cannot start one."
  def cap_reached?, do: calls() >= cap()

  @doc "True while the request being sent is within the cap; its own start is already counted."
  def allow?, do: calls() <= cap()

  @doc "Req adapter: sends the request with Finch, or refuses it past the cap."
  def run(request) do
    if allow?(),
      do: Req.Finch.run(request),
      else: {request, Req.TransportError.exception(reason: :call_cap)}
  end

  defp cap do
    {_counter, cap} = :persistent_term.get(@key)
    cap
  end
end
