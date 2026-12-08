defmodule SwitchbackWeb.E2E.MotionAndThemeTest do
  use SwitchbackWeb.E2ECase

  alias Switchback.Learners

  @bar "#schedule-plot button[data-step]"

  # Painting both colours on a canvas compares rgb pixels, whatever form each colour is serialised in.
  @body_and_ground_rgb """
  (() => {
    const ctx = document.createElement('canvas').getContext('2d', {willReadFrequently: true});
    const rgb = (c) => { ctx.clearRect(0, 0, 1, 1); ctx.fillStyle = c; ctx.fillRect(0, 0, 1, 1); return Array.from(ctx.getImageData(0, 0, 1, 1).data.slice(0, 3)); };
    const root = getComputedStyle(document.documentElement);
    return [rgb(getComputedStyle(document.body).backgroundColor), rgb(root.getPropertyValue('--color-ground').trim())];
  })()
  """

  defp computed(conn, script) do
    test = self()
    evaluate(conn, script, &send(test, {:computed, &1}))
    assert_receive {:computed, value}
    value
  end

  defp open_path(conn) do
    scope = learner_with_goal([{"Elixir", 3}, {"Docker", 3}])

    conn
    |> sign_in(scope)
    |> visit(~p"/path")
    |> assert_has(".phx-connected #{@bar}")
  end

  test "E8: with motion allowed the schedule bars draw in", %{conn: conn} do
    conn = open_path(conn)

    assert computed(conn, "getComputedStyle(document.querySelector('#{@bar}')).animationName") ==
             "draw"
  end

  @tag browser_context_opts: [reduced_motion: "reduce", color_scheme: :dark]
  test "E8: reduced motion shows the bars without animation; a dark preference keeps the light page",
       %{conn: conn} do
    conn = open_path(conn) |> assert_has("html[data-theme=dark]")

    assert computed(conn, "getComputedStyle(document.querySelector('#{@bar}')).animationName") ==
             "none"

    [body, ground] = computed(conn, @body_and_ground_rgb)

    assert body == ground
    assert Enum.min(body) > 200
  end

  @watch_saves """
  (() => {
    const el = document.querySelector('#route-saves-hours');
    window.seen = [];
    window.tweened = false;
    new MutationObserver(() => window.seen.push(el.textContent.trim()))
      .observe(el, {subtree: true, childList: true, characterData: true});
    new MutationObserver(() => { if (el.hasAttribute('data-tweening')) window.tweened = true; })
      .observe(el, {attributes: true, attributeFilter: ['data-tweening']});
    return true;
  })()
  """

  @watch_animate """
  window.animated = [];
  const animate = Element.prototype.animate;
  Element.prototype.animate = function (...args) { window.animated.push(this.id); return animate.apply(this, args); };
  """

  # An init script runs before the page's own, so the first render's animate calls are recorded too.
  defp watch_animate(conn) do
    unwrap(conn, fn %{context_id: id} ->
      {:ok, _} =
        PlaywrightEx.BrowserContext.add_init_script(id, source: @watch_animate, timeout: 5_000)
    end)
  end

  defp route_with_saves(conn) do
    scope = learner_with_goal([{"Elixir", 5}, {"Docker", 5}, {"Git", 5}])
    goal = Learners.list_goal_skills(scope)

    for %{skill_id: id} <- goal,
        do: {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: id, level: 3}, confirm: true)

    conn =
      conn
      |> sign_in(scope)
      |> visit(~p"/gap")
      |> assert_has(".phx-connected #route-saves-hours", text: "12")

    {conn, hd(goal).skill_id}
  end

  defp goal_row_cycle(conn) do
    scope = learner_with_goal([{"Docker", 3}, {"Git", 2}])
    [%{skill_id: id} | _] = Learners.list_goal_skills(scope)

    conn =
      conn
      |> sign_in(scope)
      |> watch_animate()
      |> visit(~p"/goal")
      |> assert_has(".phx-connected #goal-skill-#{id}")

    refute Enum.any?(computed(conn, "window.animated"), &String.starts_with?(&1, "goal-skill-"))

    conn
    |> click("#remove-#{id}")
    |> assert_has("#goal-toast", text: "Removed")
    |> click("#goal-toast-undo")
    |> assert_has("#goal-skill-#{id}")

    {conn, id}
  end

  test "E8: with motion allowed a changed total counts to the server's value and ends on it",
       %{conn: conn} do
    {conn, id} = route_with_saves(conn)
    assert computed(conn, @watch_saves)

    conn
    |> click("#open-#{id}")
    |> click("#remove-#{id}")
    |> assert_has("#route-saves-hours:not([data-tweening])", text: "8")

    seen = computed(conn, "window.seen")
    assert List.last(seen) == "8"
    assert Enum.any?(seen, &(&1 not in ["8", "12"]))

    assert computed(conn, "document.querySelector('#route-saves-hours').textContent.trim()") ==
             "8"
  end

  @tag browser_context_opts: [reduced_motion: "reduce"]
  test "E8: under reduced motion a changed total shows the server's value at once", %{conn: conn} do
    {conn, id} = route_with_saves(conn)
    assert computed(conn, @watch_saves)

    conn
    |> click("#open-#{id}")
    |> click("#remove-#{id}")
    |> assert_has("#route-saves-hours:not([data-tweening])", text: "8")

    assert computed(conn, "window.seen") == ["8"]
    refute computed(conn, "window.tweened")
  end

  test "E8: a goal row put back after mount fades in, and the rows of the first render do not",
       %{conn: conn} do
    {conn, id} = goal_row_cycle(conn)

    # phx-mounted runs after the patch, so wait in the page, with a deadline, for the row's animation.
    settled = """
    new Promise((resolve) => {
      const deadline = Date.now() + 3000;
      const check = () => window.animated.includes('goal-skill-#{id}') || Date.now() > deadline
        ? resolve(window.animated) : requestAnimationFrame(check);
      check();
    })
    """

    rows = conn |> computed(settled) |> Enum.filter(&String.starts_with?(&1, "goal-skill-"))
    assert rows == ["goal-skill-#{id}"]
  end

  @tag browser_context_opts: [reduced_motion: "reduce"]
  test "E8: under reduced motion a goal row put back has no running animation", %{conn: conn} do
    {conn, id} = goal_row_cycle(conn)

    assert_has(conn, "#goal-skill-#{id}[phx-mounted]")
    assert computed(conn, "window.animated") == []

    assert computed(
             conn,
             "document.querySelector('#goal-skill-#{id}').getAnimations().length"
           ) == 0
  end

  test "E8: moving to another stage fades the chapter in, and a first load does not", %{
    conn: conn
  } do
    scope = learner_with_goal([{"Elixir", 3}])

    conn =
      conn
      |> sign_in(scope)
      |> watch_animate()
      |> visit(~p"/gap")
      |> assert_has(".phx-connected #chapter")

    refute "chapter" in computed(conn, "window.animated")

    conn |> click("#stage-path") |> assert_has("#path-lede")

    assert "chapter" in computed(conn, "window.animated")
  end
end
