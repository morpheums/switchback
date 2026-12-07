defmodule SwitchbackWeb.E2E.AgentTokenTest do
  use SwitchbackWeb.E2ECase

  alias Switchback.Learners
  alias Switchback.Learners.Scope

  test "when the clipboard refuses, Copy token reveals the token to copy by hand", %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    test = self()

    conn
    |> sign_in(Scope.for_learner(learner))
    |> visit(~p"/profile")
    |> assert_has(".phx-connected #account")
    |> evaluate("""
    (() => {
      const refuse = () => Promise.reject(new DOMException("denied", "NotAllowedError"))
      Object.defineProperty(navigator, "clipboard", {value: {write: refuse, writeText: refuse}})
    })()
    """)
    |> click("#account")
    |> click("#agent-connect-open")
    |> refute_has("#agent-token-manual")
    |> click("#agent-token-copy")
    |> assert_has("#agent-token-field")
    |> refute_has("#agent-token-copy[aria-busy]")
    |> evaluate("document.querySelector('#agent-token-field').value", &send(test, {:token, &1}))

    assert_receive {:token, token}
    assert {:ok, %{id: id}} = Learners.verify_resume_token(SwitchbackWeb.Endpoint, token)
    assert id == learner.id
  end
end
