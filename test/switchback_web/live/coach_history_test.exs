defmodule SwitchbackWeb.CoachHistoryTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Switchback.Fixtures.Anthropic, as: Fixture
  alias Switchback.Learners

  @moduletag :capture_log

  @key "test-key-not-real"
  @await 2_000

  setup %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    previous = Application.get_all_env(:switchback)

    Application.put_env(:switchback, :anthropic_api_key, @key)
    Application.put_env(:switchback, :coach_run_opts, sleep: fn _ -> :ok end)

    on_exit(fn ->
      for key <- [:anthropic_api_key, :coach_run_opts] do
        case Keyword.fetch(previous, key) do
          {:ok, value} -> Application.put_env(:switchback, key, value)
          :error -> Application.delete_env(:switchback, key)
        end
      end
    end)

    %{conn: init_test_session(conn, %{"learner_id" => learner.id})}
  end

  # Replies in order; a nil step is a 529. Every request body goes to the test process.
  defp script(steps) do
    test = self()
    {:ok, counter} = Agent.start_link(fn -> 0 end)

    Req.Test.stub(Switchback.Coach.Anthropic, fn conn ->
      {:ok, raw, conn} = Plug.Conn.read_body(conn)
      send(test, {:request, Jason.decode!(raw)})
      n = Agent.get_and_update(counter, &{&1, &1 + 1})

      case Enum.at(steps, n) do
        nil -> Plug.Conn.send_resp(conn, 529, "{}")
        body -> Req.Test.json(conn, body)
      end
    end)
  end

  defp last_request(acc \\ nil) do
    receive do
      {:request, body} -> last_request(body)
    after
      0 -> acc
    end
  end

  test "failure row 12: a turn cut off after a tool call never reaches later requests", %{
    conn: conn
  } do
    {:ok, view, _html} = live(conn, ~p"/profile")
    coach = find_live_child(view, "coach-live")
    Req.Test.allow(Switchback.Coach.Anthropic, self(), coach.pid)

    script([
      Fixture.text("Hello."),
      Fixture.tool_use([{"read_overview", %{}}]),
      nil,
      nil,
      nil,
      Fixture.text("Fine.")
    ])

    send = fn text -> coach |> form("#coach-form", %{"message" => text}) |> render_submit() end

    send.("First")
    render_async(coach, @await)
    send.("Second")
    render_async(coach, @await)
    assert has_element?(coach, "#coach-log [data-line=done]")
    _ = last_request()

    send.("Third")
    render_async(coach, @await)

    assert %{"messages" => messages} = last_request()

    assert [
             %{"role" => "user", "content" => "First"},
             %{"role" => "assistant"},
             %{"role" => "user", "content" => "Third"}
           ] = messages

    refute inspect(messages) =~ "tool_use"
    refute inspect(messages) =~ "tool_result"
  end
end
