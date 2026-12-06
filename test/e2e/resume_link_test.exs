defmodule SwitchbackWeb.E2E.ResumeLinkTest do
  use SwitchbackWeb.E2ECase

  alias Switchback.Learners
  alias Switchback.Learners.Scope

  @tag browser_context_opts: [permissions: ["clipboard-read", "clipboard-write"]]
  test "E6: Copy resume link puts the menu's link on the clipboard, and it signs this learner in",
       %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    test = self()

    conn
    |> sign_in(Scope.for_learner(learner))
    |> visit(~p"/profile")
    |> assert_has(".phx-connected #account")
    |> click("#account")
    |> click("#copy-resume-link")
    |> assert_has("#toast")
    |> refute_has("#account-menu")
    |> evaluate(
      "document.querySelector('#copy-resume-link').dataset.url",
      &send(test, {:shown, &1})
    )
    |> evaluate("navigator.clipboard.readText()", &send(test, {:copied, &1}))

    assert_receive {:shown, shown}
    assert_receive {:copied, ^shown}
    %{"token" => token} = URI.decode_query(URI.parse(shown).query)
    assert {:ok, %{id: id}} = Learners.verify_resume_token(SwitchbackWeb.Endpoint, token)
    assert id == learner.id
  end
end
