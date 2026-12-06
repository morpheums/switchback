defmodule SwitchbackWeb.E2E.TwoTabsTest do
  use SwitchbackWeb.E2ECase

  alias PlaywrightEx.BrowserContext

  # A second page in the same browser context shares the session cookie, like a second tab.
  defp new_tab(conn) do
    test = self()
    PhoenixTest.Playwright.unwrap(conn, &send(test, {:context, &1.context_id}))
    assert_receive {:context, context_id}
    {:ok, page} = BrowserContext.new_page(context_id, timeout: 5_000)

    PhoenixTest.Playwright.build(%{
      context_id: context_id,
      page_id: page.guid,
      frame_id: page.main_frame.guid,
      tracing_id: nil,
      config: [accept_dialogs: true]
    })
  end

  test "E4: a new budget in one tab redraws Learning path in the other", %{conn: conn} do
    scope = learner_with_goal([{"Elixir", 3}, {"Docker", 3}])

    tab_a =
      conn
      |> sign_in(scope)
      |> visit(~p"/path")
      |> assert_has(".phx-connected #path-lede", text: "at 20 minutes a day")

    tab_b =
      conn
      |> new_tab()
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
