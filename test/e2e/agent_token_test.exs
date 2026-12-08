defmodule SwitchbackWeb.E2E.AgentTokenTest do
  use SwitchbackWeb.E2ECase

  alias Switchback.Learners
  alias Switchback.Learners.Scope

  # Chromium drops focus from a focused button that gets disabled only after a rendered frame, so read after one.
  @copy_after_frame """
  new Promise((done) => requestAnimationFrame(() => requestAnimationFrame(() => {
    const copy = document.querySelector("#agent-token-copy")
    done({focused: document.activeElement === copy, busy: copy.hasAttribute("aria-busy")})
  })))
  """

  @overflow """
  ["#agent-connect-command", "#agent-connect-dialog"].map((sel) => {
    const el = document.querySelector(sel)
    return el.scrollWidth - el.clientWidth
  })
  """

  defp open_dialog(conn, learner, setup_js \\ "null") do
    conn
    |> sign_in(Scope.for_learner(learner))
    |> visit(~p"/profile")
    |> assert_has(".phx-connected #account")
    |> evaluate(setup_js)
    |> click("#account")
    |> click("#agent-connect-open")
  end

  defp assert_learners_command(command, learner) do
    head =
      ~s(claude mcp add --transport http --scope user switchback #{url(~p"/mcp")} --header "Authorization: Bearer )

    assert String.starts_with?(command, head)
    assert String.ends_with?(command, ~s("))
    token = command |> String.replace_prefix(head, "") |> String.trim_trailing(~s("))

    assert {:ok, %{id: id}} = Learners.verify_resume_token(SwitchbackWeb.Endpoint, token)
    assert id == learner.id
  end

  @tag browser_context_opts: [permissions: ["clipboard-read", "clipboard-write"]]
  test "Copy command puts the whole command, with this learner's token, on the clipboard", %{
    conn: conn
  } do
    {:ok, learner} = Learners.create_learner()
    test = self()

    conn
    |> open_dialog(learner)
    |> click("#agent-token-copy")
    |> assert_has("#agent-token-status", text: "Command copied")
    |> evaluate("navigator.clipboard.readText()", &send(test, {:copied, &1}))

    assert_receive {:copied, command}
    assert_learners_command(command, learner)
  end

  test "when the clipboard refuses, Copy command reveals the whole command to copy by hand", %{
    conn: conn
  } do
    {:ok, learner} = Learners.create_learner()
    test = self()

    conn
    |> open_dialog(learner, """
    (() => {
      const refuse = () => Promise.reject(new DOMException("denied", "NotAllowedError"))
      Object.defineProperty(navigator, "clipboard", {value: {write: refuse, writeText: refuse}})
    })()
    """)
    |> refute_has("#agent-token-manual")
    |> click("#agent-token-copy")
    |> assert_has("#agent-token-field")
    |> refute_has("#agent-token-copy[aria-busy]")
    |> evaluate("document.querySelector('#agent-token-field').value", &send(test, {:field, &1}))

    assert_receive {:field, command}
    assert_learners_command(command, learner)
  end

  test "while the clipboard is pending, Copy command keeps focus and ignores another press", %{
    conn: conn
  } do
    {:ok, learner} = Learners.create_learner()
    test = self()

    conn
    |> open_dialog(learner, """
    (() => {
      window.writes = 0
      const hold = () => { window.writes++; return new Promise((done) => { window.release = done }) }
      Object.defineProperty(navigator, "clipboard", {value: {write: hold, writeText: hold}})
    })()
    """)
    |> click("#agent-token-copy")
    |> evaluate(@copy_after_frame, &send(test, {:pending, &1}))
    |> press("#agent-token-copy", "Enter")
    |> evaluate("window.writes", &send(test, {:writes, &1}))
    |> evaluate("window.release()")
    |> assert_has("#agent-token-status", text: "Command copied")
    |> evaluate(@copy_after_frame, &send(test, {:copied, &1}))

    assert_receive {:pending, %{"focused" => true, "busy" => true}}
    assert_receive {:writes, 1}
    assert_receive {:copied, %{"focused" => true, "busy" => false}}
  end

  for width <- [390, 1440] do
    @tag browser_context_opts: [viewport: %{width: width, height: 844}]
    test "at #{width} the command wraps inside its box, with no sideways scroll", %{conn: conn} do
      {:ok, learner} = Learners.create_learner()
      test = self()

      conn
      |> open_dialog(learner)
      |> assert_has("#agent-connect-dialog[open]")
      |> evaluate(@overflow, &send(test, {:overflow, &1}))

      assert_receive {:overflow, [0, 0]}
    end
  end
end
