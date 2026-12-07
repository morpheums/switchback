defmodule SwitchbackWeb.E2E.FailureRowsTest do
  use SwitchbackWeb.E2ECase

  import Switchback.CoachScript

  alias Switchback.Fixtures.Anthropic, as: Fixture
  alias Switchback.Learners
  alias Switchback.Learners.Scope

  @moduletag :capture_log

  setup do
    {:ok, learner} = Learners.create_learner()
    %{scope: Scope.for_learner(learner)}
  end

  defp say(conn, text), do: conn |> type("#coach-input", text) |> press("#coach-input", "Enter")

  test "failure row 1: with no key the coach says it is off, and Goal still works by hand", %{
    conn: conn,
    scope: scope
  } do
    put_coach_key(nil)

    conn
    |> sign_in(scope)
    |> visit(~p"/goal")
    |> assert_has(".phx-connected #more-templates-toggle")
    |> assert_has("#coach-switch[aria-checked=false][aria-disabled=true]")
    |> assert_has("#coach-switch-reason")
    |> press("#coach-switch", "Enter")
    |> assert_has("#coach-switch[aria-checked=false]")
    |> click("#more-templates-toggle")
    |> type("#manual-title", "Platform work")
    |> click("#manual-submit")
    |> assert_has("#goal-title", text: "Platform work")

    assert %{title: "Platform work"} = Learners.get_goal(scope)
  end

  test "failure row 6: a timeout after its one retry offers Try again, which then answers", %{
    conn: conn,
    scope: scope
  } do
    put_coach_key("test-key-not-real")

    script([
      {:transport_error, :timeout},
      {:transport_error, :timeout},
      Fixture.text("Back now.")
    ])

    conn
    |> sign_in(scope)
    |> visit(~p"/profile")
    |> assert_has(".phx-connected #coach-input:not([disabled])")
    |> say("Hi")
    |> assert_has("#coach-notice", text: "Timed out after one retry.")
    |> click("#coach-notice-action")
    |> assert_has("#coach-turn [data-role=coach]", text: "Back now.")
    |> refute_has("#coach-notice")
  end

  test "failure row 12: Stop cancels a held run and nothing half-finished is kept", %{
    conn: conn,
    scope: scope
  } do
    put_coach_key("test-key-not-real")
    test = self()

    held = Fixture.tool_use([{"set_time_budget", %{"minutes_per_day" => 30, "weekdays" => [1]}}])

    Req.Test.stub(Switchback.Coach.Anthropic, fn conn ->
      # The stub runs in the run's own process, so a run that outlives Stop finishes with "Done."
      if Process.put(:row12_released, true) do
        Req.Test.json(conn, Fixture.text("Done."))
      else
        send(test, {:in_flight, self()})

        receive do
          :release -> Req.Test.json(conn, held)
        after
          10_000 -> exit(:shutdown)
        end
      end
    end)

    conn =
      conn
      |> sign_in(scope)
      |> visit(~p"/profile")
      |> assert_has(".phx-connected #coach-input:not([disabled])")
      |> say("Make it 30 minutes a day.")

    assert_receive {:in_flight, task}, 5_000
    ref = Process.monitor(task)

    conn
    |> click("#coach-stop")
    |> assert_has("#coach-notice", text: "Stopped.")
    |> assert_has("#coach-input:not([disabled])")

    send(task, :release)
    assert_receive {:DOWN, ^ref, :process, ^task, _}, 5_000
    assert Learners.get_learner(scope.learner.id).minutes_per_day == 20

    script([Fixture.text("Ok.")])

    conn
    |> say("Again")
    |> assert_has("#coach-turn [data-role=coach]", text: "Ok.")

    again = "[Page: Skill profile · Today: #{Switchback.Clock.today()}]\nAgain"
    assert %{"messages" => [%{"content" => ^again}]} = last_request()
  end
end
