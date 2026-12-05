defmodule Switchback.Intake.HandoffTest do
  use ExUnit.Case, async: true

  alias Switchback.Intake.Handoff

  @cv %{kind: :txt, name: "ana-cv.txt", document: %{"type" => "document"}}

  test "a stored CV is claimed once for a learner, then peeked and taken" do
    token = Handoff.put(@cv)
    learner_id = System.unique_integer([:positive])

    assert :ok = Handoff.claim(token, learner_id)
    assert {:error, :unknown} = Handoff.claim(token, learner_id)

    assert Handoff.peek(learner_id) == @cv
    assert Handoff.take(learner_id) == @cv
    assert Handoff.peek(learner_id) == nil
  end

  test "an unknown token or learner holds nothing" do
    assert {:error, :unknown} = Handoff.claim("nope", 1)
    assert Handoff.peek(-1) == nil
  end

  test "a CV past its time to live is gone" do
    token = Handoff.put(@cv, ttl_ms: -1)
    assert {:error, :unknown} = Handoff.claim(token, 2)
  end
end
