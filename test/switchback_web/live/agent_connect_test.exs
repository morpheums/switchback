defmodule SwitchbackWeb.AgentConnectTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Switchback.Learners

  setup %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    %{conn: init_test_session(conn, %{"learner_id" => learner.id}), learner: learner}
  end

  defp command_head do
    ~s(claude mcp add --transport http switchback #{url(~p"/mcp")} --header "Authorization: Bearer )
  end

  defp replied_token(view) do
    render_hook(view, "agent_token", %{})
    assert_reply(view, %{command: command})

    head = command_head()
    assert String.starts_with?(command, head)
    assert String.ends_with?(command, ~s("))
    command |> String.replace_prefix(head, "") |> String.trim_trailing(~s("))
  end

  test "the account menu offers the one-line command, with the token masked", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/profile")

    assert has_element?(view, "#agent-connect-open", "Connect your coding agent")
    command = view |> element("#agent-connect-command") |> render() |> LazyHTML.from_fragment()

    assert String.starts_with?(LazyHTML.text(command), command_head())
    assert has_element?(view, "#agent-connect-command [aria-hidden]", "••••••••")
  end

  test "Copy command gets the whole command with this learner's token from the server", %{
    conn: conn,
    learner: learner
  } do
    {:ok, view, _html} = live(conn, ~p"/profile")

    assert {:ok, %{id: id}} =
             Learners.verify_resume_token(SwitchbackWeb.Endpoint, replied_token(view))

    assert id == learner.id
  end

  test "the dialog holds no token, before or after the reply that carries one", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/profile")
    before = view |> element("#agent-connect-dialog") |> render()
    token = replied_token(view)
    after_reply = view |> element("#agent-connect-dialog") |> render()

    # Each signing differs, so the signed-token prefix catches any token, not only this one.
    [prefix | _] = String.split(token, ".")

    for dialog <- [before, after_reply] do
      refute dialog =~ token
      refute dialog =~ prefix
    end
  end

  test "the hand-copy field is hidden, empty and read-only until the hook fills it", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/profile")

    assert has_element?(view, "#agent-token-manual[hidden]")
    assert has_element?(view, "#agent-token-field[readonly]")
    refute has_element?(view, "#agent-token-field[value]")
  end

  test "Copy command is the dialog's focused primary action", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/profile")

    assert has_element?(view, "#agent-token-copy[autofocus]", "Copy command")
    refute has_element?(view, "#agent-connect-close[autofocus]")
  end
end
