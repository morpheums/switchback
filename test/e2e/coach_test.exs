defmodule SwitchbackWeb.E2E.CoachTest do
  use SwitchbackWeb.E2ECase

  import Switchback.CoachScript

  alias Switchback.Fixtures.Anthropic, as: Fixture
  alias Switchback.Paths

  @moduletag :capture_log

  # The gap once the log has held still for 10 frames, so a smooth scroll has fully landed.
  @settled_gap """
  new Promise((resolve) => {
    const log = document.querySelector('#coach-log');
    const until = performance.now() + 3000;
    let last = -1, still = 0;
    const check = () => {
      still = log.scrollTop === last ? still + 1 : 0;
      last = log.scrollTop;
      if (still < 10 && performance.now() < until) return requestAnimationFrame(check);
      resolve(log.scrollHeight - log.scrollTop - log.clientHeight);
    };
    check();
  })
  """

  @scroll_to_top """
  new Promise((resolve) => {
    const log = document.querySelector('#coach-log');
    log.addEventListener('scroll', () => resolve(log.scrollTop), {once: true});
    log.scrollTop = 0;
  })
  """

  @top_after_a_moment "new Promise((resolve) => setTimeout(() => resolve(document.querySelector('#coach-log').scrollTop), 800))"

  setup do
    put_coach_key("test-key-not-real")
  end

  test "E5: the switch turns the coach Off and On by keyboard, through a stage change and a reload; Shift+Enter is a newline, Enter sends",
       %{conn: conn} do
    scope = learner_with_goal([{"Elixir", 3}])
    script([Fixture.text("Hello from the coach."), Fixture.text("Second reply.")])

    focused = fn conn ->
      evaluate(conn, "document.activeElement.id", &assert(&1 == "coach-switch"))
    end

    conn
    |> sign_in(scope)
    |> visit(~p"/profile")
    |> assert_has(".phx-connected #coach-input:not([disabled])")
    |> type("#coach-input", "Hi")
    |> press("#coach-input", "Enter")
    |> assert_has("#coach-turn [data-role=coach]", text: "Hello from the coach.")
    |> press("#coach-switch", "Space")
    |> assert_has("#coach-switch[aria-checked=false]")
    |> refute_has("#coach-input")
    |> then(focused)
    |> click("#stage-gap")
    |> assert_has("#coach-switch[aria-checked=false]")
    |> refute_has("#coach-input")
    |> press("#coach-switch", "Enter")
    |> assert_has("#coach-switch[aria-checked=true]")
    |> assert_has("#coach-turn [data-role=coach]", text: "Hello from the coach.")
    |> press("#coach-switch", "Enter")
    |> assert_has("#coach-switch[aria-checked=false]")
    |> reload_page()
    |> assert_has(".phx-connected #coach-switch[aria-checked=false]")
    |> refute_has("#coach-input")
    |> press("#coach-switch", "Enter")
    |> assert_has("#coach-input:not([disabled])")
    |> type("#coach-input", "line one")
    |> press("#coach-input", "Shift+Enter")
    |> type("#coach-input", "line two")
    |> evaluate(
      "document.querySelector('#coach-input').value",
      &assert(&1 == "line one\nline two")
    )
    |> press("#coach-input", "Enter")
    |> assert_has("#coach-turn [data-role=coach]", text: "Second reply.")

    sent = "[Page: Gap analysis · Today: #{Switchback.Clock.today()}]\nline one\nline two"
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

  test "the coach log follows new content at its bottom, stays put once scrolled up, and follows again on send",
       %{conn: conn} do
    scope = learner_with_goal([{"Elixir", 3}])
    script([Fixture.text(Enum.map_join(1..60, "\n", &"Line #{&1}.")), Fixture.text("Short.")])

    conn
    |> sign_in(scope)
    |> visit(~p"/profile")
    |> assert_has(".phx-connected #coach-input:not([disabled])")
    |> type("#coach-input", "Hi")
    |> press("#coach-input", "Enter")
    |> assert_has("#coach-turn [data-role=coach]", text: "Line 60.")
    |> evaluate(@settled_gap, &assert(&1 < 2))
    |> evaluate(@scroll_to_top, &assert(&1 == 0))
    |> click("#stage-gap")
    |> assert_has("#coach-page-divider", text: "Gap analysis")
    |> evaluate(@top_after_a_moment, &assert(&1 == 0))
    |> type("#coach-input", "Again")
    |> press("#coach-input", "Enter")
    |> assert_has("#coach-turn [data-role=coach]", text: "Short.")
    |> evaluate(@settled_gap, &assert(&1 < 2))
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
