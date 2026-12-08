defmodule SwitchbackWeb.E2E.TitleLineTest do
  use SwitchbackWeb.E2ECase

  alias Switchback.Learners

  @moduletag :capture_log

  @pages ~w(/profile /goal /gap /path /progress)

  @h1_top """
  (async () => {
    await Promise.all(document.getAnimations().map((a) => a.finished.catch(() => null)));
    return document.querySelector("main h1").getBoundingClientRect().top;
  })()
  """

  defp learner do
    scope =
      learner_with_goal(
        [{"Elixir", 3}, {"Phoenix", 3}],
        "Full-stack Elixir Engineer (Fernbrook Studio)"
      )

    {:ok, _} = Learners.set_time_budget(scope, %{weekdays: Enum.to_list(1..7)})
    scope
  end

  @tag browser_context_opts: [viewport: %{width: 1440, height: 900}]
  test "at 1440 every stage page's h1 starts at the same top", %{conn: conn} do
    test = self()

    conn
    |> sign_in(learner())
    |> then(fn session ->
      Enum.reduce(@pages, session, fn page, session ->
        session
        |> visit(page)
        |> assert_has(".phx-connected main h1")
        |> evaluate(@h1_top, &send(test, {:top, page, &1}))
      end)
    end)
    |> assert_has("#continue-field #done-today")

    tops =
      for page <- @pages do
        assert_receive {:top, ^page, top}
        {page, top}
      end

    assert tops |> Enum.map(&elem(&1, 1)) |> Enum.uniq() |> length() == 1, inspect(tops)
  end

  @tag browser_context_opts: [viewport: %{width: 1280, height: 800}]
  test "at 1280 the stage tabs show whole beside a long goal name", %{conn: conn} do
    test = self()

    conn
    |> sign_in(learner())
    |> visit(~p"/progress")
    |> assert_has(".phx-connected #today-marker")
    |> evaluate(
      "(() => { const nav = document.querySelector('nav#stages'); return nav.scrollWidth - nav.clientWidth })()",
      &send(test, {:clipped, &1})
    )

    assert_receive {:clipped, 0}
  end
end
