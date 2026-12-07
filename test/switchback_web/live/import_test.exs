defmodule SwitchbackWeb.ImportTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest
  import SwitchbackWeb.ImportHelpers

  alias Switchback.GitHubFixtures, as: Fx
  alias Switchback.Intake
  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias Switchback.Repo

  @moduletag :capture_log
  @user Fx.username()
  @await 2_000

  setup do
    %{skills: insert_skills()}
  end

  defp fail_profile_writes do
    Repo.query!("""
    CREATE TRIGGER fail_profile_writes BEFORE INSERT ON profile_skills
    BEGIN SELECT RAISE(ABORT, 'synthetic write failure'); END
    """)
  end

  defp learner_session(conn) do
    {:ok, learner} = Learners.create_learner()
    {init_test_session(conn, %{"learner_id" => learner.id}), Scope.for_learner(learner)}
  end

  describe "Skill profile import" do
    test "repos stream in, skills land unconfirmed with evidence, and confirm all keeps them", %{
      conn: conn,
      skills: skills
    } do
      {conn, scope} = learner_session(conn)
      Fx.stub(hold: true)
      view = mount_live(conn, ~p"/profile")

      view |> form("#github-import-form", %{"username" => @user}) |> render_submit()
      assert_receive {:held, request}, @await
      assert has_element?(view, "#github-import-submit[aria-busy=true]")
      assert has_element?(view, "#import-bar:not([value])")
      send(request, :release)
      render_async(view, @await)

      assert has_element?(view, "#import-line #import-bar[aria-hidden=true][value='100']")
      refute has_element?(view, "#import-line[role=status]")
      refute has_element?(view, "#import-problem")
      assert has_element?(view, "#import-repos #import-repo-alpha-api")
      assert has_element?(view, "#import-repos #import-repo-beta-ui")
      refute has_element?(view, "#import-repo-gamma-fork")
      assert has_element?(view, "#import-summary[role=status]", "Read 2 of 2 repos")

      js = skills["JavaScript"]
      assert has_element?(view, "#source-#{js.id}", "GitHub")
      assert has_element?(view, "#skill-#{js.id} [data-inferred]")
      assert has_element?(view, "#evidence-#{js.id}", "repos")
      assert has_element?(view, "#skills-table[data-no-years]")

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
      stub_rate_limited(403, ~U[2026-12-05 14:05:00Z])
      view = mount_live(conn, ~p"/profile")

      view |> form("#github-import-form", %{"username" => @user}) |> render_submit()
      render_async(view, @await)

      assert has_element?(view, "#import-error[role=alert]", "rate limited until 14:05 UTC")
      assert has_element?(view, "#github-import-submit", "Read GitHub")
      refute has_element?(view, "#github-import-submit[aria-busy=true]")

      view |> form("#add-skill-form", %{"add" => %{"q" => "Elixir"}}) |> render_submit()
      view |> form("#add-line-form", %{"add_line" => %{"level" => "2"}}) |> render_submit()

      assert [%{skill_id: id, source: :manual}] = Learners.list_profile(scope)
      assert id == skills["Elixir"].id
      assert has_element?(view, "#skill-#{id}")
    end

    test "failure row 14: a repo that crashes is named as skipped, and the rest still import", %{
      conn: conn
    } do
      {conn, scope} = learner_session(conn)

      Fx.stub(
        tree: fn
          _conn, "alpha-api" -> raise "synthetic crash"
          conn, _name -> Req.Test.json(conn, Fx.tree(["package.json", "src/app.js"]))
        end
      )

      view = mount_live(conn, ~p"/profile")

      view |> form("#github-import-form", %{"username" => @user}) |> render_submit()
      render_async(view, @await)

      assert has_element?(view, "#import-repo-alpha-api", "could not be read")

      assert has_element?(
               view,
               "#import-summary",
               "Read 1 of 2 repos · 1 skipped: could not be read"
             )

      refute has_element?(view, "#import-error")
      react = Enum.find(Learners.list_profile(scope), &(&1.skill.name == "React.js"))
      assert react.evidence =~ "1 repo since"
    end
  end

  describe "a write that fails" do
    test "Profile says how many skills could not be saved", %{conn: conn} do
      {conn, scope} = learner_session(conn)
      Fx.stub()
      fail_profile_writes()
      view = mount_live(conn, ~p"/profile")

      view |> form("#github-import-form", %{"username" => @user}) |> render_submit()
      render_async(view, @await)

      assert has_element?(
               view,
               "#import-summary #import-problem",
               ~r/^\s*3 skills could not be saved\.\s*$/
             )

      assert Learners.list_profile(scope) == []
    end

    test "Start names the failure instead of claiming nothing was found", %{conn: conn} do
      Fx.stub()
      fail_profile_writes()
      view = mount_live(conn, ~p"/")

      view |> form("#start-github-form", %{"username" => @user}) |> render_submit()
      render_async(view, @await)

      assert has_element?(
               view,
               "#start-github-error",
               ~r/^\s*3 skills could not be saved\. Try again, or pick skills by hand\.\s*$/
             )

      refute has_element?(view, "#start-github-error", "No skills found")
      refute has_element?(view, "#start-cv-handoff[phx-trigger-action]")
    end

    test "Intake counts the failure apart from skills outside the catalogue" do
      {:ok, learner} = Learners.create_learner()
      scope = Scope.for_learner(learner)

      Fx.stub(
        repos: [
          Fx.repo("solo", %{"language" => "Elixir"}),
          Fx.repo("other", %{"language" => "Rust"})
        ],
        manifest: "{}",
        tree: fn conn, _name -> Req.Test.json(conn, Fx.tree([])) end
      )

      fail_profile_writes()

      assert {:ok, %{added: 0, outside: 1, failed: 1} = summary} =
               Intake.import(scope, @user, fn _ -> :ok end)

      assert Intake.problem_text(summary) == "1 skill could not be saved."
    end

    test "a home stack that could not be saved is named, alone or after failed skills" do
      assert Intake.problem_text(%{failed: 0, home_stack_failed?: true}) ==
               "Your home stack could not be saved."

      assert Intake.problem_text(%{failed: 1, home_stack_failed?: true}) ==
               "1 skill could not be saved. Your home stack could not be saved."

      assert Intake.problem_text(%{failed: 0, home_stack_failed?: false}) == nil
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

    test "a GitHub row saves no years, while its evidence still names the repo span" do
      {:ok, learner} = Learners.create_learner()
      scope = Scope.for_learner(learner)
      Fx.stub()

      assert {:ok, %{added: 3}} = Intake.import(scope, @user, fn _ -> :ok end)

      for row <- Learners.list_profile(scope) do
        assert row.years == nil, "#{row.skill.name} saved repo span as years"
        assert row.evidence =~ ~r/\d+ repos? since \d{4}/
      end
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
