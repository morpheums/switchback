defmodule SwitchbackWeb.AgentConnectTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Switchback.Learners

  setup %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    %{conn: init_test_session(conn, %{"learner_id" => learner.id}), learner: learner}
  end

  defp rendered_token(view) do
    [url] = view |> element("#copy-resume-link") |> render() |> attribute("data-url")
    URI.decode_query(URI.parse(url).query)["token"]
  end

  defp attribute(html, name), do: html |> LazyHTML.from_fragment() |> LazyHTML.attribute(name)

  test "the account menu offers to connect a coding agent with the endpoint's command", %{
    conn: conn
  } do
    {:ok, view, _html} = live(conn, ~p"/profile")

    assert has_element?(view, "#agent-connect-open", "Connect your coding agent")
    command = view |> element("#agent-connect-command") |> render()

    for part <- ["/mcp", "--transport http", "--header", "SWITCHBACK_TOKEN"],
        do: assert(command =~ part)
  end

  test "the dialog holds no token before the click", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/profile")
    token = rendered_token(view)

    assert {:ok, _} = Learners.verify_resume_token(SwitchbackWeb.Endpoint, token)
    [prefix | _] = String.split(token, ".")
    dialog = view |> element("#agent-connect-dialog") |> render()

    # A freshly signed token differs from the page's, so look for the signed-token prefix too.
    refute dialog =~ token
    refute dialog =~ prefix
  end

  test "the hand-copy field is hidden, empty and read-only until the hook fills it", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/profile")

    assert has_element?(view, "#agent-token-manual[hidden]")
    assert has_element?(view, "#agent-token-field[readonly]")
    refute has_element?(view, "#agent-token-field[value]")
  end

  test "Copy token is the dialog's focused primary action", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/profile")

    assert has_element?(view, "#agent-token-copy[autofocus]")
    refute has_element?(view, "#agent-connect-close[autofocus]")
  end

  test "Copy token asks the server, which replies with this learner's token", %{
    conn: conn,
    learner: learner
  } do
    {:ok, view, _html} = live(conn, ~p"/profile")

    render_hook(view, "agent_token", %{})
    assert_reply(view, %{token: token})

    assert {:ok, %{id: id}} = Learners.verify_resume_token(SwitchbackWeb.Endpoint, token)
    assert id == learner.id
  end
end
