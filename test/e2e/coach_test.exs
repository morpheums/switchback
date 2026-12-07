defmodule SwitchbackWeb.E2E.CoachTest do
  use SwitchbackWeb.E2ECase

  import Switchback.CoachScript

  alias Switchback.Fixtures.Anthropic, as: Fixture
  alias Switchback.{Learners, Paths}
  alias Switchback.Learners.Scope

  @moduletag :capture_log

  setup do
    put_coach_key("test-key-not-real")
  end

  test "E5: the coach folds and unfolds by keyboard; Shift+Enter is a newline, Enter sends", %{
    conn: conn
  } do
    {:ok, learner} = Learners.create_learner()
    script([Fixture.text("Hello from the coach.")])

    conn
    |> sign_in(Scope.for_learner(learner))
    |> visit(~p"/profile")
    |> assert_has(".phx-connected #coach-input:not([disabled])")
    |> press("#coach-panel [data-coach-action=fold]", "Enter")
    |> assert_has("html[data-coach=folded] #coach-rail-open")
    |> refute_has("#coach-input")
    |> press("#coach-rail-open", "Enter")
    |> assert_has("html[data-coach=open] #coach-input")
    |> refute_has("#coach-rail-open")
    |> type("#coach-input", "line one")
    |> press("#coach-input", "Shift+Enter")
    |> type("#coach-input", "line two")
    |> evaluate(
      "document.querySelector('#coach-input').value",
      &assert(&1 == "line one\nline two")
    )
    |> refute_has("#coach-turn")
    |> press("#coach-input", "Enter")
    |> assert_has("#coach-turn [data-role=coach]", text: "Hello from the coach.")

    sent = "[Page: Skill profile · Today: #{Switchback.Clock.today()}]\nline one\nline two"
    assert %{"messages" => [%{"content" => ^sent}]} = last_request()
  end

  test "E12: moving to another page marks it in the coach, and a starter asks from there", %{
    conn: conn
  } do
    scope = learner_with_goal([{"Elixir", 3}, {"Docker", 3}])
    script([Fixture.text("Noted."), Fixture.text("Close Elixir first.")])

    conn
    |> sign_in(scope)
    |> visit(~p"/profile")
    |> assert_has(".phx-connected #coach-input:not([disabled])")
    |> refute_has("#coach-page-divider")
    |> type("#coach-input", "Hi")
    |> press("#coach-input", "Enter")
    |> assert_has("#coach-turn [data-role=coach]", text: "Noted.")
    |> click("#stage-gap")
    |> assert_has("#coach-page-divider", text: "Gap analysis")
    |> assert_has("#coach-turn [data-role=coach]", text: "Noted.")
    |> click("#coach-starter-1")
    |> assert_has("#coach-turn [data-role=coach]", text: "Close Elixir first.")
    |> refute_has("#coach-page-divider")

    assert %{"messages" => messages} = last_request()

    assert List.last(messages)["content"] =~
             "[Page: Gap analysis · Today: #{Switchback.Clock.today()}]\n"
  end

  test "E7: a scripted coach run moves a step, and Learning path redraws in the order", %{
    conn: conn
  } do
    scope = learner_with_goal([{"Elixir", 3}, {"Docker", 3}, {"Git", 3}])
    {:ok, plan} = Paths.current(scope)
    last = List.last(plan.steps).skill_id

    script([
      Fixture.tool_use([{"reorder", %{"skill_id" => last, "position" => 1}}]),
      Fixture.text("Moved it to the front.")
    ])

    conn
    |> sign_in(scope)
    |> visit(~p"/path")
    |> assert_has(".phx-connected #coach-input:not([disabled])")
    |> refute_has("#steps-table > tbody:first-of-type#step-#{last}")
    |> type("#coach-input", "Put that one first.")
    |> press("#coach-input", "Enter")
    |> assert_has("#coach-did li[data-line=done]")
    |> assert_has("#coach-turn [data-role=coach]", text: "Moved it to the front.")
    |> assert_has("#steps-table > tbody:first-of-type#step-#{last}")

    {:ok, plan} = Paths.current(scope)
    assert hd(plan.steps).skill_id == last
  end
end
