defmodule SwitchbackWeb.E2E.OpenInVscodeTest do
  use SwitchbackWeb.E2ECase

  alias Switchback.Learners

  # Chromium refocuses the opener before the close event, so read focus after the hook's close handler.
  @await_close """
  (() => {
    const dialog = document.querySelector("#agent-connect-dialog")
    window.focusAfterClose = new Promise((done) =>
      dialog.addEventListener("close", () => done(document.activeElement.id), {once: true}))
  })()
  """

  test "Connect your coding agent, under Open in VS Code, opens the Connect dialog and gets focus back when it closes",
       %{conn: conn} do
    scope = learner_with_goal([{"Elixir", 3}])
    {:ok, _} = Learners.set_time_budget(scope, %{weekdays: Enum.to_list(1..7)})
    test = self()

    conn
    |> sign_in(scope)
    |> visit(~p"/progress")
    |> assert_has(".phx-connected #open-in-vscode")
    |> refute_has("#agent-connect-dialog[open]")
    |> click("#vscode-connect")
    |> assert_has("#agent-connect-dialog[open]")
    |> evaluate(@await_close)
    |> press("#agent-token-copy", "Escape")
    |> evaluate("window.focusAfterClose", &send(test, {:from_progress, &1}))
    |> click("#account")
    |> click("#agent-connect-open")
    |> assert_has("#agent-connect-dialog[open]")
    |> evaluate(@await_close)
    |> click("#agent-connect-close")
    |> evaluate("window.focusAfterClose", &send(test, {:from_menu, &1}))

    assert_receive {:from_progress, "vscode-connect"}
    assert_receive {:from_menu, "account"}
  end
end
