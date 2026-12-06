defmodule Switchback.Coach.RetryTest do
  use ExUnit.Case, async: true

  alias Switchback.Coach.Error
  alias Switchback.Coach.Retry

  defp err(kind, opts \\ []), do: Error.new(kind, opts)

  test "failure row 1: no API key is never retried" do
    assert Retry.decide(err(:no_key), 0) == :stop
  end

  test "failure row 2: a rejected key (401, 403) is never retried" do
    assert Retry.decide(err(:auth, status: 401), 0) == :stop
    assert Retry.decide(err(:auth, status: 403), 0) == :stop
  end

  test "failure row 3: 400, 404 and 413 are never retried" do
    assert Retry.decide(err(:bad_request, status: 400), 0) == :stop
    assert Retry.decide(err(:not_found, status: 404), 0) == :stop
    assert Retry.decide(err(:too_large, status: 413), 0) == :stop
  end

  test "failure row 4: 429 honours retry-after" do
    assert Retry.decide(err(:rate_limited, status: 429, retry_after: 7), 0) == {:retry, 7_000}
    assert Retry.decide(err(:rate_limited, status: 429, retry_after: 0), 1) == {:retry, 0}
  end

  test "failure row 4: a long retry-after is capped" do
    assert Retry.decide(err(:rate_limited, status: 429, retry_after: 3_600), 0) ==
             {:retry, 30_000}
  end

  test "failure row 4: 429 without retry-after backs off" do
    assert Retry.decide(err(:rate_limited, status: 429), 0) == {:retry, 1_000}
    assert Retry.decide(err(:rate_limited, status: 429), 2) == {:retry, 4_000}
  end

  test "failure row 4: 429 stops after three retries" do
    assert Retry.decide(err(:rate_limited, status: 429, retry_after: 1), 3) == :stop
  end

  test "failure row 4: spend limit is not retried" do
    assert Retry.decide(err(:spend_limit, status: 429, retry_after: 1), 0) == :stop
  end

  test "failure row 5: server errors get two retries with backoff" do
    for status <- [500, 503, 504, 529] do
      error = err(:server, status: status)
      assert Retry.decide(error, 0) == {:retry, 1_000}
      assert Retry.decide(error, 1) == {:retry, 2_000}
      assert Retry.decide(error, 2) == :stop
    end
  end

  test "failure row 6: timeout and connection error get one retry" do
    for kind <- [:timeout, :connection] do
      assert Retry.decide(err(kind), 0) == {:retry, 1_000}
      assert Retry.decide(err(kind), 1) == :stop
    end
  end

  test "failure row 7: a malformed reply is never retried" do
    assert Retry.decide(err(:malformed), 0) == :stop
  end

  test "failure row 8: a refusal or truncated reply is never retried" do
    assert Retry.decide(err(:refusal), 0) == :stop
    assert Retry.decide(err(:truncated), 0) == :stop
  end

  test "failure row 10: the loop cap and the deadline are never retried" do
    assert Retry.decide(err(:loop_cap), 0) == :stop
    assert Retry.decide(err(:deadline), 0) == :stop
  end

  test "failure row 11: a crashed run is never retried" do
    assert Retry.decide(err(:crashed), 0) == :stop
  end

  test "failure row 12: a cancelled run is never retried" do
    assert Retry.decide(err(:cancelled), 0) == :stop
  end

  test "the error struct has no field that could carry a request or key" do
    fields = Error.__struct__() |> Map.keys() |> Enum.sort()
    assert fields == [:__struct__, :kind, :message, :retry_after, :status]
  end

  test "new/2 rejects an unknown kind" do
    # A runtime lookup hides the literal from the compile-time type check so the runtime guard is what runs
    kind = Process.get(:no_such_key, :bogus)
    assert_raise FunctionClauseError, fn -> Error.new(kind) end
  end

  test "the budgets the retry label counts against are the ones decide/2 enforces" do
    for kind <- [:rate_limited, :server, :timeout, :connection] do
      budget = Retry.max_retries(kind)
      assert {:retry, _} = Retry.decide(err(kind), budget - 1)
      assert Retry.decide(err(kind), budget) == :stop
    end
  end

  test "the retry label counts retries against the budget for every kind" do
    assert Retry.label(err(:rate_limited), 2) == "Retrying (2 of 3)"
    assert Retry.label(err(:server), 1) == "Retrying (1 of 2)"
    assert Retry.label(err(:timeout), 1) == "Retrying (1 of 1)"
  end
end
