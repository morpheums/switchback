defmodule Switchback.Coach.Retry do
  @moduledoc "Pure retry policy for coach calls (design 5.7). `attempt` counts retries already made."

  alias Switchback.Coach.Error

  @base_ms 1_000
  @retry_after_cap_ms 30_000
  @rate_limit_retries 3
  @server_retries 2
  @transient_retries 1

  @spec decide(Error.t(), non_neg_integer()) :: {:retry, non_neg_integer()} | :stop
  def decide(%Error{kind: :rate_limited, retry_after: seconds}, attempt)
      when attempt < @rate_limit_retries do
    {:retry, rate_limit_delay(seconds, attempt)}
  end

  def decide(%Error{kind: :server}, attempt) when attempt < @server_retries,
    do: {:retry, backoff(attempt)}

  def decide(%Error{kind: kind}, attempt)
      when kind in [:timeout, :connection] and attempt < @transient_retries,
      do: {:retry, backoff(attempt)}

  def decide(%Error{}, _attempt), do: :stop

  defp rate_limit_delay(seconds, _attempt) when is_integer(seconds) and seconds >= 0,
    do: min(seconds * 1_000, @retry_after_cap_ms)

  defp rate_limit_delay(_missing, attempt), do: min(backoff(attempt), @retry_after_cap_ms)

  defp backoff(attempt), do: @base_ms * Integer.pow(2, attempt)
end
