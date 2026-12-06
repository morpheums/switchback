defmodule Switchback.LiveHarnessTest do
  use ExUnit.Case, async: false

  alias Switchback.Coach.{Anthropic, Error}
  alias Switchback.Fixtures.Anthropic, as: Fixture
  alias Switchback.{LiveCase, LiveFormatter, LiveGate}

  @moduletag :capture_log

  defp verdict_for(error) do
    exception =
      try do
        LiveCase.unavailable_or_fail!(error)
      rescue
        e -> e
      end

    LiveFormatter.classify(%ExUnit.Test{state: {:failed, [{:error, exception, []}]}})
  end

  test "429, 5xx and timeouts report UNAVAILABLE, never PASS; 401, 400 and broken invariants FAIL" do
    for {kind, status} <- [rate_limited: 429, spend_limit: 429, server: 529, timeout: nil] do
      assert verdict_for(Error.new(kind, status: status)) == :unavailable, "#{kind}"
    end

    for {kind, status} <- [auth: 401, bad_request: 400, malformed: 200] do
      assert verdict_for(Error.new(kind, status: status)) == :fail, "#{kind}"
    end

    broken = {:error, %ExUnit.AssertionError{message: "Phoenix came before Elixir"}, []}
    assert LiveFormatter.classify(%ExUnit.Test{state: {:failed, [broken]}}) == :fail
    assert LiveFormatter.classify(%ExUnit.Test{state: nil}) == :pass
    assert LiveFormatter.classify(%ExUnit.Test{state: {:skipped, "no user"}}) == :skipped
  end

  test "the summary line counts every verdict" do
    assert LiveFormatter.summary([:pass, :pass, :fail, :unavailable, :skipped]) ==
             "Live run: 2 PASS, 1 FAIL, 1 UNAVAILABLE, 1 SKIPPED"
  end

  test "each coach request counts toward the cap, and a call past it is refused before the network" do
    LiveGate.start!(2)
    on_exit(&LiveGate.stop/0)

    Req.Test.stub(Anthropic, &Req.Test.json(&1, Fixture.text("Hi.")))

    for _ <- 1..2, do: assert({:ok, _} = Anthropic.messages(%{}, api_key: "test-key-not-real"))

    assert LiveGate.calls() == 2
    assert LiveGate.cap_reached?()
    assert LiveGate.allow?()

    :telemetry.execute([:switchback, :coach, :request, :start], %{}, %{attempt: 0})
    refute LiveGate.allow?()
    assert {_, %Req.TransportError{reason: :call_cap}} = LiveGate.run(Req.new(url: "/"))
  end
end
