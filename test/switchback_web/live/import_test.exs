defmodule SwitchbackWeb.ImportTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Switchback.GitHubFixtures, as: Fx
  alias Switchback.Intake
  alias Switchback.Learners
  alias Switchback.Learners.{Learner, Scope}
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
      render_async(view)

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
      render_async(view)

      assert has_element?(view, "#import-error[role=alert]", "rate limited until 14:05 UTC")
      assert has_element?(view, "#github-import-submit", "Read GitHub")
      refute has_element?(view, "#github-import-submit[aria-busy=true]")

      view |> form("#add-skill-form", %{"add" => %{"q" => "Elixir"}}) |> render_submit()

      assert [%{skill_id: id, source: :manual}] = Learners.list_profile(scope)
      assert id == skills["Elixir"].id
      assert has_element?(view, "#skill-#{id}")
    end
  end

  describe "Start import" do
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

  describe "Intake.import/3" do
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
