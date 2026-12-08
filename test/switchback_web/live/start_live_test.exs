defmodule SwitchbackWeb.StartLiveTest do
  use SwitchbackWeb.ConnCase, async: false

  import ExUnit.CaptureLog
  import Phoenix.LiveViewTest
  import SwitchbackWeb.ImportHelpers

  alias Switchback.Fixtures.Anthropic, as: Fixture
  alias Switchback.GitHubFixtures, as: Fx
  alias Switchback.Intake.CV
  alias Switchback.Learners
  alias Switchback.Learners.{Learner, Scope}
  alias Switchback.Repo
  alias Switchback.Skills.Skill

  @moduletag :capture_log
  @user Fx.username()

  setup {Req.Test, :verify_on_exit!}

  setup do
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
  end

  defp coach_off, do: Application.put_env(:switchback, :anthropic_api_key, nil)

  defp upload(view, name, content) do
    file_input(view, "#start-cv-form", :cv, [%{name: name, content: content}])
  end

  defp choose(view, name, content) do
    render_upload(upload(view, name, content), name)
  end

  defp mount_start(conn) do
    {:ok, view, _html} = live(conn, ~p"/")
    Req.Test.allow(Switchback.Coach.Anthropic, self(), view.pid)
    view
  end

  defp elixir_skill do
    Repo.insert!(%Skill{name: "Elixir", slug: "elixir", kind: :language, base_hours: 10.0})
  end

  defp stub_requests(test) do
    Req.Test.stub(Switchback.Coach.Anthropic, fn conn ->
      {:ok, body, conn} = Plug.Conn.read_body(conn)
      send(test, {:request, Jason.decode!(body)})
      Req.Test.json(conn, Fixture.text("Done."))
    end)
  end

  defp read_cv(view), do: view |> form("#start-cv-form") |> render_submit()

  defp upload_dir do
    {:ok, probe} = Plug.Upload.random_file("probe")
    :ok = Plug.Upload.delete(probe)
    Path.dirname(probe)
  end

  defp stored_text do
    %{rows: tables} = Repo.query!("SELECT name FROM sqlite_master WHERE type = 'table'")

    for [table] <- tables,
        row <- Repo.query!(~s(SELECT * FROM "#{table}")).rows,
        value <- row,
        is_binary(value),
        do: value
  end

  test "Start offers the three ways in as named sections, before any coach or path chrome", %{
    conn: conn
  } do
    {:ok, view, _html} = live(conn, ~p"/")

    for card <- ~w(github cv manual) do
      assert has_element?(view, "section#start-#{card}[aria-labelledby=start-#{card}-title]")
    end

    for chrome <- ~w(#coach-live #coach-toggle #continue-field [data-ribbon] #running-head) do
      refute has_element?(view, chrome)
    end
  end

  test "Start names the five stages as plain text, so no tab leads back to Start", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    for name <- ["Skill profile", "Goal", "Gap analysis", "Learning path", "Progress check"] do
      assert has_element?(view, "#stages", name)
    end

    refute has_element?(view, "#stages a")
    assert has_element?(view, "#stages", "available after you add your skills")
  end

  test "How it goes names each step as its stage tab does", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    for {name, n} <-
          Enum.with_index(
            ["Skill profile", "Goal", "Gap analysis", "Learning path", "Progress check"],
            1
          ) do
      assert has_element?(view, "#flow li:nth-child(#{n}) h3", name)
      assert has_element?(view, "#flow li:nth-child(#{n}) [data-station]")
      assert has_element?(view, "#stages li:nth-child(#{n}) #stage-#{stage_key(n)}")
    end

    refute has_element?(view, "#flow li:nth-child(6)")

    # The stages are not skills, so no family colour may mark them.
    refute has_element?(view, ~s(#flow [data-station][style*="--color-family-"]))
  end

  defp stage_key(n), do: Enum.at(~w(profile goal gap path progress), n - 1)

  test "Read my GitHub with no username says so under the labelled field", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "label[for=start-github-input]", "GitHub username")
    assert has_element?(view, "#start-github-help", "Reads public repos")
    refute has_element?(view, "#start-github-help", "private")

    view |> form("#start-github-form", %{"username" => "  "}) |> render_submit()

    assert has_element?(view, "#start-github-error[role=alert]", "Type a GitHub username first.")
    assert has_element?(view, "#start-github-input[aria-invalid=true]")

    assert has_element?(
             view,
             "#start-github-input[aria-describedby='start-github-error start-github-help']"
           )
  end

  describe "the CV card" do
    test "a chosen file shows its row and Read my CV, and Remove drops it", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/")
      choose(view, "ana-cv.txt", "Elixir, 4 years")

      assert has_element?(view, "#start-cv-file-row", "ana-cv.txt")
      assert has_element?(view, "#start-cv-read")
      refute has_element?(view, "#start-cv-choose")

      view |> element("#start-cv-remove[aria-label='Remove ana-cv.txt']") |> render_click()

      refute has_element?(view, "#start-cv-file-row")
      assert has_element?(view, "#start-cv-choose")
    end

    test "a PDF goes to the coach as a base64 document block, with today's date before the instruction",
         %{conn: conn} do
      stub_requests(self())
      view = mount_start(conn)
      choose(view, "ana-cv.pdf", "%PDF-1.4 sample")
      read_cv(view)

      assert_receive {:request, %{"messages" => [%{"content" => [document, instruction]}]}}
      assert %{"type" => "document", "source" => source} = document
      assert source["media_type"] == "application/pdf"
      assert source["data"] == Base.encode64("%PDF-1.4 sample")
      dated = "Today: #{Date.utc_today()}\n" <> CV.instruction()
      assert instruction == %{"type" => "text", "text" => dated}
      render_async(view)
    end

    test "a file over 5 MB shows the named error and reads nothing", %{conn: conn} do
      view = mount_start(conn)
      input = upload(view, "ana-cv-scan.pdf", String.duplicate("a", 7_400_000))
      assert {:error, _} = render_upload(input, "ana-cv-scan.pdf")

      assert has_element?(view, "#start-cv-error[role=alert]", "ana-cv-scan.pdf is 7.4 MB")
      assert has_element?(view, "#start-cv-error", "Choose a file up to 5 MB.")
      assert has_element?(view, "#start-cv-choose[aria-describedby~=start-cv-error]")
      refute has_element?(view, "#start-cv-read")
      refute has_element?(view, "#start-cv-handoff[phx-trigger-action]")
      assert Repo.aggregate(Learner, :count) == 0
    end

    test "a .pages file shows the named error and reads nothing", %{conn: conn} do
      view = mount_start(conn)
      input = upload(view, "ana-cv.pages", "x")
      assert {:error, _} = render_upload(input, "ana-cv.pages")

      assert has_element?(
               view,
               "#start-cv-error",
               "ana-cv.pages is not a PDF, DOCX or TXT file. Export it as PDF and choose it again."
             )

      refute has_element?(view, "#start-cv-handoff[phx-trigger-action]")
      assert Repo.aggregate(Learner, :count) == 0
    end

    test "a DOCX that cannot be read says so and stays on Start", %{conn: conn} do
      view = mount_start(conn)
      choose(view, "ana-cv.docx", "not a zip")
      read_cv(view)

      assert has_element?(view, "#start-cv-error[role=alert]", "ana-cv.docx could not be read")
      assert has_element?(view, "#start-cv-choose[aria-describedby~=start-cv-error]")
      refute has_element?(view, "#start-cv-handoff[phx-trigger-action]")
    end

    test "with the AI coach off the card stays, disabled, and says why", %{conn: conn} do
      coach_off()
      {:ok, view, _html} = live(conn, ~p"/")

      assert has_element?(view, "#start-cv-zone[aria-disabled=true]")
      assert has_element?(view, "#start-cv-form input[type=file][disabled]")
      assert has_element?(view, "#start-cv-choose[disabled][aria-describedby~=start-cv-help]")

      assert has_element?(
               view,
               "#start-cv-help",
               "Needs the AI coach, which is off. Start from GitHub or pick skills by hand."
             )
    end
  end

  describe "the CV read on Start" do
    test "saves the skills with the CV source and hands the learner to Skill profile", %{
      conn: conn
    } do
      elixir = elixir_skill()

      Req.Test.expect(Switchback.Coach.Anthropic, fn conn ->
        Req.Test.json(
          conn,
          Fixture.tool_use([
            {"update_profile",
             %{
               "action" => "set",
               "skill_id" => elixir.id,
               "level" => 4,
               "years" => 5.0,
               "evidence" => "CV: five years"
             }},
            {"update_profile",
             %{
               "action" => "set",
               "skill_id" => 0,
               "level" => 3,
               "years" => nil,
               "evidence" => nil
             }}
          ])
        )
      end)

      Req.Test.expect(Switchback.Coach.Anthropic, fn conn ->
        Req.Test.json(conn, Fixture.text("Added what I found."))
      end)

      view = mount_start(conn)
      choose(view, "ana-cv.txt", "Elixir, 5 years")
      read_cv(view)

      render_async(view)

      assert has_element?(view, "#start-cv-progress", "Found 1 skill")
      assert has_element?(view, "#start-cv-progress", "Checking them against the skill graph")
      assert has_element?(view, "#start-cv-handoff[phx-trigger-action]")

      conn = follow_trigger_action(form(view, "#start-cv-handoff"), conn)
      assert redirected_to(conn) == "/profile"

      learner = Repo.one!(Learner)
      assert get_session(conn, "learner_id") == learner.id
      assert [%{skill_id: id, source: :cv}] = Learners.list_profile(Scope.for_learner(learner))
      assert id == elixir.id

      {:ok, profile, _html} = live(recycle(conn), ~p"/profile")
      assert has_element?(profile, "#skill-#{elixir.id}")
      assert has_element?(profile, "#flash-info", "Added 1 skill from ana-cv.txt")
      assert has_element?(profile, "#flash-info", "1 skill not added")
    end

    test "the CV file is never stored: its upload is deleted once read and no byte reaches the database",
         %{conn: conn} do
      elixir = elixir_skill()
      marker = "Zephyr Ledger Systems, platform team 2019-2024"
      cv = "Elixir engineer at " <> marker

      Switchback.CoachScript.script([
        Fixture.tool_use([
          {"update_profile",
           %{
             "action" => "set",
             "skill_id" => elixir.id,
             "level" => 4,
             "years" => 5.0,
             "evidence" => "CV: five years"
           }}
        ]),
        Fixture.text("Added what I found.")
      ])

      view = mount_start(conn)
      choose(view, "ana-cv.txt", cv)

      dir = upload_dir()

      assert [path] =
               dir
               |> Path.join("live_view_upload-*")
               |> Path.wildcard()
               |> Enum.filter(&(File.read!(&1) == cv))

      # Plug.Upload deletes a temp file when the process that owns it, the upload channel, exits.
      [{channel, ^path}] = :ets.match_object(Plug.Upload.Path, {:_, path})
      ref = Process.monitor(channel)

      read_cv(view)
      render_async(view)
      assert has_element?(view, "#start-cv-handoff[phx-trigger-action]")

      assert_receive {:DOWN, ^ref, :process, ^channel, _reason}
      _ = :sys.get_state(PartitionSupervisor.whereis_name({Plug.Upload, channel}))
      refute File.exists?(path)

      assert [_ | _] = stored = stored_text()
      assert Enum.any?(stored, &(&1 == "CV: five years"))
      refute Enum.any?(stored, &String.contains?(&1, marker))
    end

    test "while the read runs its button stays busy and focusable, the other ways are off, and a GitHub read is refused",
         %{conn: conn} do
      test = self()

      Req.Test.stub(Switchback.Coach.Anthropic, fn conn ->
        send(test, {:in_flight, self()})

        receive do
          :release -> Req.Test.json(conn, Fixture.text("Done."))
        end
      end)

      view = mount_start(conn)
      choose(view, "ana-cv.txt", "Elixir")
      read_cv(view)

      assert_receive {:in_flight, request}

      assert has_element?(
               view,
               "#start-cv-read[aria-busy=true][aria-disabled=true]:not([disabled])"
             )

      assert has_element?(view, "#start-cv-remove[disabled]")
      assert has_element?(view, "#start-github-submit[disabled]")
      assert has_element?(view, "button#start-manual-link[disabled]:not([href])")
      assert has_element?(view, "#start-cv-progress[role=status]", "Reading ana-cv.txt…")
      refute has_element?(view, "#start-cv-progress [class*=animate-spin]")

      render_hook(view, "github_submit", %{"username" => @user})
      refute has_element?(view, "#start-github-submit[aria-busy]")

      send(request, :release)
      render_async(view)
    end

    test "a retry shows in the card as it does in the coach, and clears once the read moves on",
         %{conn: conn} do
      test = self()
      elixir = elixir_skill()
      calls = :counters.new(1, [])

      Req.Test.stub(Switchback.Coach.Anthropic, fn conn ->
        :counters.add(calls, 1, 1)

        case :counters.get(calls, 1) do
          1 ->
            conn |> Plug.Conn.put_status(500) |> Req.Test.json(Fixture.error("api_error", "boom"))

          2 ->
            send(test, {:in_flight, self()})

            receive do
              :release ->
                input = %{
                  "action" => "set",
                  "skill_id" => elixir.id,
                  "level" => 4,
                  "years" => 5.0
                }

                Req.Test.json(conn, Fixture.tool_use([{"update_profile", input}]))
            end

          _ ->
            Req.Test.json(conn, Fixture.text("Done."))
        end
      end)

      view = mount_start(conn)
      choose(view, "ana-cv.txt", "Elixir")
      read_cv(view)

      assert_receive {:in_flight, request}
      assert has_element?(view, "#start-cv-progress #start-cv-retry", "Retrying (1 of")
      refute has_element?(view, "#start-cv-progress [class*=animate-spin]")

      send(request, :release)
      render_async(view)
      refute has_element?(view, "#start-cv-retry")
    end

    test "a read that fails keeps the person on Start with the message in the card", %{
      conn: conn
    } do
      Req.Test.stub(Switchback.Coach.Anthropic, fn conn ->
        conn |> Plug.Conn.put_status(500) |> Req.Test.json(Fixture.error("api_error", "boom"))
      end)

      view = mount_start(conn)
      choose(view, "ana-cv.txt", "Elixir")
      read_cv(view)
      render_async(view)

      assert has_element?(view, "#start-cv-error[role=alert]", "ana-cv.txt could not be read")
      assert has_element?(view, "#start-cv-choose:not([aria-busy])")
      refute has_element?(view, "#start-cv-read")
      refute has_element?(view, "#start-cv-handoff[phx-trigger-action]")
      assert Repo.aggregate(Learner, :count) == 0
    end

    test "a read that finds no skills keeps the person on Start", %{conn: conn} do
      stub_requests(self())
      view = mount_start(conn)
      choose(view, "ana-cv.txt", "Nothing relevant")
      read_cv(view)
      render_async(view)

      assert has_element?(view, "#start-cv-error", "No skills found in ana-cv.txt")
      refute has_element?(view, "#start-cv-handoff[phx-trigger-action]")
      assert Repo.aggregate(Learner, :count) == 0
    end
  end

  describe "the GitHub door" do
    setup do
      insert_skills()
      :ok
    end

    test "the GitHub door reads the account, then hands the learner to Skill profile", %{
      conn: conn
    } do
      Fx.stub(hold: true)
      view = mount_live(conn, ~p"/")

      view |> form("#start-github-form", %{"username" => @user}) |> render_submit()
      assert_receive {:held, request}
      assert has_element?(view, "#start-github-submit[aria-busy=true]")
      send(request, :release)
      render_async(view)

      assert has_element?(view, "#start-cv-handoff[phx-trigger-action]")

      conn = follow_trigger_action(form(view, "#start-cv-handoff"), conn)
      assert redirected_to(conn) == "/profile"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Added 3 skills from #{@user}"

      [learner] = Repo.all(Learner)
      rows = Learners.list_profile(Scope.for_learner(learner))
      assert length(rows) == 3
      assert Enum.all?(rows, &(&1.source == :github and not &1.confirmed))
      assert learner.home_stack == "JavaScript (Node.js)"
    end

    test "while it reads, the CV controls and Choose skills are off and no progress line spins",
         %{
           conn: conn
         } do
      Fx.stub(hold: true)
      view = mount_live(conn, ~p"/")

      view |> form("#start-github-form", %{"username" => @user}) |> render_submit()
      assert_receive {:held, request}

      assert has_element?(
               view,
               "#start-github-submit[aria-busy=true][aria-disabled=true]:not([disabled])"
             )

      assert has_element?(view, "#start-cv-choose[disabled]")
      assert has_element?(view, "#start-cv-form input[type=file][disabled]")
      assert has_element?(view, "#start-cv-zone[aria-disabled=true]:not([phx-drop-target])")
      assert has_element?(view, "button#start-manual-link[disabled]:not([href])")
      assert has_element?(view, "#start-github-progress li", "Reading repos…")
      refute has_element?(view, "#start-github-progress [class*=animate-spin]")

      send(request, :release)
      render_async(view)
    end

    test "a CV chosen before a GitHub read cannot be read while it runs", %{conn: conn} do
      Fx.stub(hold: true)
      view = mount_live(conn, ~p"/")
      choose(view, "ana-cv.txt", "Elixir")

      view |> form("#start-github-form", %{"username" => @user}) |> render_submit()
      assert_receive {:held, request}
      assert has_element?(view, "#start-cv-read[disabled]")

      read_cv(view)
      refute has_element?(view, "#start-cv-read[aria-busy]")
      refute has_element?(view, "#start-cv-progress li")

      send(request, :release)
      render_async(view)
    end

    test "the count of repos read leaves out a repo that was skipped", %{conn: conn} do
      Fx.stub(
        tree: fn conn, name ->
          if name == "beta-ui",
            do: conn |> Plug.Conn.put_status(404) |> Req.Test.json(%{"message" => "Not Found"}),
            else: Req.Test.json(conn, Fx.tree(["package.json", "src/app.js"]))
        end
      )

      view = mount_live(conn, ~p"/")

      view |> form("#start-github-form", %{"username" => @user}) |> render_submit()
      render_async(view)

      assert has_element?(view, "#start-github-progress", "Read 1 repos")
    end

    test "an unknown user marks the field, names the fix and leaves no learner behind", %{
      conn: conn
    } do
      Fx.stub()
      view = mount_live(conn, ~p"/")

      view |> form("#start-github-form", %{"username" => "nobody-here"}) |> render_submit()
      render_async(view)

      assert has_element?(view, "#start-github-error[role=alert]", "No GitHub user")
      assert has_element?(view, "#start-github-input[aria-invalid=true]")
      assert has_element?(view, "#start-github-submit:not([aria-busy])", "Read my GitHub")
      refute has_element?(view, "#start-cv-handoff[phx-trigger-action]")
      assert Repo.aggregate(Learner, :count) == 0
    end

    test "a malformed username is refused before any learner is created", %{conn: conn} do
      view = mount_live(conn, ~p"/")

      view |> form("#start-github-form", %{"username" => "not a user!"}) |> render_submit()

      assert has_element?(view, "#start-github-error[role=alert]", "is not a GitHub username")
      assert has_element?(view, "#start-github-input[aria-invalid=true]")
      assert Repo.aggregate(Learner, :count) == 0
    end

    test "a GitHub 429 is not the username's fault: the field stays unmarked and no learner is left",
         %{conn: conn} do
      stub_rate_limited(429)
      view = mount_live(conn, ~p"/")

      view |> form("#start-github-form", %{"username" => @user}) |> render_submit()
      render_async(view)

      assert has_element?(
               view,
               "#start-github-error[role=alert]",
               "GitHub did not answer (rate limited). Try again in a while"
             )

      refute has_element?(view, "#start-github-input[aria-invalid=true]")
      assert Repo.aggregate(Learner, :count) == 0
    end

    test "the GitHub token never reaches the log, even when a repo read crashes", %{conn: conn} do
      config = Application.get_env(:switchback, Switchback.GitHub)
      fake = "fake-github-token-for-tests"
      Application.put_env(:switchback, Switchback.GitHub, Keyword.put(config, :token, fake))
      on_exit(fn -> Application.put_env(:switchback, Switchback.GitHub, config) end)

      Fx.stub(
        tree: fn
          _conn, "alpha-api" -> raise "synthetic crash"
          conn, _name -> Req.Test.json(conn, Fx.tree(["package.json"]))
        end
      )

      view = mount_live(conn, ~p"/")

      log =
        capture_log(fn ->
          view |> form("#start-github-form", %{"username" => @user}) |> render_submit()
          render_async(view)
        end)

      assert log =~ "synthetic crash"
      refute log =~ fake
    end
  end

  test "Choose skills posts to Start, and opening Start makes no learner", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "#start-manual-link[data-method=post][data-to='/start?add=1']")
    assert Repo.aggregate(Learner, :count) == 0
  end

  test "an invalid resume link lands on Start with a closable alert bar", %{conn: conn} do
    bad = get(conn, ~p"/resume?token=not-a-token")
    {:ok, view, _html} = live(recycle(bad), ~p"/")

    assert has_element?(view, "#resume-bar[role=alert]")

    view |> element("#resume-bar-close") |> render_click()
    refute has_element?(view, "#resume-bar")

    {:ok, plain, _html} = live(build_conn(), ~p"/")
    refute has_element?(plain, "#resume-bar")
  end
end
