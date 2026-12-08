defmodule SwitchbackWeb.AgentConnectTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Switchback.Learners

  setup %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    %{conn: init_test_session(conn, %{"learner_id" => learner.id}), learner: learner}
  end

  defp command_head do
    ~s(claude mcp add --transport http --scope user switchback #{url(~p"/mcp")} --header "Authorization: Bearer )
  end

  defp replied_token(view) do
    render_hook(view, "agent_token", %{})
    assert_reply(view, %{command: command})

    head = command_head()
    assert String.starts_with?(command, head)
    assert String.ends_with?(command, ~s("))
    command |> String.replace_prefix(head, "") |> String.trim_trailing(~s("))
  end

  # "SFMyNTY" heads every Phoenix.Token; of those, only a resume token verifies, whenever it was signed.
  defp resume_tokens(html) do
    ~r/SFMyNTY\.[\w-]+\.[\w-]+/
    |> Regex.scan(html)
    |> List.flatten()
    |> Enum.filter(&match?({:ok, _}, Learners.verify_resume_token(SwitchbackWeb.Endpoint, &1)))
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

  test "no page holds a resume token before a click, nor after the replies that carry one", %{
    conn: conn
  } do
    for path <- [~p"/", ~p"/profile", ~p"/goal", ~p"/gap", ~p"/path", ~p"/progress"] do
      page = conn |> get(path) |> html_response(200)
      assert resume_tokens(page) == [], "#{path} renders a resume token"

      {:ok, view, _html} = live(conn, path)
      replied_token(view)
      render_hook(view, "resume_link", %{})
      assert_reply(view, %{url: url})
      assert [_token] = resume_tokens(url)

      assert resume_tokens(render(view)) == [], "#{path} holds a resume token after the replies"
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
