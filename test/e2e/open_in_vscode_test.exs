defmodule SwitchbackWeb.E2E.OpenInVscodeTest do
  use SwitchbackWeb.E2ECase

  alias Switchback.Learners

  test "Connect your coding agent, under Open in VS Code, opens the account menu's Connect dialog",
       %{conn: conn} do
    scope = learner_with_goal([{"Elixir", 3}])
    {:ok, _} = Learners.set_time_budget(scope, %{weekdays: Enum.to_list(1..7)})

    conn
    |> sign_in(scope)
    |> visit(~p"/progress")
    |> assert_has(".phx-connected #open-in-vscode")
    |> refute_has("#agent-connect-dialog[open]")
    |> click("#vscode-connect")
    |> assert_has("#agent-connect-dialog[open]")
  end
end
