defmodule SwitchbackWeb.E2E.LayoutTest do
  use SwitchbackWeb.E2ECase

  @moduletag :capture_log

  @geometry """
  (async () => {
    await Promise.all(document.getAnimations().map((a) => a.finished.catch(() => null)));
    const box = (sel) => { const r = document.querySelector(sel).getBoundingClientRect(); return {left: r.left, right: r.right, width: r.width}; };
    return {
      window: document.documentElement.clientWidth,
      frame: box('#frame'),
      coach: box('#coach'),
      head: box('#running-head'),
      brand: box('#brand'),
      stages: box('#stages'),
      inner: box('#shell-inner')
    };
  })()
  """

  setup do
    put_coach_key("test-key-not-real")
  end

  defp open_profile(conn) do
    conn
    |> sign_in(learner_with_goal([{"Elixir", 3}, {"Docker", 3}]))
    |> visit(~p"/profile")
    |> assert_has(".phx-connected #coach-input:not([disabled])")
  end

  defp geometry(conn) do
    test = self()
    evaluate(conn, @geometry, &send(test, {:geometry, &1}))
    assert_receive {:geometry, geometry}
    geometry
  end

  defp assert_near(a, b), do: assert(abs(a - b) <= 1, "#{a} is not within 1px of #{b}")

  @tag browser_context_opts: [viewport: %{width: 1920, height: 1080}]
  test "at 1920 the frame is a centred 1600 px box; the coach and the shell line up with it", %{
    conn: conn
  } do
    g = conn |> open_profile() |> geometry()

    assert_near(g["frame"]["width"], 1600)
    assert_near(g["frame"]["left"], g["window"] - g["frame"]["right"])
    assert_near(g["coach"]["right"], g["frame"]["right"])
    assert_near(g["inner"]["left"], g["frame"]["left"])
    assert_near(g["inner"]["right"], g["frame"]["right"])
    assert_near(g["brand"]["left"], g["head"]["left"])
    assert g["stages"]["left"] >= g["brand"]["right"]
    assert g["stages"]["right"] <= g["inner"]["right"] + 1
  end

  @tag browser_context_opts: [viewport: %{width: 1920, height: 1080}]
  test "folded, the rail still sits at the frame's right edge", %{conn: conn} do
    g =
      conn
      |> open_profile()
      |> press("#coach-panel [data-coach-action=fold]", "Enter")
      |> assert_has("html[data-coach=folded] #coach-rail-open")
      |> geometry()

    assert g["coach"]["width"] < 100
    assert_near(g["coach"]["right"], g["frame"]["right"])
    assert_near(g["frame"]["width"], 1600)
  end

  @tag browser_context_opts: [viewport: %{width: 1280, height: 800}]
  test "at 1280 the frame fills the window with no gutter", %{conn: conn} do
    g = conn |> open_profile() |> geometry()

    assert_near(g["frame"]["left"], 0)
    assert_near(g["frame"]["width"], g["window"])
  end
end
