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
    {:ok, _} = Learners.set_time_budget(scope, %{weekdays: [1, 2, 3, 4, 5, 6, 7]})

    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :role,
        title: "Backend developer, Elixir",
        skills: [%{skill_id: skill.id, target_level: 3}]
      })
  end

  describe "opening the app" do
    test "a learner with a goal lands on Progress check", %{
      conn: conn,
      scope: scope,
      skill: skill
    } do
      set_goal(scope, skill)

      assert redirected_to(get(conn, ~p"/")) == "/progress"

      {:ok, view, _html} = conn |> live(~p"/") |> follow_redirect(conn)
      assert has_element?(view, "#progress-heading")
      assert has_element?(view, "#done-today")
    end

    test "coming back on a day off lands on Progress check offering Study anyway", %{
      conn: conn,
      scope: scope,
      skill: skill
    } do
      set_goal(scope, skill)
      days = Enum.reject(1..7, &(&1 == Date.day_of_week(Clock.today())))
      {:ok, _} = Learners.set_time_budget(scope, %{weekdays: days})

      {:ok, view, _html} = conn |> live(~p"/") |> follow_redirect(conn)

      assert has_element?(view, "#study-anyway")
      refute has_element?(view, "#done-today")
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

    test "the popover keeps a hidden failure notice and a field holding the same link as the copy control",
         %{conn: conn, scope: scope, skill: skill} do
      set_goal(scope, skill)
      {:ok, view, _html} = live(conn, ~p"/progress")

      assert has_element?(view, "#account-wrap[phx-update=ignore]")
      assert has_element?(view, "#account-menu #copy-failed[role=alert][hidden]")

      [url] =
        view
        |> element("#copy-resume-link")
        |> render()
        |> LazyHTML.from_fragment()
        |> LazyHTML.attribute("data-url")

      [field] =
        view
        |> element("#resume-url-field")
        |> render()
        |> LazyHTML.from_fragment()
        |> LazyHTML.attribute("value")

      assert field == url
    end
  end

  describe "Start over" do
    test "the dialog starts on Cancel and posts a CSRF-protected delete", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/")

      assert has_element?(view, "dialog#start-over-dialog #start-over-cancel[autofocus]")

      assert has_element?(
               view,
               "form#start-over-form[action='/start-over'] input[name=_csrf_token]"
             )

      assert has_element?(view, "form#start-over-form input[name=_method][value=delete]")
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

      stored = Learners.get_learner(learner.id).last_seen_at
      assert DateTime.to_date(stored) == Clock.today()
    end
  end
end
