defmodule SwitchbackWeb.CoachLiveTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest
  import Switchback.CoachScript

  alias Switchback.Fixtures.Anthropic, as: Fixture
  alias Switchback.Learners
  alias SwitchbackWeb.CoachPage

  @moduletag :capture_log

  setup {Req.Test, :verify_on_exit!}

  setup %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    previous = Application.get_all_env(:switchback)

    Application.put_env(:switchback, :anthropic_api_key, "test-key-not-real")
    Application.put_env(:switchback, :coach_run_opts, sleep: fn _ -> :ok end)

    on_exit(fn ->
      for key <- [:anthropic_api_key, :coach_run_opts] do
        case Keyword.fetch(previous, key) do
          {:ok, value} -> Application.put_env(:switchback, key, value)
          :error -> Application.delete_env(:switchback, key)
        end
      end
    end)

    %{conn: init_test_session(conn, %{"learner_id" => learner.id}), learner: learner}
  end

  defp sent(page, text), do: "[Page: #{page} · Today: #{Switchback.Clock.today()}]\n" <> text

  defp mount_coach(conn, path \\ ~p"/profile") do
    {:ok, view, _html} = live(conn, path)
    coach = find_live_child(view, "coach-live")
    Req.Test.allow(Switchback.Coach.Anthropic, self(), coach.pid)
    coach
  end

  defp stub_json(body, status \\ 200) do
    test = self()

    Req.Test.stub(Switchback.Coach.Anthropic, fn conn ->
      send(test, :coach_request)
      conn |> Plug.Conn.put_status(status) |> Req.Test.json(body)
    end)
  end

  defp stub_hang, do: Req.Test.stub(Switchback.Coach.Anthropic, hang(self()))

  # LiveViewTest waits up to 5 s for a running async at teardown, so the request ends with the test.
  defp hang(test) do
    fn _conn ->
      send(test, {:in_flight, self()})
      ref = Process.monitor(test)

      receive do
        {:DOWN, ^ref, :process, _, _} -> exit(:shutdown)
      end
    end
  end

  defp send_message(coach, text),
    do: coach |> form("#coach-form", %{"message" => text}) |> render_submit()

  # LiveViewTest has no sticky navigation and its transport_pid/1 is the test, so the test announces the page.
  defp navigate(coach, page) do
    CoachPage.announce(self(), page)
    render(coach)
  end

  describe "mounting" do
    test "the sticky coach gets its learner from the session", %{conn: conn} do
      coach = mount_coach(conn)
      assert has_element?(coach, "#coach-switch[role=switch][aria-checked=true]")
      assert has_element?(coach, "#coach-input:not([disabled])")
    end

    test "the switch turns the coach Off for later mounts too, and On shows the same log", %{
      conn: conn,
      learner: learner
    } do
      stub_json(Fixture.text("Hello."))
      coach = mount_coach(conn)
      send_message(coach, "Hi")
      render_async(coach)

      coach |> element("#coach-switch") |> render_click()
      assert has_element?(coach, "#coach-switch[aria-checked=false]")
      assert has_element?(coach, "#coach-chat[hidden]")
      refute Learners.get_learner(learner.id).coach_on

      {:ok, gap, _html} = live(conn, ~p"/gap")
      later = find_live_child(gap, "coach-live")
      assert has_element?(later, "#coach-switch[aria-checked=false]")
      assert has_element?(later, "#coach-chat[hidden]")

      coach |> element("#coach-switch") |> render_click()
      assert has_element?(coach, "#coach-switch[aria-checked=true]")
      refute has_element?(coach, "#coach-chat[hidden]")
      assert has_element?(coach, "#coach-chat #coach-turns [data-role=coach]", "Hello.")
    end

    test "a switch that cannot save leaves the coach as it was and says so", %{
      conn: conn,
      learner: learner
    } do
      coach = mount_coach(conn)
      Switchback.Repo.delete!(learner)

      coach |> element("#coach-switch") |> render_click()
      assert has_element?(coach, "#coach-switch[aria-checked=true]")
      assert has_element?(coach, "#coach-switch[aria-describedby=coach-switch-reason]")
      assert has_element?(coach, "#coach-switch-reason")
      refute has_element?(coach, "#coach-chat[hidden]")
    end

    test "a reply from the model shows as an AI coach message", %{conn: conn} do
      stub_json(Fixture.text("Hello, Ana."))
      coach = mount_coach(conn)
      send_message(coach, "Hi")
      render_async(coach)

      assert has_element?(coach, "#coach-log [data-role=you]", "Hi")
      assert has_element?(coach, "#coach-log [data-role=coach]", "Hello, Ana.")
      assert has_element?(coach, "#coach-log [data-role=coach]", "AI coach")
    end

    test "the coach's bold shows as bold, with no Markdown markers in its text or its question's name",
         %{conn: conn} do
      script([
        Fixture.tool_use([{"offer_replies", %{"replies" => ["Yes", "No"]}}]),
        Fixture.text(
          "## Your CSS\nThat reads as **level 3, Working**. Is that **right?\n- Built a site"
        )
      ])

      coach = mount_coach(conn)
      send_message(coach, "Check my CSS")
      render_async(coach)

      assert has_element?(coach, "#coach-text strong", "level 3, Working")
      assert has_element?(coach, "#coach-text", "Is that right?")
      assert has_element?(coach, "#coach-text", "- Built a site")
      refute has_element?(coach, "#coach-text", "*")
      refute has_element?(coach, "#coach-text", "#")
      assert has_element?(coach, "#coach-replies[aria-label*='level 3, Working']")
      refute has_element?(coach, "#coach-replies[aria-label*='*']")
    end

    test "the coach's text is escaped inside and outside bold", %{conn: conn} do
      stub_json(Fixture.text("Try **<script>alert(1)</script>** or <b>this</b>."))
      coach = mount_coach(conn)
      send_message(coach, "Hi")
      render_async(coach)

      assert has_element?(coach, "#coach-text strong", "<script>alert(1)</script>")
      assert has_element?(coach, "#coach-text", "<b>this</b>")
      refute has_element?(coach, "#coach-text script")
      refute has_element?(coach, "#coach-text b")
    end

    test "tool calls show as lines with a tick before the reply", %{conn: conn} do
      Req.Test.expect(Switchback.Coach.Anthropic, fn conn ->
        Req.Test.json(conn, Fixture.tool_use([{"read_overview", %{}}]))
      end)

      Req.Test.expect(Switchback.Coach.Anthropic, fn conn ->
        Req.Test.json(conn, Fixture.text("All read."))
      end)

      coach = mount_coach(conn)
      send_message(coach, "Show me where I am")
      render_async(coach)

      assert has_element?(
               coach,
               "#coach-log ul[aria-label] li[data-line=done]",
               "Read your profile"
             )

      assert has_element?(coach, "#coach-log", "All read.")
    end

    test "a GitHub import run by the coach shows its tick line", %{conn: conn} do
      Switchback.GitHubFixtures.stub()
      import = {"import_from_github", %{"username" => Switchback.GitHubFixtures.username()}}
      script([Fixture.tool_use([import]), Fixture.text("Imported.")])

      coach = mount_coach(conn)
      Req.Test.allow(Switchback.GitHub, self(), coach.pid)
      send_message(coach, "Import my GitHub")
      render_async(coach)

      assert has_element?(coach, "li[data-line=done]", "Imported your GitHub account")
    end

    test "a move the path refuses or pushes back is a not-done line that says so, never a tick",
         %{conn: conn, learner: learner} do
      scope = Learners.Scope.for_learner(learner)

      skills =
        for name <- ["Elixir", "Phoenix", "OTP", "RabbitMQ"], into: %{} do
          skill = %Switchback.Skills.Skill{
            name: name,
            slug: String.downcase(name),
            kind: :tool,
            base_hours: 10.0
          }

          {name, Switchback.Repo.insert!(skill)}
        end

      for {dependent, prerequisite, strength} <- [
            {"Phoenix", "Elixir", :hard},
            {"RabbitMQ", "OTP", :recommended}
          ] do
        Switchback.Repo.insert!(%Switchback.Skills.Prerequisite{
          skill_id: skills[dependent].id,
          requires_id: skills[prerequisite].id,
          strength: strength
        })
      end

      rows = for {_name, s} <- skills, do: %{skill_id: s.id, target_level: 3}
      {:ok, _} = Learners.set_goal(scope, %{kind: :role, title: "Backend", skills: rows})
      {:ok, plan} = Switchback.Paths.current(scope)
      otp_at = Enum.find_index(plan.steps, &(&1.skill_id == skills["OTP"].id)) + 1

      script([
        Fixture.tool_use([
          {"reorder", %{"skill_id" => skills["Phoenix"].id, "position" => 1}},
          {"reorder", %{"skill_id" => skills["RabbitMQ"].id, "position" => otp_at}}
        ]),
        Fixture.text("Neither moved.")
      ])

      coach = mount_coach(conn)
      send_message(coach, "Move them up")
      render_async(coach)

      assert has_element?(
               coach,
               "#coach-did li[data-line=refused]:has(.hero-minus-circle)",
               "Did not move the step: that would break a hard prerequisite"
             )

      assert has_element?(
               coach,
               "#coach-did li[data-line=pushback]:has(.hero-minus-circle)",
               "Did not move the step yet: that would break the recommended order"
             )

      refute has_element?(coach, "#coach-did li[data-line=done]")
    end

    test "every tool but offer_replies has a tick line" do
      for name <- Switchback.Coach.ToolSpecs.names() -- ["offer_replies"] do
        assert SwitchbackWeb.CoachComponents.listed_tool?(name), "#{name} has no tick line"
      end
    end

    test "a question shows its replies, and a click sends that answer", %{conn: conn} do
      Req.Test.expect(Switchback.Coach.Anthropic, fn conn ->
        Req.Test.json(
          conn,
          Fixture.tool_use([{"offer_replies", %{"replies" => ["A little", "No"]}}])
        )
      end)

      Req.Test.expect(Switchback.Coach.Anthropic, fn conn ->
        Req.Test.json(conn, Fixture.text("Do you use Kubernetes at work?"))
      end)

      coach = mount_coach(conn)
      send_message(coach, "Hi")
      render_async(coach)

      assert has_element?(coach, "#coach-replies[role=group] button", "A little")
      test = self()

      Req.Test.expect(Switchback.Coach.Anthropic, fn conn ->
        {:ok, raw, conn} = Plug.Conn.read_body(conn)
        send(test, {:body, Jason.decode!(raw)})
        Req.Test.json(conn, Fixture.text("Noted."))
      end)

      coach |> element("#coach-replies button", "A little") |> render_click()
      render_async(coach)

      assert_receive {:body, %{"messages" => messages}}
      assert List.last(messages)["content"] == sent("Skill profile", "A little")
      assert has_element?(coach, "[id^=coach-answered]", "A little")
      refute has_element?(coach, "[id^=coach-replies]")
    end

    test "a years question shows one reply per rubric line with its level, and sends the reply alone",
         %{conn: conn} do
      invented = ["Under 1 year", "1-2 years", "2-4 years", "4+ years"]

      script([
        Fixture.tool_use([{"offer_replies", %{"kind" => "years", "replies" => invented}}]),
        Fixture.text("How many years have you used Elixir?"),
        Fixture.text("Noted.")
      ])

      coach = mount_coach(conn)
      send_message(coach, "Check my Elixir level")
      render_async(coach)

      assert has_element?(coach, "#coach-reply-0", "1 · Novice")
      assert has_element?(coach, "#coach-reply-2", "2-4 years, shipped real work")
      assert has_element?(coach, "#coach-reply-2", "3 · Working")
      assert has_element?(coach, "#coach-reply-4", "5 · Expert")
      refute has_element?(coach, "#coach-reply-5")
      refute has_element?(coach, "#coach-replies button", "4+ years")

      coach |> element("#coach-reply-2") |> render_click()
      render_async(coach)

      assert %{"messages" => messages} = last_request()

      assert List.last(messages)["content"] ==
               sent("Skill profile", "2-4 years, shipped real work")
    end

    test "a reply offered by an older turn is gone and cannot be sent", %{conn: conn} do
      Req.Test.expect(Switchback.Coach.Anthropic, fn conn ->
        Req.Test.json(conn, Fixture.tool_use([{"offer_replies", %{"replies" => ["A little"]}}]))
      end)

      Req.Test.expect(Switchback.Coach.Anthropic, fn conn ->
        Req.Test.json(conn, Fixture.text("Do you use Kubernetes?"))
      end)

      coach = mount_coach(conn)
      send_message(coach, "Hi")
      render_async(coach)
      assert has_element?(coach, "#coach-replies button", "A little")

      stub_json(Fixture.text("Fine."))
      send_message(coach, "Something else")
      render_async(coach)

      refute has_element?(coach, "[id^=coach-replies]")
      refute has_element?(coach, "[id^=coach-reply-]")

      render_click(coach, "reply", %{"text" => "A little", "turn" => "t1"})
      render_async(coach)
      refute has_element?(coach, "[data-role=you]", "A little")
      refute has_element?(coach, "[id^=coach-answered]")
    end
  end

  describe "without a learner" do
    test "the message box is disabled and says why instead of swallowing Send" do
      {:ok, coach, _html} =
        live_isolated(Phoenix.ConnTest.build_conn(), SwitchbackWeb.CoachLive, session: %{})

      assert has_element?(coach, "#coach-input[disabled][placeholder*='Start a profile']")
    end
  end

  describe "the run" do
    test "while a run goes the message box waits and Stop shows", %{conn: conn} do
      stub_hang()
      coach = mount_coach(conn)
      send_message(coach, "Make it 30 minutes a day.")
      assert_receive {:in_flight, _}

      assert has_element?(coach, "#coach-status", "Working")
      assert has_element?(coach, "#coach-input[disabled][aria-describedby=coach-hint]")
      assert has_element?(coach, "#coach-hint", "One run at a time.")
      assert has_element?(coach, "#coach-stop", "Stop")
      refute has_element?(coach, "#coach-send")
    end

    test "a second message is ignored while a run goes", %{conn: conn} do
      stub_hang()
      coach = mount_coach(conn)
      send_message(coach, "First")
      assert_receive {:in_flight, _}

      render_submit(coach, "send", %{"message" => "Second"})
      refute has_element?(coach, "#coach-log", "Second")
    end

    test "failure row 12: Stop cancels and nothing half-finished is kept", %{conn: conn} do
      stub_hang()
      coach = mount_coach(conn)
      send_message(coach, "Make it 30 minutes a day.")
      assert_receive {:in_flight, task}
      ref = Process.monitor(task)

      coach |> element("#coach-stop") |> render_click()
      assert_receive {:DOWN, ^ref, :process, ^task, _}

      assert has_element?(coach, "#coach-notice", "Stopped.")
      refute has_element?(coach, "#coach-status")
      assert has_element?(coach, "#coach-input:not([disabled])")
      refute has_element?(coach, "#coach-notice-action")

      test = self()

      Req.Test.stub(Switchback.Coach.Anthropic, fn conn ->
        {:ok, raw, conn} = Plug.Conn.read_body(conn)
        send(test, {:body, Jason.decode!(raw)})
        Req.Test.json(conn, Fixture.text("Ok."))
      end)

      send_message(coach, "Again")
      render_async(coach)
      assert_receive {:body, %{"messages" => [only]}}
      assert only["content"] == sent("Skill profile", "Again")
    end

    test "turning the coach Off stops a run, Try again starts nothing while Off, and On shows the stop",
         %{conn: conn} do
      stub_hang()
      coach = mount_coach(conn)
      send_message(coach, "Make it 30 minutes a day.")
      assert_receive {:in_flight, task}
      ref = Process.monitor(task)

      coach |> element("#coach-switch") |> render_click()
      assert_receive {:DOWN, ^ref, :process, ^task, _}
      assert has_element?(coach, "#coach-switch[aria-checked=false]")

      render_hook(coach, "retry", %{})
      refute_receive {:in_flight, _}, 100

      coach |> element("#coach-switch") |> render_click()
      assert has_element?(coach, "#coach-chat #coach-notice", "Stopped.")
      refute has_element?(coach, "#coach-status")
    end

    test "while Off, hand-built send, starter and reply events start no run", %{conn: conn} do
      script([
        Fixture.tool_use([{"offer_replies", %{"replies" => ["A little"]}}]),
        Fixture.text("Do you use Kubernetes?")
      ])

      coach = mount_coach(conn)
      send_message(coach, "Hi")
      render_async(coach)
      assert has_element?(coach, "#coach-replies button", "A little")
      navigate(coach, :gap)
      _ = drain_requests()

      coach |> element("#coach-switch") |> render_click()
      render_hook(coach, "send", %{"message" => "Typed anyway"})
      render_hook(coach, "starter", %{"text" => hd(CoachPage.starters(:gap))})
      render_hook(coach, "reply", %{"text" => "A little", "turn" => "t1"})
      render_async(coach)

      refute_received {:request, _}
      refute has_element?(coach, "[data-role=you]", "Typed anyway")
      refute has_element?(coach, "[id^=coach-answered]")
    end

    test "stale progress messages are ignored", %{conn: conn} do
      stub_hang()
      coach = mount_coach(conn)
      send_message(coach, "Go")
      assert_receive {:in_flight, _}

      before = render(coach)
      send(coach.pid, {:coach_progress, make_ref(), {:tool, "reorder", :ok}})
      send(coach.pid, {:coach_progress, make_ref(), {:retrying, nil, 2, 0}})
      assert render(coach) == before
      refute has_element?(coach, "li[data-line=done]")
    end

    test "failure row 4: a busy API shows the retry notice with Stop", %{conn: conn} do
      test = self()

      Req.Test.expect(Switchback.Coach.Anthropic, fn conn ->
        conn
        |> Plug.Conn.put_status(429)
        |> Req.Test.json(Fixture.error("rate_limit_error", "busy"))
      end)

      Req.Test.expect(Switchback.Coach.Anthropic, hang(test))

      coach = mount_coach(conn)
      send_message(coach, "Go")
      assert_receive {:in_flight, _}

      assert has_element?(coach, "#coach-status", "Retrying")
      assert has_element?(coach, "#coach-notice", "Retrying (1 of 3)")
      assert has_element?(coach, "#coach-notice", "The API is busy. Nothing has changed yet.")
      assert has_element?(coach, "#coach-notice-action", "Stop")
    end
  end

  describe "failures" do
    test "failure row 1: no key", %{conn: conn, learner: learner} do
      Application.put_env(:switchback, :anthropic_api_key, nil)
      coach = mount_coach(conn)

      assert has_element?(
               coach,
               "#coach-switch[aria-checked=false][aria-disabled=true]:not([disabled])"
             )

      assert has_element?(coach, "#coach-switch[aria-describedby=coach-switch-reason]")
      assert has_element?(coach, "#coach-switch-reason")

      render_hook(coach, "switch", %{})
      assert has_element?(coach, "#coach-switch[aria-checked=false]")
      assert has_element?(coach, "#coach-chat[hidden]")
      assert Learners.get_learner(learner.id).coach_on

      assert has_element?(
               coach,
               "#coach-off",
               "ANTHROPIC_API_KEY is not set."
             )

      refute has_element?(coach, "#coach-empty")

      assert has_element?(coach, "#coach-input[disabled][aria-describedby=coach-off]")
      refute has_element?(coach, "#coach-notice-action")
    end

    test "failure row 2: key rejected, then Try again", %{conn: conn} do
      stub_json(Fixture.error("authentication_error", "invalid x-api-key"), 401)
      coach = mount_coach(conn)
      send_message(coach, "Make it 30 minutes a day.")
      render_async(coach)

      assert has_element?(coach, "#coach-status", "Key rejected")
      assert has_element?(coach, "#coach-notice", "The API key was rejected.")
      assert has_element?(coach, "#coach-notice", "The coach stays off until you try again.")
      assert has_element?(coach, "#coach-input[disabled]")

      stub_json(Fixture.text("Fine now."))
      coach |> element("#coach-notice-action", "Try again") |> render_click()
      render_async(coach)

      refute has_element?(coach, "#coach-status")
      refute has_element?(coach, "#coach-notice")
      assert has_element?(coach, "#coach-log", "Fine now.")
      assert has_element?(coach, "#coach-log [data-role=you]", "Make it 30 minutes a day.")
    end

    test "failure row 3: a refused request names the problem and keeps the box open", %{
      conn: conn
    } do
      stub_json(Fixture.error("not_found_error", "model: nope"), 404)
      coach = mount_coach(conn)
      send_message(coach, "Hi")
      render_async(coach)

      assert has_element?(
               coach,
               "#coach-notice",
               "The request was refused: unknown model in COACH_MODEL."
             )

      assert has_element?(coach, "#coach-input:not([disabled])")
      refute has_element?(coach, "#coach-status")
    end

    test "failure row 3: a 400 names the API's own reason, cut short", %{conn: conn} do
      reason = "messages.0.content: " <> String.duplicate("x", 180) <> " and the rest of it"
      stub_json(Fixture.error("invalid_request_error", reason), 400)
      coach = mount_coach(conn)
      send_message(coach, "Hi")
      render_async(coach)

      shown = "The request was refused: " <> String.slice(reason, 0, 200) <> "."
      assert has_element?(coach, "#coach-notice", shown)
      refute has_element?(coach, "#coach-notice", "the rest of it")
    end

    test "failure row 4: the spend limit stops at once and says so", %{conn: conn} do
      stub_json(Fixture.spend_limit(), 429)
      coach = mount_coach(conn)
      send_message(coach, "Hi")
      render_async(coach)

      assert_received :coach_request
      refute_received :coach_request
      assert has_element?(coach, "#coach-notice", "The spend limit was reached.")
      refute has_element?(coach, "#coach-notice", "tries")
      refute has_element?(coach, "#coach-notice-action")
      refute has_element?(coach, "#coach-status")
    end

    test "failure row 5: a server error after 3 tries offers Try again", %{conn: conn} do
      stub_json(Fixture.error("api_error", "oops"), 500)
      coach = mount_coach(conn)
      send_message(coach, "Hi")
      render_async(coach)

      assert has_element?(coach, "#coach-notice", "The API did not answer after 3 tries.")
      assert has_element?(coach, "#coach-notice-action", "Try again")
      refute has_element?(coach, "#coach-status")
    end

    test "a failed turn that is no longer the newest keeps its notice but loses Try again", %{
      conn: conn
    } do
      stub_json(Fixture.error("api_error", "oops"), 500)
      coach = mount_coach(conn)
      send_message(coach, "First")
      render_async(coach)
      assert has_element?(coach, "#coach-notice-action", "Try again")

      stub_json(Fixture.text("Fine."))
      send_message(coach, "Second")
      render_async(coach)

      assert has_element?(coach, "#coach-log [id^=coach-notice-]", "did not answer after 3 tries")
      refute has_element?(coach, "#coach-log [id^=coach-notice-][id$=-action]")
    end

    test "failure row 6: a timeout after its one retry offers Try again", %{conn: conn} do
      test = self()

      Req.Test.stub(Switchback.Coach.Anthropic, fn conn ->
        send(test, :coach_request)
        Req.Test.transport_error(conn, :timeout)
      end)

      coach = mount_coach(conn)
      send_message(coach, "Hi")
      render_async(coach)

      assert_received :coach_request
      assert_received :coach_request
      refute_received :coach_request
      assert has_element?(coach, "#coach-notice", "Timed out after one retry.")
      assert has_element?(coach, "#coach-notice-action", "Try again")
      assert has_element?(coach, "#coach-input:not([disabled])")
    end

    test "failure row 7: an unreadable reply", %{conn: conn} do
      stub_json(%{"content" => "nope", "stop_reason" => "end_turn"})
      coach = mount_coach(conn)
      send_message(coach, "Hi")
      render_async(coach)

      assert has_element?(
               coach,
               "#coach-notice",
               "The coach's reply could not be read, so nothing was run."
             )

      assert has_element?(coach, "#coach-notice-action", "Try again")
    end

    test "failure row 8: a refusal has no action", %{conn: conn} do
      stub_json(Fixture.refusal([{"read_overview", %{}}]))
      coach = mount_coach(conn)
      send_message(coach, "Hi")
      render_async(coach)

      assert has_element?(
               coach,
               "#coach-notice",
               "The coach could not finish that request. Nothing was run from it."
             )

      refute has_element?(coach, "#coach-notice-action")
    end

    test "failure row 8: a refusal after a tool ran does not say nothing was run", %{conn: conn} do
      Req.Test.expect(Switchback.Coach.Anthropic, fn conn ->
        Req.Test.json(conn, Fixture.tool_use([{"read_overview", %{}}]))
      end)

      Req.Test.expect(Switchback.Coach.Anthropic, fn conn ->
        Req.Test.json(conn, Fixture.refusal([]))
      end)

      coach = mount_coach(conn)
      send_message(coach, "Hi")
      render_async(coach)

      assert has_element?(coach, "li[data-line=done]", "Read your profile")
      assert has_element?(coach, "#coach-notice", "could not finish that request")
      refute has_element?(coach, "#coach-notice", "Nothing was run")
    end

    test "failure row 10: the step cap lists what was done", %{conn: conn} do
      stub_json(Fixture.tool_use([{"read_overview", %{}}]))
      coach = mount_coach(conn)
      send_message(coach, "Hi")
      render_async(coach)

      assert has_element?(coach, "#coach-notice", "Stopped: this took too long.")
      assert has_element?(coach, "li[data-line=done]", "Read your profile")
      refute has_element?(coach, "#coach-notice-action")
    end

    test "failure row 11: a crashed task says so and the panel survives", %{conn: conn} do
      Req.Test.stub(Switchback.Coach.Anthropic, fn _conn -> raise "boom" end)
      coach = mount_coach(conn)
      send_message(coach, "Hi")
      render_async(coach)

      assert has_element?(
               coach,
               "#coach-notice",
               "Coach stopped unexpectedly. Your data is safe."
             )

      assert has_element?(coach, "#coach-notice-action", "Try again")
      refute has_element?(coach, "#coach-status")
      assert has_element?(coach, "#coach-input:not([disabled])")
    end
  end

  describe "the page" do
    test "a fresh load opens with the page's starters and its own empty line", %{conn: conn} do
      coach = mount_coach(conn, ~p"/gap")

      assert has_element?(coach, "#coach-empty[data-page=gap]")
      assert CoachPage.empty(:gap) != CoachPage.empty(:profile)

      for {text, n} <- Enum.with_index(CoachPage.starters(:gap)) do
        assert has_element?(coach, "#coach-empty button#coach-starter-#{n}", text)
      end

      refute has_element?(coach, "#coach-empty", CoachPage.empty(:profile))
      refute has_element?(coach, "#coach-page-divider")
    end

    test "the profile page keeps the CV line", %{conn: conn} do
      coach = mount_coach(conn, ~p"/profile")

      assert has_element?(coach, "#coach-empty[data-page=profile]", CoachPage.empty(:profile))
      assert has_element?(coach, "#coach-empty #coach-starter-0")
    end

    test "an opening starter is sent with the page line", %{conn: conn} do
      stub_json(Fixture.text("Sure."))
      coach = mount_coach(conn, ~p"/gap")
      [starter | _] = CoachPage.starters(:gap)

      coach |> element("#coach-starter-0") |> render_click()

      assert has_element?(coach, "#coach-turn [data-role=you]", starter)
      refute has_element?(coach, "#coach-starter-0")
    end

    test "with the coach off a fresh load shows no starters", %{conn: conn} do
      Application.put_env(:switchback, :anthropic_api_key, nil)
      coach = mount_coach(conn, ~p"/gap")

      refute has_element?(coach, "#coach-empty")
      refute has_element?(coach, "[id^=coach-starter]")
    end

    test "moving to another page puts its name and starters under the last turn", %{conn: conn} do
      stub_json(Fixture.text("Hello."))
      coach = mount_coach(conn)
      send_message(coach, "Hi")
      render_async(coach)

      navigate(coach, :gap)

      assert has_element?(coach, "#coach-turns ~ #coach-page-divider", "Now on Gap analysis")
      assert has_element?(coach, "#coach-turns #coach-turn [data-role=coach]", "Hello.")

      for {text, n} <- Enum.with_index(CoachPage.starters(:gap)) do
        assert has_element?(coach, "#coach-page-divider button#coach-starter-#{n}", text)
      end
    end

    test "each message carries its page and the app's date in a line the panel does not show; earlier ones stay as sent",
         %{conn: conn} do
      Switchback.DemoClock.restore_on_exit()
      Application.put_env(:switchback, :clock_offset_days, 3)
      today = Date.to_iso8601(Date.add(Date.utc_today(), 3))

      coach = mount_coach(conn)
      script([Fixture.text("Hello."), Fixture.text("Because.")])

      send_message(coach, "Hi")
      render_async(coach)
      first = last_request()
      hi = "[Page: Skill profile · Today: #{today}]\nHi"
      assert [%{"role" => "user", "content" => ^hi}] = first["messages"]
      refute first["system"] =~ today

      navigate(coach, :gap)
      send_message(coach, "Why this order?")
      render_async(coach)
      second = last_request()

      why = "[Page: Gap analysis · Today: #{today}]\nWhy this order?"

      assert [
               %{"role" => "user", "content" => ^hi},
               %{"role" => "assistant"},
               %{"role" => "user", "content" => ^why}
             ] = second["messages"]

      assert {second["system"], second["tools"]} == {first["system"], first["tools"]}
      assert has_element?(coach, "#coach-turn [data-role=you]", "Why this order?")
      refute has_element?(coach, "#coach-log [data-role=you]", "[Page:")
    end

    test "a starter is sent like a typed message, with the page line", %{conn: conn} do
      coach = mount_coach(conn)
      script([Fixture.text("Start with Docker.")])
      navigate(coach, :gap)
      [starter | _] = CoachPage.starters(:gap)

      coach |> element("#coach-starter-0") |> render_click()
      render_async(coach)

      assert %{"messages" => [%{"content" => content}]} = last_request()
      assert content == sent("Gap analysis", starter)
      assert has_element?(coach, "#coach-turn [data-role=you]", starter)
      refute has_element?(coach, "#coach-starter-0")
    end

    test "a Progress starter's run reads the sessions, hours and finish date it asks about", %{
      conn: conn,
      learner: learner
    } do
      scope = Switchback.Learners.Scope.for_learner(learner)

      elixir =
        Switchback.Repo.insert!(%Switchback.Skills.Skill{
          name: "Elixir",
          slug: "elixir",
          kind: :language,
          base_hours: 10.0
        })

      rows = [%{skill_id: elixir.id, target_level: 3}]
      {:ok, _} = Learners.set_goal(scope, %{kind: :project, title: "Ship", skills: rows})
      {:ok, _} = Switchback.Paths.record_minutes(scope, elixir.id, 40, Switchback.Clock.today())

      script([Fixture.tool_use([{"read_overview", %{}}]), Fixture.text("Two of twelve done.")])
      coach = mount_coach(conn)
      navigate(coach, :progress)
      coach |> element("#coach-starter-0") |> render_click()
      render_async(coach)

      assert [_first, %{"messages" => messages}] = drain_requests()

      assert %{"content" => [%{"type" => "tool_result", "content" => json}]} = List.last(messages)
      assert %{"path" => [step], "schedule" => schedule} = Jason.decode!(json)
      assert %{"hours_left" => 3, "sessions_done" => 2, "sessions_planned" => 12} = step
      assert %{"open_sessions_done" => 2, "hours_left" => 3, "finish_date" => finish} = schedule
      assert {:ok, _} = Date.from_iso8601(finish)
    end

    test "a starter event whose text is not in the divider's list sends nothing", %{conn: conn} do
      script([Fixture.text("Should not be asked.")])
      coach = mount_coach(conn)
      navigate(coach, :gap)

      render_hook(coach, "starter", %{"text" => hd(CoachPage.starters(:gap))})
      render_async(coach)
      assert_receive {:request, _}
      assert has_element?(coach, "#coach-log [data-role=you]")

      navigate(coach, :progress)
      render_hook(coach, "starter", %{"text" => hd(CoachPage.starters(:gap))})
      render_hook(coach, "starter", %{"text" => "Delete my profile"})
      render_async(coach)

      refute_receive {:request, _}, 100
      assert has_element?(coach, "#coach-page-divider")
      refute has_element?(coach, "#coach-log [data-role=you]", "Delete my profile")
    end

    test "a starter clicked again after its turn, with no new page, sends nothing and keeps the coach up",
         %{conn: conn} do
      script([Fixture.text("Here is your gap.")])
      coach = mount_coach(conn)
      navigate(coach, :gap)
      starter = hd(CoachPage.starters(:gap))

      render_hook(coach, "starter", %{"text" => starter})
      render_async(coach)
      assert_receive {:request, _}
      refute has_element?(coach, "#coach-page-divider")

      render_hook(coach, "starter", %{"text" => starter})
      render_async(coach)

      refute_receive {:request, _}, 100
      assert has_element?(coach, "#coach-log [data-role=you]", starter)
    end

    test "with the coach off the page change shows no divider at all", %{conn: conn} do
      Application.put_env(:switchback, :anthropic_api_key, nil)
      coach = mount_coach(conn)

      navigate(coach, :gap)

      refute has_element?(coach, "#coach-page-divider")
      refute has_element?(coach, "[data-role=page]")
    end

    test "moving page while a run goes leaves it running, and its reply lands above the page name",
         %{conn: conn} do
      test = self()

      Req.Test.stub(Switchback.Coach.Anthropic, fn conn ->
        send(test, {:in_flight, self()})
        ref = Process.monitor(test)

        receive do
          :release -> Req.Test.json(conn, Fixture.text("Done."))
          {:DOWN, ^ref, :process, _, _} -> exit(:shutdown)
        end
      end)

      coach = mount_coach(conn)
      send_message(coach, "Make it 30 minutes a day.")
      assert_receive {:in_flight, task}

      navigate(coach, :path)
      assert has_element?(coach, "#coach-status", "Working")

      send(task, :release)
      render_async(coach)

      assert has_element?(coach, "#coach-turns #coach-turn [data-role=coach]", "Done.")
      assert has_element?(coach, "#coach-turns ~ #coach-page-divider", "Now on Learning path")
      refute has_element?(coach, "#coach-status")
    end

    test "a page announces itself only on its own tab's transport, where its coach listens", %{
      conn: conn
    } do
      other_tab = spawn(fn -> :ok end)
      CoachPage.subscribe(other_tab)
      {:ok, tab, _html} = live(conn, ~p"/profile")

      render_patch(tab, ~p"/profile?again=1")
      refute_received {:coach_page, _}

      CoachPage.subscribe(self())
      render_patch(tab, ~p"/profile?again=2")
      assert_received {:coach_page, :profile}
    end
  end

  describe "history" do
    test "failure row 12: a turn cut off after a tool call never reaches later requests", %{
      conn: conn
    } do
      coach = mount_coach(conn)
      script([Fixture.text("Hello."), Fixture.tool_use([{"read_overview", %{}}])])

      send_message(coach, "First")
      render_async(coach)
      send_message(coach, "Second")
      render_async(coach)

      assert has_element?(coach, "li[data-line=done]", "Read your profile")
      assert has_element?(coach, "#coach-notice", "The API did not answer")
      _ = last_request()

      script([Fixture.text("Fine.")])
      send_message(coach, "Third")
      render_async(coach)

      assert %{"messages" => messages} = last_request()

      {first, third} = {sent("Skill profile", "First"), sent("Skill profile", "Third")}

      assert [
               %{"role" => "user", "content" => ^first},
               %{"role" => "assistant"},
               %{"role" => "user", "content" => ^third}
             ] = messages

      refute inspect(messages) =~ "tool_use"
      refute inspect(messages) =~ "tool_result"
    end
  end

  describe "levels check" do
    setup %{learner: learner} do
      scope = Switchback.Learners.Scope.for_learner(learner)

      elixir =
        Switchback.Repo.insert!(%Switchback.Skills.Skill{
          name: "Elixir",
          slug: "elixir",
          kind: :language,
          base_hours: 10.0
        })

      {:ok, _} =
        Learners.record_profile_skill(scope, %{
          skill_id: elixir.id,
          level: 2,
          source: :github,
          evidence: "6 repos use it"
        })

      %{scope: scope, elixir: elixir}
    end

    defp check_levels(conn) do
      {:ok, view, _html} = live(conn, ~p"/profile")
      coach = find_live_child(view, "coach-live")
      Req.Test.allow(Switchback.Coach.Anthropic, self(), coach.pid)
      view |> element("#check-levels") |> render_click()
      render_async(coach)
      {view, coach}
    end

    test "the button starts the coach on the fixed starter, and the row is confirmed only by a set after the person's reply",
         %{conn: conn, scope: scope, elixir: elixir} do
      set = %{
        "action" => "set",
        "skill_id" => elixir.id,
        "level" => 4,
        "years" => 5,
        "evidence" => "Five years, owns the billing service",
        "basis" => "answer"
      }

      script([
        Fixture.text("Is level 2 right? How many years, and what did you build?"),
        Fixture.tool_use([{"update_profile", set}]),
        Fixture.text("Set to Strong.")
      ])

      {view, coach} = check_levels(conn)

      assert [%{"messages" => [%{"role" => "user", "content" => first}]}] = drain_requests()
      assert first =~ "Elixir (skill_id #{elixir.id}): estimate level 2, Beginner"
      assert first =~ "Evidence: 6 repos use it"
      assert first =~ "only after I confirm"
      assert has_element?(coach, "#coach-log [data-role=you]", "Check my levels with the coach")
      assert [%{level: 2, confirmed: false}] = Learners.list_profile(scope)

      send_message(coach, "Five years, I own the billing service")
      render_async(coach)

      assert [
               %{"messages" => [_starter, _question, %{"role" => "user", "content" => reply} | _]}
               | _
             ] =
               drain_requests()

      assert reply =~ "Five years, I own the billing service"
      assert [%{level: 4, source: :answer, confirmed: true}] = Learners.list_profile(scope)
      refute has_element?(view, "[data-inferred]")
      refute has_element?(view, "#check-levels")
    end

    test "a set with basis answer on the starter's own run, before any reply, stays an estimate",
         %{conn: conn, scope: scope, elixir: elixir} do
      set = %{
        "action" => "set",
        "skill_id" => elixir.id,
        "level" => 5,
        "years" => nil,
        "evidence" => nil,
        "basis" => "answer"
      }

      script([Fixture.tool_use([{"update_profile", set}]), Fixture.text("Set.")])
      {view, _coach} = check_levels(conn)

      assert [%{level: 5, source: :coach, confirmed: false}] = Learners.list_profile(scope)
      assert has_element?(view, "[data-inferred]")
    end

    test "a reply button click counts as the person's reply, so a following set confirms",
         %{conn: conn, scope: scope, elixir: elixir} do
      set = %{
        "action" => "set",
        "skill_id" => elixir.id,
        "level" => 3,
        "years" => nil,
        "evidence" => nil,
        "basis" => "answer"
      }

      script([
        Fixture.tool_use([{"offer_replies", %{"replies" => ["About right"]}}]),
        Fixture.text("Is level 2 right?"),
        Fixture.tool_use([{"update_profile", set}]),
        Fixture.text("Set.")
      ])

      {_view, coach} = check_levels(conn)
      assert has_element?(coach, "#coach-replies button", "About right")
      coach |> element("#coach-replies button", "About right") |> render_click()
      render_async(coach)

      assert [%{level: 3, source: :answer, confirmed: true}] = Learners.list_profile(scope)
    end

    test "with the coach switched Off, the button turns it On and starts the check", %{
      conn: conn,
      learner: learner
    } do
      script([Fixture.text("Is level 2 right?")])
      {:ok, view, _html} = live(conn, ~p"/profile")
      coach = find_live_child(view, "coach-live")
      Req.Test.allow(Switchback.Coach.Anthropic, self(), coach.pid)
      coach |> element("#coach-switch") |> render_click()

      view |> element("#check-levels") |> render_click()
      render_async(coach)

      assert has_element?(coach, "#coach-switch[aria-checked=true]")
      refute has_element?(coach, "#coach-chat[hidden]")
      assert [%{"messages" => [_starter]}] = drain_requests()
      assert Learners.get_learner(learner.id).coach_on
    end

    test "the button says so in the panel when the coach is busy", %{conn: conn} do
      stub_hang()
      {:ok, view, _html} = live(conn, ~p"/profile")
      coach = find_live_child(view, "coach-live")
      Req.Test.allow(Switchback.Coach.Anthropic, self(), coach.pid)
      send_message(coach, "Hi")
      assert_receive {:in_flight, _}

      view |> element("#check-levels") |> render_click()

      assert has_element?(coach, "#coach-levels-note")
      refute has_element?(coach, "#coach-log [data-role=you]", "Check my levels")
    end

    test "a stale button says so in the panel once the last estimate was confirmed elsewhere", %{
      conn: conn,
      scope: scope,
      elixir: elixir
    } do
      {:ok, view, _html} = live(conn, ~p"/profile")
      coach = find_live_child(view, "coach-live")
      {:ok, _} = Learners.confirm_profile_skill(scope, elixir.id)

      view |> element("#check-levels") |> render_click()

      assert has_element?(coach, "#coach-levels-note")
      refute_receive {:request, _}, 50
    end

    test "an estimate the coach does not confirm stays an estimate", %{
      conn: conn,
      scope: scope
    } do
      script([Fixture.text("Is level 2 right? How many years have you used it?")])
      {view, coach} = check_levels(conn)

      assert has_element?(coach, "#coach-log [data-role=coach]", "How many years")
      assert [%{level: 2, source: :github, confirmed: false}] = Learners.list_profile(scope)
      assert has_element?(view, "[data-inferred]")
      assert has_element?(view, "#check-levels")
    end

    test "the system prompt is the same on the levels check as on any message", %{conn: conn} do
      script([Fixture.text("Fine.")])
      check_levels(conn)

      assert [%{"system" => system}] = drain_requests()
      assert system == Switchback.Coach.Prompt.system()
    end
  end

  describe "skip check" do
    setup %{learner: learner} do
      scope = Switchback.Learners.Scope.for_learner(learner)

      ruby =
        Switchback.Repo.insert!(%Switchback.Skills.Skill{
          name: "Ruby",
          slug: "ruby",
          kind: :language,
          base_hours: 10.0
        })

      rust =
        Switchback.Repo.insert!(%Switchback.Skills.Skill{
          name: "Rust",
          slug: "rust",
          kind: :language,
          base_hours: 20.0
        })

      Switchback.Repo.insert!(%Switchback.Skills.Transfer{
        from_id: ruby.id,
        to_id: rust.id,
        percent: 30
      })

      {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: ruby.id, level: 3})
      %{scope: scope, rust: rust}
    end

    defp set_goal(scope, skill) do
      {:ok, _} =
        Learners.set_goal(scope, %{
          kind: :project,
          title: "Ship",
          skills: [%{skill_id: skill.id, target_level: 3}]
        })
    end

    defp request_skip_check(conn) do
      coach = mount_coach(conn)
      Switchback.Coach.SkipCheck.request(self())
      render_async(coach)
      coach
    end

    defp show_code_script(rust, code) do
      input = %{
        "skill_id" => rust.id,
        "language" => "Elixir",
        "code" => code,
        "caption" => "What does this do?"
      }

      script([Fixture.tool_use([{"show_code", input}]), Fixture.text("What does it do?")])
    end

    test "a request begins the run with the starter and the learner-facing label",
         %{conn: conn, scope: scope, rust: rust} do
      set_goal(scope, rust)
      script([Fixture.text("Let us start.")])
      coach = request_skip_check(conn)

      assert [%{"messages" => [%{"role" => "user", "content" => first}]}] = drain_requests()
      assert first =~ "Rust (skill_id #{rust.id})"
      assert first =~ "record_skip_check"
      assert has_element?(coach, "#coach-log [data-role=you]", "Check what I can skip")
    end

    test "with nothing to check the panel says so and the API gets no request",
         %{conn: conn} do
      stub_json(%{})
      coach = mount_coach(conn)
      Switchback.Coach.SkipCheck.request(self())

      assert render(coach) =~ "No step with a skip credit"
      assert has_element?(coach, "#coach-levels-note")
      refute has_element?(coach, "#coach-log [data-role=you]")
      refute_receive :coach_request, 50
    end

    test "shown code is drawn escaped in a card and offers I don't know as a reply",
         %{conn: conn, scope: scope, rust: rust} do
      set_goal(scope, rust)
      show_code_script(rust, "# <script>alert(1)</script>\nEnum.map([1], & &1)")
      coach = request_skip_check(conn)

      assert has_element?(coach, "#coach-code-0-label", "Elixir · parsed")
      assert has_element?(coach, "#coach-code-0-caption", "What does this do?")
      assert has_element?(coach, "#coach-code-0-code", "<script>alert(1)</script>")
      refute has_element?(coach, "#coach-code-0 script")
      assert has_element?(coach, "#coach-replies button", "I don't know")
    end

    test "a years question in a run that showed code offers the five rubric replies, without I don't know",
         %{conn: conn, scope: scope, rust: rust} do
      set_goal(scope, rust)

      code = %{
        "skill_id" => rust.id,
        "language" => "Elixir",
        "code" => "Enum.map([1], & &1)",
        "caption" => "What does this do?"
      }

      script([
        Fixture.tool_use([{"show_code", code}]),
        Fixture.tool_use([{"offer_replies", %{"kind" => "years"}}]),
        Fixture.text("Before that, how many years have you used Rust?")
      ])

      coach = request_skip_check(conn)

      assert has_element?(coach, "#coach-code-0")
      assert has_element?(coach, "#coach-reply-4", "5 · Expert")
      refute has_element?(coach, "#coach-reply-5")
    end

    test "clicking I don't know records not shown, even when the model says shown", %{
      conn: conn,
      scope: scope,
      rust: rust
    } do
      set_goal(scope, rust)
      show_code_script(rust, "Enum.map([1], & &1)")
      coach = request_skip_check(conn)
      drain_requests()

      record = %{
        "skill_id" => rust.id,
        "verdict" => "shown",
        "question" => "What does it do?",
        "answer_quote" => "I don't know",
        "reason" => "Gave up."
      }

      script([Fixture.tool_use([{"record_skip_check", record}]), Fixture.text("Recorded.")])
      coach |> element("#coach-replies button", "I don't know") |> render_click()
      render_async(coach)

      assert [%{verdict: :not_shown}] = Learners.list_skip_checks(scope)
      assert has_element?(coach, "li[data-line=done]", "Recorded a skip check")
      refute has_element?(coach, "#coach-replies")
    end

    test "failure row 15: a quote found only in the page line is refused and records nothing", %{
      conn: conn,
      scope: scope,
      rust: rust
    } do
      set_goal(scope, rust)
      show_code_script(rust, "Enum.map([1], & &1)")
      coach = request_skip_check(conn)
      drain_requests()

      record = %{
        "skill_id" => rust.id,
        "verdict" => "shown",
        "question" => "What does it do?",
        "answer_quote" => "Page: Skill profile",
        "reason" => "Named it."
      }

      script([Fixture.tool_use([{"record_skip_check", record}]), Fixture.text("Noted.")])
      send_message(coach, "It maps over the list")
      render_async(coach)

      assert [%{"messages" => messages} | _] = drain_requests()
      assert List.last(messages)["content"] == sent("Skill profile", "It maps over the list")
      assert Learners.list_skip_checks(scope) == []
      assert has_element?(coach, "li[data-line=failed]", "Not done: record a skip check")
    end

    test "a skip check whose request times out records nothing and offers Try again",
         %{conn: conn, scope: scope, rust: rust} do
      set_goal(scope, rust)

      Req.Test.stub(Switchback.Coach.Anthropic, fn conn ->
        Req.Test.transport_error(conn, :timeout)
      end)

      coach = request_skip_check(conn)

      assert has_element?(coach, "#coach-notice", "Timed out after one retry.")
      assert has_element?(coach, "#coach-notice-action", "Try again")
      assert Learners.list_skip_checks(scope) == []
    end

    test "a busy API during a skip check shows the retry notice and records nothing",
         %{conn: conn, scope: scope, rust: rust} do
      set_goal(scope, rust)

      Req.Test.expect(Switchback.Coach.Anthropic, fn conn ->
        conn
        |> Plug.Conn.put_status(429)
        |> Req.Test.json(Fixture.error("rate_limit_error", "busy"))
      end)

      Req.Test.expect(Switchback.Coach.Anthropic, hang(self()))

      coach = mount_coach(conn)
      Switchback.Coach.SkipCheck.request(self())
      assert_receive {:in_flight, _}

      assert has_element?(coach, "#coach-notice", "Retrying (1 of 3)")
      assert Learners.list_skip_checks(scope) == []
    end

    test "a run that showed no code offers no I don't know", %{
      conn: conn,
      scope: scope,
      rust: rust
    } do
      set_goal(scope, rust)

      script([
        Fixture.tool_use([{"offer_replies", %{"replies" => ["Yes"]}}]),
        Fixture.text("Ready?")
      ])

      coach = request_skip_check(conn)
      assert has_element?(coach, "#coach-replies button", "Yes")
      refute has_element?(coach, "#coach-replies button", "I don't know")
    end
  end

  defp drain_requests(acc \\ []) do
    receive do
      {:request, body} -> drain_requests([body | acc])
    after
      0 -> Enum.reverse(acc)
    end
  end
end
