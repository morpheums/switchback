defmodule SwitchbackWeb.E2E.KeyboardTest do
  use SwitchbackWeb.E2ECase

  alias Switchback.Learners

  defp ids(conn, selector) do
    test = self()
    script = "s => Array.from(document.querySelectorAll(s)).map(el => el.id)"
    evaluate(conn, script, [is_function: true, arg: selector], &send(test, {:ids, &1}))
    assert_receive {:ids, ids}
    ids
  end

  test "E3: on Gap analysis the arrow keys walk the route rows, Enter pins, Escape unpins", %{
    conn: conn
  } do
    scope = learner_with_goal([{"Elixir", 3}, {"Docker", 3}, {"Git", 3}])

    conn =
      conn
      |> sign_in(scope)
      |> visit(~p"/gap")
      |> assert_has(".phx-connected #route-rows [data-row-button]")

    [first, second, third] = ids(conn, "#gap-rows [data-row-button]")

    conn
    |> press("##{first}", "ArrowDown")
    |> assert_has("##{second}:focus")
    |> assert_has("##{second}[tabindex='0']")
    |> assert_has("##{first}[tabindex='-1']")
    |> press("##{second}", "End")
    |> assert_has("##{third}:focus")
    |> press("##{third}", "Home")
    |> assert_has("##{first}:focus")
    |> press("##{first}", "Enter")
    |> assert_has("##{first}[aria-pressed=true]")
    |> press("##{first}", "Escape")
    |> assert_has("##{first}[aria-pressed=false]")
  end

  test "E3: on Learning path the arrow keys walk the steps list", %{conn: conn} do
    scope = learner_with_goal([{"Elixir", 3}, {"Docker", 3}, {"Git", 3}])

    conn =
      conn
      |> sign_in(scope)
      |> visit(~p"/path")
      |> assert_has(".phx-connected #steps-table [data-step-button]")

    [first, second, third] = ids(conn, "#steps-table [data-step-button]")

    conn
    |> press("##{first}", "ArrowDown")
    |> assert_has("##{second}:focus")
    |> press("##{second}", "ArrowUp")
    |> assert_has("##{first}:focus")
    |> press("##{first}", "End")
    |> assert_has("##{third}:focus")
    |> assert_has("##{third}[tabindex='0']")
  end

  test "E3: on Skill profile the rows are one tab stop; arrows walk them, Enter opens the editor, Escape cancels",
       %{conn: conn} do
    scope = learner_with_goal([{"Elixir", 3}, {"Docker", 3}, {"Git", 3}])

    for %{skill_id: id} <- Learners.list_goal_skills(scope),
        do: {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: id, level: 2}, confirm: true)

    conn =
      conn
      |> sign_in(scope)
      |> visit(~p"/profile")
      |> assert_has(".phx-connected #skill-rows [data-row-button][tabindex='0']")

    [first, second, third] = ids(conn, "#skills-table [data-row-button]")
    id = String.replace_prefix(first, "toggle-", "")

    conn
    |> assert_has("##{second}[tabindex='-1']")
    |> press("##{first}", "ArrowDown")
    |> assert_has("##{second}:focus")
    |> assert_has("##{first}[tabindex='-1']")
    |> press("##{second}", "End")
    |> assert_has("##{third}:focus")
    |> press("##{third}", "Home")
    |> assert_has("##{first}:focus")
    |> press("##{first}", "Enter")
    |> assert_has("##{first}[aria-expanded=true]")
    |> assert_has("#level-#{id}-2:focus")
    |> press("#level-#{id}-2", "ArrowRight")
    |> assert_has("#unsaved-#{id}")
    |> press("#level-#{id}-3", "Escape")
    |> assert_has("##{first}[aria-expanded=false]")
    |> assert_has("##{first}:focus")

    assert Enum.all?(Learners.list_profile(scope), &(&1.level == 2))
  end

  test "on Progress the finish question takes focus on its title, and Escape closes it and hands focus back",
       %{conn: conn} do
    scope = learner_with_goal([{"Elixir", 3}, {"Docker", 3}])
    {:ok, _} = Learners.set_time_budget(scope, %{weekdays: Enum.to_list(1..7)})

    conn
    |> sign_in(scope)
    |> visit(~p"/progress")
    |> assert_has(".phx-connected #done-early")
    |> click("#done-early")
    |> assert_has("#confirm-early-title:focus")
    |> press("#confirm-early-title", "Escape")
    |> refute_has("#confirm-early")
    |> assert_has("#done-early:focus")
    |> click("#done-early")
    |> press("#cancel-early", "Escape")
    |> refute_has("#confirm-early")
    |> assert_has("#done-early:focus")
  end
end
