defmodule SwitchbackWeb.ImportTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Switchback.GitHubFixtures, as: Fx
  alias Switchback.Intake
  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias Switchback.Repo
  alias Switchback.Skills.Skill

  @moduletag :capture_log
  @user Fx.username()

  setup do
    skills =
      for {name, kind} <- [
            {"JavaScript", :language},
            {"React.js", :framework},
            {"Node.js", :framework},
            {"Elixir", :language}
          ],
          into: %{} do
        slug = name |> String.downcase() |> String.replace(".", "")
        {name, Repo.insert!(%Skill{name: name, slug: slug, kind: kind, base_hours: 10.0})}
      end

    %{skills: skills}
  end

  defp learner_session(conn) do
    {:ok, learner} = Learners.create_learner()
    {init_test_session(conn, %{"learner_id" => learner.id}), Scope.for_learner(learner)}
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

  describe "Skill profile import" do
    test "repos stream in, skills land unconfirmed with evidence, and confirm all keeps them", %{
      conn: conn,
      skills: skills
    } do
      {conn, scope} = learner_session(conn)
      Fx.stub()
      view = mount_live(conn, ~p"/profile")

      html = view |> form("#github-import-form", %{"username" => @user}) |> render_submit()
      assert busy?(html, "#github-import-submit")

      bar = html |> LazyHTML.from_fragment() |> LazyHTML.query("#import-bar")
      assert [_] = Enum.to_list(bar)
      assert LazyHTML.attribute(bar, "value") == []

      render_async(view, 2_000)

      assert has_element?(view, "#import-bar[value='100']")
      assert has_element?(view, "#import-summary[role=status]")
      assert has_element?(view, "#import-repos #import-repo-alpha-api")
      assert has_element?(view, "#import-repos #import-repo-beta-ui")
      refute has_element?(view, "#import-repo-gamma-fork")
      assert has_element?(view, "#import-line", "Read 2 of 2 repos")

      js = skills["JavaScript"]
      assert has_element?(view, "#source-#{js.id}", "GitHub")
      assert has_element?(view, "#skill-#{js.id} [data-inferred]")
      assert has_element?(view, "#evidence-#{js.id}", "repos")

      rows = Learners.list_profile(scope)
      assert Enum.all?(rows, &(&1.source == :github and not &1.confirmed and &1.evidence))
      assert Enum.sort(Enum.map(rows, & &1.skill.name)) == ["JavaScript", "Node.js", "React.js"]

      view |> element("#confirm-all") |> render_click()

      refute has_element?(view, "[data-inferred]")
      assert Enum.all?(Learners.list_profile(scope), & &1.confirmed)
    end

    test "failure row 13: a rate-limited import shows the reset time and manual entry still works",
         %{conn: conn, skills: skills} do
      {conn, scope} = learner_session(conn)
      reset = DateTime.new!(~D[2026-12-05], ~T[14:05:00], "Etc/UTC") |> DateTime.to_unix()
      rate_limited_stub(reset)
      view = mount_live(conn, ~p"/profile")

      view |> form("#github-import-form", %{"username" => @user}) |> render_submit()
      render_async(view, 2_000)

      assert has_element?(view, "#import-error[role=alert]", "rate limited until 14:05 UTC")
      assert has_element?(view, "#github-import-submit", "Read GitHub")
      refute has_element?(view, "#github-import-submit[aria-busy=true]")

      view |> form("#add-skill-form", %{"add" => %{"q" => "Elixir"}}) |> render_submit()

      assert [%{skill_id: id, source: :manual}] = Learners.list_profile(scope)
      assert id == skills["Elixir"].id
      assert has_element?(view, "#skill-#{id}")
    end
  end

  describe "a write that fails" do
    test "the bar fills with the repos read and the status region holds only the summary", %{
      conn: conn
    } do
      {conn, _scope} = learner_session(conn)
      Fx.stub()
      view = mount_live(conn, ~p"/profile")

      view |> form("#github-import-form", %{"username" => @user}) |> render_submit()
      render_async(view, 2_000)

      assert has_element?(view, "#import-line #import-bar[aria-hidden=true][value='100']")
      assert has_element?(view, "#import-summary[role=status]", "Read 2 of 2 repos")
      refute has_element?(view, "#import-line[role=status]")
      refute has_element?(view, "#import-problem")
    end

    test "Profile says how many skills could not be saved", %{conn: conn} do
      {conn, scope} = learner_session(conn)
      Fx.stub(repos: [Fx.repo("ancient", %{"created_at" => "1900-01-01T00:00:00Z"})])
      view = mount_live(conn, ~p"/profile")

      view |> form("#github-import-form", %{"username" => @user}) |> render_submit()
      render_async(view, 2_000)

      assert has_element?(view, "#import-summary #import-problem", "could not be saved")
      assert Learners.list_profile(scope) == []
    end

    test "Start names the failure instead of claiming nothing was found", %{conn: conn} do
      Fx.stub(repos: [Fx.repo("ancient", %{"created_at" => "1900-01-01T00:00:00Z"})])
      view = mount_live(conn, ~p"/")

      view |> form("#start-github-form", %{"username" => @user}) |> render_submit()
      render_async(view, 2_000)

      assert has_element?(view, "#start-github-error", "could not be saved")
      refute has_element?(view, "#start-github-error", "No skills found")
      refute has_element?(view, "#start-cv-handoff[phx-trigger-action]")
    end

    test "Start still hands over what was saved and adds the problem to the toast", %{conn: conn} do
      Fx.stub(
        repos: [
          Fx.repo("ancient", %{"language" => "Elixir", "created_at" => "1900-01-01T00:00:00Z"}),
          Fx.repo("fresh")
        ],
        manifest: "{}",
        tree: fn conn, name ->
          Req.Test.json(conn, Fx.tree(if(name == "fresh", do: ["src/app.js"], else: [])))
        end
      )

      view = mount_live(conn, ~p"/")

      view |> form("#start-github-form", %{"username" => @user}) |> render_submit()
      render_async(view, 2_000)

      assert has_element?(view, "#start-cv-handoff[phx-trigger-action]")
      conn = follow_trigger_action(form(view, "#start-cv-handoff"), conn)
      flash = Phoenix.Flash.get(conn.assigns.flash, :info)
      assert flash =~ "Added 1 skill from"
      assert flash =~ "1 skill could not be saved."
    end

    test "Intake counts the failure apart from skills outside the catalogue" do
      {:ok, learner} = Learners.create_learner()
      scope = Scope.for_learner(learner)
      Fx.stub(repos: [Fx.repo("ancient", %{"created_at" => "1900-01-01T00:00:00Z"})])

      assert {:ok, %{added: 0, outside: 0, failed: failed} = summary} =
               Intake.import(scope, @user, fn _ -> :ok end)

      assert failed >= 1
      refute summary.home_stack_failed?
      assert Intake.problem_text(summary) =~ "could not be saved"
    end
  end

  test "the running bar is a percentage of the repos, capped at 99, and unknown without a total" do
    assert Intake.percent(3, 10) == 30
    assert Intake.percent(10, 10) == 99
    assert Intake.percent(0, 7) == 0
    assert Intake.percent(2, nil) == nil
    assert Intake.percent(0, 0) == nil
  end

  describe "Intake.import/3" do
    test "sends the repo total before the first repo is read, live and from the cache" do
      {:ok, learner} = Learners.create_learner()
      scope = Scope.for_learner(learner)
      Fx.stub()
      parent = self()
      notify = &send(parent, &1)

      assert {:ok, %{cached?: false}} = Intake.import(scope, @user, notify)
      {:messages, messages} = Process.info(self(), :messages)

      assert [{:total, 2}, {:repo, _}, {:repo, _}] =
               Enum.filter(messages, &(elem(&1, 0) in [:total, :repo]))

      assert_received {:total, 2}
      assert_received {:repo, %{name: "alpha-api"}}
      assert_received {:repo, %{name: "beta-ui"}}

      assert {:ok, %{cached?: true}} = Intake.import(scope, @user, notify)
      assert_received {:total, 2}
      assert_received {:repo, %{name: "alpha-api"}}
    end

    test "leaves skills the learner typed or confirmed alone", %{skills: skills} do
      {:ok, learner} = Learners.create_learner()
      scope = Scope.for_learner(learner)

      {:ok, _} =
        Learners.put_profile_skill(scope, %{skill_id: skills["JavaScript"].id, level: 5},
          confirm: true
        )

      Fx.stub()

      assert {:ok, %{added: 2, kept: 1}} = Intake.import(scope, @user, fn _ -> :ok end)

      row = Enum.find(Learners.list_profile(scope), &(&1.skill.name == "JavaScript"))
      assert row.source == :manual and row.level == 5 and row.confirmed
    end
  end
end
