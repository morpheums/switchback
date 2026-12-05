defmodule SwitchbackWeb.ComingBackTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Switchback.{Clock, Learners, Paths, Repo}
  alias Switchback.Learners.{Learner, Scope}
  alias Switchback.Skills.Skill

  setup %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    scope = Scope.for_learner(learner)
    skill = Repo.insert!(%Skill{name: "Elixir", slug: "elixir", kind: :tool, base_hours: 10.0})

    %{
      conn: init_test_session(conn, %{"learner_id" => learner.id}),
      learner: learner,
      scope: scope,
      skill: skill
    }
  end

  defp set_goal(scope, skill) do
    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :role,
        title: "Backend developer, Elixir",
        skills: [%{skill_id: skill.id, target_level: 3}]
      })
  end

  describe "opening the app" do
    test "a learner with a goal lands on Progress check", %{conn: conn, scope: scope, skill: skill} do
      set_goal(scope, skill)

      assert redirected_to(get(conn, ~p"/")) == "/progress"

      {:ok, view, _html} = conn |> live(~p"/") |> follow_redirect(conn)
      assert has_element?(view, "#progress-heading")
      assert has_element?(view, "#done-today")
    end

    test "a learner without a goal sees Start", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/")
      assert has_element?(view, "#start-heading")
    end

    test "no cookie shows Start" do
      {:ok, view, _html} = live(build_conn(), ~p"/")
      assert has_element?(view, "#start-heading")
    end
  end

  describe "the account popover" do
    test "holds Copy resume link and Start over, anchored to the account button", %{
      conn: conn,
      scope: scope,
      skill: skill
    } do
      set_goal(scope, skill)
      {:ok, view, _html} = live(conn, ~p"/progress")

      assert has_element?(view, "button#account[popovertarget=account-menu]")
      assert has_element?(view, "#account-menu[popover]")
      assert has_element?(view, "#account-menu #copy-resume-link", "Copy resume link")
      assert has_element?(view, "#account-menu #start-over-open", "Start over")
    end

    test "the copy control carries a resume link that opens the same learner in a fresh browser",
         %{conn: conn, learner: learner, scope: scope, skill: skill} do
      set_goal(scope, skill)
      {:ok, view, _html} = live(conn, ~p"/progress")

      [url] =
        view
        |> element("#copy-resume-link")
        |> render()
        |> LazyHTML.from_fragment()
        |> LazyHTML.attribute("data-url")

      %URI{path: path, query: query} = URI.parse(url)
      assert path == "/resume"

      fresh = get(build_conn(), "#{path}?#{query}")
      assert redirected_to(fresh) == "/"
      assert get_session(fresh, "learner_id") == learner.id

      {:ok, landed, _html} = live(recycle(fresh), ~p"/progress")
      assert has_element?(landed, "#progress-heading")
    end

    test "the toast that confirms a copy says what to do with the link", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/")

      assert view |> element("#toast") |> render() =~
               "Resume link copied. Open it in another browser to pick up here."

      assert has_element?(view, "#toast[role=status]")
    end
  end

  describe "Start over" do
    test "is a native dialog with Cancel first and one danger action", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/")

      assert has_element?(view, "dialog#start-over-dialog[aria-labelledby=start-over-title]")
      assert has_element?(view, "#start-over-title", "Start over?")

      assert view |> element("#start-over-body") |> render() =~
               "This browser forgets your profile, goal, path and progress. Only your resume link can bring them back."

      assert has_element?(view, "#start-over-cancel[autofocus]", "Cancel")

      assert has_element?(
               view,
               "form#start-over-form[action='/start-over'] input[name=_csrf_token]"
             )

      assert has_element?(view, "form#start-over-form input[name=_method][value=delete]")
      assert has_element?(view, "#start-over-confirm[type=submit]", "Start over")
    end

    test "drops the browser's tie and keeps the data, so the resume link still works", %{
      conn: conn,
      learner: learner
    } do
      token = Learners.sign_resume_token(Scope.for_learner(learner), SwitchbackWeb.Endpoint)

      ended = post(conn, ~p"/start-over", %{"_method" => "delete"})
      assert redirected_to(ended) == "/"

      {:ok, view, _html} = live(recycle(ended), ~p"/")
      assert has_element?(view, "#start-heading")
      refute has_element?(view, "#account")

      assert Repo.get(Learner, learner.id)

      back = get(build_conn(), ~p"/resume?token=#{token}")
      assert get_session(back, "learner_id") == learner.id
    end
  end

  describe "an invalid resume link" do
    test "lands on Start with a closable alert bar under the shell", %{} do
      bad = get(build_conn(), ~p"/resume?token=not-a-token")
      {:ok, view, _html} = live(recycle(bad), ~p"/")

      assert has_element?(view, "#start-heading")
      assert has_element?(view, "#resume-bar[role=alert]")

      assert view |> element("#resume-bar") |> render() =~
               "Resume links last 180 days. You can start a new path here."

      assert has_element?(view, "#resume-bar b", "That resume link is no longer valid.")
      assert has_element?(view, "#resume-bar button#resume-bar-close[aria-label=Close]")

      view |> element("#resume-bar-close") |> render_click()
      refute has_element?(view, "#resume-bar")
    end

    test "is not shown on a plain visit to Start" do
      {:ok, view, _html} = live(build_conn(), ~p"/")
      refute has_element?(view, "#resume-bar")
    end
  end

  describe "coming back after a gap" do
    test "the since summary is the one Progress banner and counts from the last visit", %{
      conn: conn,
      scope: scope,
      skill: skill
    } do
      {:ok, learner} = Learners.set_time_budget(scope, %{weekdays: [1, 2, 3, 4, 5, 6, 7]})
      scope = Scope.for_learner(learner)
      set_goal(scope, skill)
      {:ok, _} = Paths.record_session(scope, Date.add(Clock.today(), -5))

      last_visit = Date.add(Clock.today(), -3)

      Repo.update_all(Learner,
        set: [last_seen_at: DateTime.new!(last_visit, ~T[09:00:00], "Etc/UTC")]
      )

      {:ok, view, _html} = live(conn, ~p"/progress")

      assert view |> element("#since-banner") |> render() =~ "the finish moved 2 study days."
      assert has_element?(view, "#since-banner h2", "Since")

      stored = Learners.get_learner(learner.id).last_seen_at
      assert DateTime.to_date(stored) == Clock.today()
    end
  end
end
