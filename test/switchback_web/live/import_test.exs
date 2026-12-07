defmodule SwitchbackWeb.ImportTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest
  import SwitchbackWeb.ImportHelpers

  alias Switchback.GitHubFixtures, as: Fx
  alias Switchback.Learners
  alias Switchback.Learners.Scope

  @moduletag :capture_log
  @user Fx.username()

  setup do
    %{skills: insert_skills()}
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
      assert_receive {:held, request}
      assert has_element?(view, "#github-import-submit[aria-busy=true]")
      assert has_element?(view, "#import-bar:not([value])")
      send(request, :release)
      render_async(view)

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
      render_async(view)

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
      render_async(view)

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
      render_async(view)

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
      render_async(view)

      assert has_element?(
               view,
               "#start-github-error",
               ~r/^\s*3 skills could not be saved\. Try again, or pick skills by hand\.\s*$/
             )

      refute has_element?(view, "#start-github-error", "No skills found")
      refute has_element?(view, "#start-cv-handoff[phx-trigger-action]")
    end
  end
end
