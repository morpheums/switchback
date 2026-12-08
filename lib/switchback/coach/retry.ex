defmodule Switchback.Coach.Retry do
  @moduledoc "Pure retry policy for coach calls (design 5.7). `attempt` counts retries already made."

  alias Switchback.Coach.Error

  @base_ms 1_000
  @retry_after_cap_ms 30_000
  @rate_limit_retries 3
  @server_retries 2
  @transient_retries 1

  @doc "How many retries the policy allows for an error kind."
  @spec max_retries(Error.kind()) :: non_neg_integer()
  def max_retries(:rate_limited), do: @rate_limit_retries
  def max_retries(:server), do: @server_retries
  def max_retries(kind) when kind in [:timeout, :connection], do: @transient_retries
  def max_retries(_kind), do: 0

  @doc "The notice for retry number `n` (1-based), always counted against the retry budget."
  @spec label(Error.t(), pos_integer()) :: String.t()
  def label(%Error{kind: kind}, n), do: "Retrying (#{n} of #{max_retries(kind)})"

  @doc "Retry after the given milliseconds, or stop; `attempt` is the number of retries already made."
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
