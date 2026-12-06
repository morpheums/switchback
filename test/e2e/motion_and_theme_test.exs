defmodule SwitchbackWeb.E2E.MotionAndThemeTest do
  use SwitchbackWeb.E2ECase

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
end
