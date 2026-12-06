defmodule SwitchbackWeb.E2E.KeyboardTest do
  use SwitchbackWeb.E2ECase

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
end
