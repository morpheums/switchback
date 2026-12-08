defmodule SwitchbackWeb.E2E.TwoTabsTest do
  use SwitchbackWeb.E2ECase

  test "E4: a new budget in one tab redraws Learning path in the other",
       %{conn: conn} = context do
    scope = learner_with_goal([{"Elixir", 3}, {"Docker", 3}])

    tab_a =
      conn
      |> sign_in(scope)
      |> visit(~p"/path")
      |> assert_has(".phx-connected #path-lede", text: "at 20 minutes a day")

    # A second browser context from the library's public setup, signed in as the same learner.
    [conn: other] = PhoenixTest.Playwright.Case.do_setup(context)

    tab_b =
      other
      |> sign_in(scope)
      |> visit(~p"/path")
      |> assert_has(".phx-connected #path-lede", text: "at 20 minutes a day")

    tab_a
    |> click("#budget-toggle")
    |> click("#minutes-40")
    |> assert_has("#budget-toggle", text: "40 min a day")

    tab_b
    |> assert_has("#path-lede", text: "at 40 minutes a day")
    |> assert_has("#budget-toggle", text: "40 min a day")
  end
end
