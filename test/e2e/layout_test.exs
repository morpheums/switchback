defmodule SwitchbackWeb.E2E.LayoutTest do
  use SwitchbackWeb.E2ECase

  alias Switchback.Learners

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

  defp open_profile_row(conn, attrs \\ %{}) do
    scope = learner_with_goal([{"Elixir", 3}])
    [%{skill_id: id}] = Learners.list_goal_skills(scope)
    {:ok, _} = Learners.put_profile_skill(scope, Map.merge(%{skill_id: id, level: 3}, attrs))

    conn
    |> sign_in(scope)
    |> visit(~p"/profile")
    |> assert_has(".phx-connected #toggle-#{id}")
    |> click("#toggle-#{id}")
    |> assert_has("#toggle-#{id}[aria-expanded=true]")
    |> then(&{&1, id})
  end

  defp measure_spans(conn, id) do
    test = self()

    evaluate(
      conn,
      """
      (() => {
        const right = (el) => el.getBoundingClientRect().right;
        const row = document.querySelector('#toggle-#{id}').closest('tr');
        return {table: right(document.querySelector('#skills-table')), cell: right(row.lastElementChild), detail: right(row.nextElementSibling.lastElementChild)};
      })()
      """,
      &send(test, {:spans, &1})
    )

    assert_receive {:spans, spans}
    assert_near(spans["cell"], spans["table"])
    assert_near(spans["detail"], spans["table"])
  end

  defp toggle_ring(conn, id) do
    test = self()

    conn = assert_has(conn, "#toggle-#{id}:focus")

    evaluate(
      conn,
      """
      (() => {
        const toggle = document.querySelector('#toggle-#{id}');
        return {focused: document.activeElement === toggle, ring: toggle.matches(':focus-visible'), outline: getComputedStyle(toggle).outlineStyle, marked: toggle.hasAttribute('data-pointer-focus')};
      })()
      """,
      &send(test, {:focus, &1})
    )
  end

  @tag browser_context_opts: [viewport: %{width: 1440, height: 900}]
  test "the detail row spans the table when no skill has years or a last-used date", %{conn: conn} do
    {conn, id} = open_profile_row(conn)
    measure_spans(conn, id)
  end

  @tag browser_context_opts: [viewport: %{width: 1440, height: 900}]
  test "the detail row spans the table when only Years is hidden", %{conn: conn} do
    {conn, id} = open_profile_row(conn, %{last_used_on: ~D[2024-05-01]})
    measure_spans(conn, id)
  end

  @tag browser_context_opts: [viewport: %{width: 1440, height: 900}]
  test "the detail row spans the table when only Last used is hidden", %{conn: conn} do
    {conn, id} = open_profile_row(conn, %{years: 4})
    measure_spans(conn, id)
  end

  @tag browser_context_opts: [viewport: %{width: 1440, height: 900}]
  test "focus moved by the page after a mouse click shows no keyboard ring", %{conn: conn} do
    {conn, id} = open_profile_row(conn)

    conn
    |> press("#confirm-#{id}", "Shift")
    |> click("#confirm-#{id}")
    |> refute_has("#confirm-#{id}")
    |> toggle_ring(id)

    assert_receive {:focus, %{"focused" => true, "ring" => false, "outline" => "none"}}
  end

  @tag browser_context_opts: [viewport: %{width: 1440, height: 900}]
  test "focus moved by the page after a key press shows the keyboard ring", %{conn: conn} do
    {conn, id} = open_profile_row(conn)

    conn
    |> press("#confirm-#{id}", "Enter")
    |> refute_has("#confirm-#{id}")
    |> toggle_ring(id)

    assert_receive {:focus, %{"focused" => true, "ring" => true, "outline" => outline}}
    refute outline == "none"
  end

  @tag browser_context_opts: [viewport: %{width: 1440, height: 900}]
  test "a key press clears the pointer mark on a toggle focused by the page after a click", %{
    conn: conn
  } do
    {conn, id} = open_profile_row(conn)

    conn
    |> click("#confirm-#{id}")
    |> refute_has("#confirm-#{id}")
    |> toggle_ring(id)

    assert_receive {:focus, %{"focused" => true, "marked" => true}}

    conn
    |> press("#toggle-#{id}", "ArrowRight")
    |> toggle_ring(id)

    assert_receive {:focus, %{"marked" => false}}
  end
end
