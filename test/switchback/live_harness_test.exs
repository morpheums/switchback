defmodule Switchback.LiveHarnessTest do
  use ExUnit.Case, async: false

  alias Mix.Tasks.Switchback.Live
  alias Switchback.Coach.{Anthropic, Error}
  alias Switchback.Fixtures.Anthropic, as: Fixture
  alias Switchback.Fixtures.{Evals, GradingCases}
  alias Switchback.Learners
  alias Switchback.{LiveCase, LiveFormatter, LiveGate}
  alias Switchback.Skills.Seed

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

  test "a case's budget is refused on its own, and a new case starts with a fresh one" do
    LiveGate.start!(10, 2)
    on_exit(&LiveGate.stop/0)
    LiveGate.begin_case()

    for _ <- 1..3, do: :telemetry.execute([:switchback, :coach, :request, :start], %{}, %{})
    refute LiveGate.allow?()
    assert LiveGate.remaining() == 0
    refute LiveGate.cap_reached?()
    refute LiveGate.refused?()
    assert {_, %Req.TransportError{reason: :call_cap}} = LiveGate.run(Req.new(url: "/"))
    assert LiveGate.refused?()

    LiveGate.begin_case()
    assert LiveGate.allow?()
    assert LiveGate.remaining() == 2
    refute LiveGate.refused?()
  end

  test "a request the cap refused is UNAVAILABLE with reason call_cap, not a connection error" do
    LiveGate.start!(1)
    on_exit(&LiveGate.stop/0)
    error = Error.new(:connection, message: "The connection failed.")

    assert %Switchback.LiveUnavailable{message: plain} = reason_for(error)
    assert plain =~ "coach connection"

    :telemetry.execute([:switchback, :coach, :request, :start], %{}, %{})
    :telemetry.execute([:switchback, :coach, :request, :start], %{}, %{})
    LiveGate.run(Req.new(url: "/"))

    assert %Switchback.LiveUnavailable{message: capped} = reason_for(error)
    assert capped =~ "call_cap"
    refute capped =~ "connection"
  end

  test "the extraction fixtures are three CVs and three ads, sized, with expected skills in the catalogue" do
    catalogue =
      MapSet.new(
        Enum.map(Seed.kit_skills!(), & &1["name"]) ++
          Enum.map(Seed.overlay!()["added"], & &1["name"])
      )

    assert Enum.frequencies_by(Evals.all(), & &1.kind) == %{cv: 3, ad: 3}

    for doc <- Evals.all() do
      words = doc.text |> String.split() |> length()
      assert words in 150..300, "#{doc.id} has #{words} words"

      assert doc.expected -- MapSet.to_list(catalogue) == [],
             "#{doc.id} expects a skill outside the catalogue"

      refute doc.text =~ ~r/@|https?:/, "#{doc.id} holds an email or link"
    end
  end

  test "the Live task's ceiling holds one budget for every live case" do
    coach_cases = 7
    live_cases = coach_cases + length(Evals.all()) + length(GradingCases.all())
    assert Live.call_ceiling() == live_cases * Live.call_budget()
  end

  describe "the grading fixtures" do
    setup tags do
      Switchback.DataCase.setup_sandbox(tags)
      :ok
    end

    test "eight cases span all three verdicts and carry the app's own button text" do
      cases = GradingCases.all()
      assert length(cases) == 8

      assert cases |> Enum.map(& &1.expected) |> Enum.uniq() |> Enum.sort() == [
               :not_shown,
               :partly,
               :shown
             ]

      assert Enum.all?(cases, &(&1.expected in Switchback.Learners.SkipCheck.verdicts()))
    end

    test "every case builds a learner with an unchecked skip credit and a replayable history" do
      for grading <- GradingCases.all() do
        {scope, target} = GradingCases.learner_for(grading)
        assert {:ok, starter} = Switchback.Coach.SkipCheck.starter(scope)
        assert starter =~ "skill_id #{target.id}"

        history = GradingCases.history(scope, target, grading)

        assert [%{"role" => "user"}, %{"role" => "assistant"}, %{"role" => "user"}, last] =
                 history

        assert last == %{
                 "role" => "assistant",
                 "content" => [%{"type" => "text", "text" => grading.question}]
               }

        assert Switchback.Coach.SkipCheck.last_shown(history) == target.id
        assert Learners.list_skip_checks(scope) == []
      end
    end
  end

  test "every live file:LINE in docs/testing.md is the line a test starts on" do
    refs = Regex.scan(~r{test/live/(\w+\.exs):(\d+)}, File.read!("docs/testing.md"))
    assert refs != []

    for [_, file, line] <- Enum.uniq(refs) do
      text =
        "test/live/#{file}"
        |> File.read!()
        |> String.split("\n")
        |> Enum.at(String.to_integer(line) - 1)

      assert text =~ ~r/^\s*test "/, "#{file}:#{line} is not a test line: #{inspect(text)}"
    end
  end

  defp reason_for(error) do
    LiveCase.unavailable_or_fail!(error)
  rescue
    e -> e
  end
end
