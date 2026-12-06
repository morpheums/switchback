defmodule SwitchbackWeb.StartLiveTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Switchback.Fixtures.Anthropic, as: Fixture
  alias Switchback.GitHubFixtures, as: Fx
  alias Switchback.Learners
  alias Switchback.Learners.{Learner, Scope}
  alias Switchback.Repo
  alias Switchback.Skills.Skill

  @moduletag :capture_log
  @user Fx.username()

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

  defp insert_skills(_) do
    for {name, kind} <- [
          {"JavaScript", :language},
          {"React.js", :framework},
          {"Node.js", :framework},
          {"Elixir", :language}
        ] do
      slug = name |> String.downcase() |> String.replace(".", "")
      Repo.insert!(%Skill{name: name, slug: slug, kind: kind, base_hours: 10.0})
    end

    :ok
  end

  defp mount_live(conn, path) do
    {:ok, view, _html} = live(conn, path)
    Req.Test.allow(Switchback.GitHub, self(), view.pid)
    view
  end

  # The submit's own render is the only moment the import is reliably still running.
  defp busy?(html, selector) do
    html
    |> LazyHTML.from_fragment()
    |> LazyHTML.query(selector <> "[aria-busy=true]")
    |> Enum.any?()
  end

  defp rate_limited_stub(reset) do
    Req.Test.stub(Switchback.GitHub, fn conn ->
      conn
      |> Plug.Conn.put_resp_header("x-ratelimit-remaining", "0")
      |> Plug.Conn.put_resp_header("x-ratelimit-reset", Integer.to_string(reset))
      |> Plug.Conn.send_resp(403, ~s({"message":"rate limit exceeded"}))
    end)
  end

  defp read_cv(view), do: view |> form("#start-cv-form") |> render_submit()

  test "shows the heading and the three ways in by id, with no coach", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "h1#start-heading", "Where are you starting from?")
    assert has_element?(view, "#start-github-form #start-github-input")
    assert has_element?(view, "#start-cv-form #start-cv-zone")
    assert has_element?(view, "#start-manual-link")
    refute has_element?(view, "#coach-live")
    refute has_element?(view, "#coach-toggle")
  end

  test "Start has no continue field, no ribbon, no running head and three plum buttons", %{
    conn: conn
  } do
    {:ok, view, _html} = live(conn, ~p"/")

    refute has_element?(view, "#continue-field")
    refute has_element?(view, "[data-ribbon]")
    refute has_element?(view, "#running-head")

    for id <- ~w(start-github-submit start-cv-choose start-manual-link) do
      assert has_element?(view, "##{id}.btn-go--solid")
    end

    solid = view |> render() |> LazyHTML.from_fragment() |> LazyHTML.query(".btn-go--solid")
    assert Enum.count(solid) == 3
  end

  test "the three cards are sections named by their titles", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    for {card, title} <- [{"github", "GitHub"}, {"cv", "CV"}, {"manual", "by hand"}] do
      assert has_element?(view, "section#start-#{card}[aria-labelledby=start-#{card}-title]")
      assert has_element?(view, "#start-#{card}-title", title)
    end
  end

  test "the GitHub field has its label, and its help line tied by aria-describedby", %{
    conn: conn
  } do
    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "label[for=start-github-input]", "GitHub username")
    assert has_element?(view, "#start-github-input[aria-describedby=start-github-help]")
    assert has_element?(view, "#start-github-help", "Public repos only, no token")
  end

  test "Read my GitHub with no username says so under the field", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    view |> form("#start-github-form", %{"username" => "  "}) |> render_submit()

    assert has_element?(view, "#start-github-error[role=alert]", "Type a GitHub username first.")
    assert has_element?(view, "#start-github-input[aria-invalid=true]")

    assert has_element?(
             view,
             "#start-github-input[aria-describedby='start-github-error start-github-help']"
           )
  end

  test "How it goes is four stages on one grid, with no connecting line", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    assert view
           |> element("#flow")
           |> render()
           |> LazyHTML.from_fragment()
           |> LazyHTML.query("li")
           |> Enum.count() == 4

    assert has_element?(view, "#flow-replan")
  end

  describe "the CV card" do
    test "a chosen file shows its row, Remove naming it, and Read my CV", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/")
      choose(view, "ana-cv.txt", "Elixir, 4 years")

      assert has_element?(view, "#start-cv-file-row", "ana-cv.txt")
      assert has_element?(view, "#start-cv-remove[aria-label='Remove ana-cv.txt']")
      assert has_element?(view, "#start-cv-read.btn-go--solid")
      refute has_element?(view, "#start-cv-choose")
    end

    test "Remove drops the chosen file and brings back Choose a file", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/")
      choose(view, "ana-cv.txt", "Elixir")

      view |> element("#start-cv-remove") |> render_click()

      refute has_element?(view, "#start-cv-file-row")
      assert has_element?(view, "#start-cv-choose")
    end

    test "a PDF goes to the coach as a base64 document block", %{conn: conn} do
      stub_requests(self())
      view = mount_start(conn)
      choose(view, "ana-cv.pdf", "%PDF-1.4 sample")
      read_cv(view)

      assert_receive {:request, %{"messages" => [%{"content" => [document, instruction]}]}}
      assert %{"type" => "document", "source" => source} = document
      assert source["media_type"] == "application/pdf"
      assert source["data"] == Base.encode64("%PDF-1.4 sample")
      assert %{"type" => "text"} = instruction
    end

    test "a TXT file goes to the coach as a text document", %{conn: conn} do
      stub_requests(self())
      view = mount_start(conn)
      choose(view, "ana-cv.txt", "Elixir, 4 years")
      read_cv(view)

      assert_receive {:request, %{"messages" => [%{"content" => [document | _]}]}}

      assert document["source"] == %{
               "type" => "text",
               "media_type" => "text/plain",
               "data" => "Elixir, 4 years"
             }
    end

    test "a DOCX goes to the coach as its plain text", %{conn: conn} do
      xml = "<w:p><w:r><w:t>Elixir</w:t></w:r></w:p>"
      {:ok, {_name, docx}} = :zip.create(~c"cv.docx", [{~c"word/document.xml", xml}], [:memory])

      stub_requests(self())
      view = mount_start(conn)
      choose(view, "ana-cv.docx", docx)
      read_cv(view)

      assert_receive {:request, %{"messages" => [%{"content" => [document | _]}]}}
      assert document["source"]["type"] == "text"
      assert document["source"]["data"] == "Elixir"
    end

    test "a file over 5 MB shows the named error and reads nothing", %{conn: conn} do
      view = mount_start(conn)
      input = upload(view, "ana-cv-scan.pdf", String.duplicate("a", 7_400_000))
      assert {:error, _} = render_upload(input, "ana-cv-scan.pdf")

      assert has_element?(view, "#start-cv-error[role=alert]", "ana-cv-scan.pdf is 7.4 MB")
      assert has_element?(view, "#start-cv-error", "Choose a file up to 5 MB.")
      assert has_element?(view, "#start-cv-choose[aria-describedby~=start-cv-error]")
      assert has_element?(view, "#start-cv-zone.drop--err")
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

    test "a file with no text says so and stays on Start", %{conn: conn} do
      view = mount_start(conn)
      choose(view, "ana-cv.txt", "  \n ")
      read_cv(view)

      assert has_element?(view, "#start-cv-error", "ana-cv.txt has no text to read")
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
      assert [%{skill_id: id, source: :cv}] = Learners.list_profile(scope_for(learner))
      assert id == elixir.id

      {:ok, profile, _html} = live(recycle(conn), ~p"/profile")
      assert has_element?(profile, "#skill-#{elixir.id}")
      assert has_element?(profile, "#flash-info", "Added 1 skill from ana-cv.txt")
      assert has_element?(profile, "#flash-info", "1 skill not added")
    end

    test "while the read runs the button is busy and the first progress line shows", %{
      conn: conn
    } do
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
      assert has_element?(view, "#start-cv-read[aria-busy=true][disabled]")
      assert has_element?(view, "#start-cv-remove[disabled]")
      assert has_element?(view, "#start-cv-progress[role=status]", "Read ana-cv.txt")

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

      assert_receive {:in_flight, request}, 2_000
      assert has_element?(view, "#start-cv-progress #start-cv-retry", "Retrying (1 of")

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
    setup :insert_skills

    test "the GitHub door reads the account, then hands the learner to Skill profile", %{
      conn: conn
    } do
      Fx.stub()
      view = mount_live(conn, ~p"/")

      html = view |> form("#start-github-form", %{"username" => @user}) |> render_submit()
      assert busy?(html, "#start-github-submit")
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

    test "an unknown user marks the field, names the fix and offers another try", %{conn: conn} do
      Fx.stub()
      view = mount_live(conn, ~p"/")

      view |> form("#start-github-form", %{"username" => "nobody-here"}) |> render_submit()
      render_async(view)

      assert has_element?(view, "#start-github-error[role=alert]", "No GitHub user")
      assert has_element?(view, "#start-github-input[aria-invalid=true]")
      assert has_element?(view, "#start-github-submit", "Read my GitHub")
      refute has_element?(view, "#start-cv-handoff[phx-trigger-action]")
    end

    test "a malformed username is refused before any learner is created", %{conn: conn} do
      view = mount_live(conn, ~p"/")

      view |> form("#start-github-form", %{"username" => "not a user!"}) |> render_submit()

      assert has_element?(view, "#start-github-error[role=alert]", "is not a GitHub username")
      assert has_element?(view, "#start-github-input[aria-invalid=true]")
      assert Repo.aggregate(Learner, :count) == 0
    end

    test "a failed read leaves no learner row behind", %{conn: conn} do
      Fx.stub()
      view = mount_live(conn, ~p"/")

      view |> form("#start-github-form", %{"username" => "nobody-here"}) |> render_submit()
      render_async(view)

      assert has_element?(view, "#start-github-error")
      assert Repo.aggregate(Learner, :count) == 0
    end

    test "GitHub failing is not the username's fault: the field stays unmarked", %{conn: conn} do
      rate_limited_stub(DateTime.to_unix(~U[2026-12-05 14:05:00Z]))
      view = mount_live(conn, ~p"/")

      view |> form("#start-github-form", %{"username" => @user}) |> render_submit()
      render_async(view)

      assert has_element?(view, "#start-github-error", "rate limited until 14:05 UTC")
      refute has_element?(view, "#start-github-input[aria-invalid=true]")
      assert has_element?(view, "#start-manual-link")
    end
  end

  describe "Pick skills by hand" do
    test "Choose skills posts to Start, which opens Skill profile's add-skill search", %{
      conn: conn
    } do
      {:ok, view, _html} = live(conn, ~p"/")

      assert has_element?(view, "#start-manual-link[data-method=post][data-to='/start?add=1']")
      assert Repo.aggregate(Learner, :count) == 0

      conn = post(conn, "/start?add=1")

      assert redirected_to(conn) == "/profile?add=1"
      assert Repo.aggregate(Learner, :count) == 1
      assert get_session(conn, "learner_id") == Repo.one(Learner).id

      {:ok, profile, _html} = live(recycle(conn), ~p"/profile?add=1")
      refute has_element?(profile, "#add-skill-panel[hidden]")
      assert has_element?(profile, "#add-skill-q[autofocus]")
    end
  end

  test "a returning learner is reused, not duplicated", %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    conn = init_test_session(conn, %{"learner_id" => learner.id})
    conn = post(conn, "/start")

    assert redirected_to(conn) == "/profile"
    assert Repo.aggregate(Learner, :count) == 1
  end

  test "an invalid resume link lands on Start with a closable alert bar", %{conn: conn} do
    bad = get(conn, ~p"/resume?token=not-a-token")
    {:ok, view, _html} = live(recycle(bad), ~p"/")

    assert has_element?(view, "#start-heading")
    assert has_element?(view, "#resume-bar[role=alert]")

    view |> element("#resume-bar-close") |> render_click()
    refute has_element?(view, "#resume-bar")

    {:ok, plain, _html} = live(build_conn(), ~p"/")
    refute has_element?(plain, "#resume-bar")
  end

  defp scope_for(learner), do: Switchback.Learners.Scope.for_learner(learner)
end
