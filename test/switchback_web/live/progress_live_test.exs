defmodule SwitchbackWeb.ProgressLiveTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Switchback.{Clock, Learners, Paths}
  alias Switchback.Learners.Scope
  alias Switchback.Repo
  alias Switchback.Skills.{Prerequisite, Skill}

  setup %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    scope = Scope.for_learner(learner)

    skills =
      for name <- ["Elixir", "Phoenix", "OTP", "Docker"], into: %{} do
        slug = String.downcase(name)
        {name, Repo.insert!(%Skill{name: name, slug: slug, kind: :tool, base_hours: 10.0})}
      end

    Repo.insert!(%Prerequisite{
      skill_id: skills["Phoenix"].id,
      requires_id: skills["Elixir"].id,
      strength: :hard
    })

    %{
      conn: init_test_session(conn, %{"learner_id" => learner.id}),
      scope: scope,
      skills: skills
    }
  end

  defp set_goal(scope, skills) do
    {:ok, _} = Learners.set_time_budget(scope, %{weekdays: [1, 2, 3, 4, 5, 6, 7]})

    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :role,
        title: "Backend developer, Elixir",
        skills: for({_name, skill} <- skills, do: %{skill_id: skill.id, target_level: 3})
      })
  end

  defp study_every_day(scope) do
    {:ok, learner} = Learners.set_time_budget(scope, %{weekdays: [1, 2, 3, 4, 5, 6, 7]})
    Scope.for_learner(learner)
  end

  defp text(view, selector),
    do: view |> element(selector) |> render() |> LazyHTML.from_fragment() |> LazyHTML.text()

  defp order(view, selector, ids) do
    view
    |> element(selector)
    |> render()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query("[id]")
    |> LazyHTML.attribute("id")
    |> Enum.filter(&(&1 in ids))
  end

  defp use_up_planned_sessions(scope) do
    {:ok, %{planned_minutes: planned}} = Paths.session_state(scope, Clock.today())
    sessions = div(planned, scope.learner.minutes_per_day)

    for n <- 1..sessions//1 do
      {:ok, _} = Paths.record_session(scope, Date.add(Clock.today(), -n))
    end
  end

  describe "connected views" do
    setup %{scope: scope, skills: skills} do
      set_goal(scope, skills)
      {:ok, _} = Paths.record_session(scope, Clock.today())
      :ok
    end

    defp row_ids(view) do
      view
      |> render()
      |> LazyHTML.from_fragment()
      |> LazyHTML.query("#progress-table tbody tr")
      |> LazyHTML.attribute("data-skill")
    end

    test "a coach-logged session names the coach and shows its note", %{
      conn: conn,
      scope: scope
    } do
      {:ok, %{step: %{skill_id: id}}} = Paths.session_state(scope, Clock.today())

      {:ok, _} =
        Paths.record_minutes(scope, id, 20, Clock.today(),
          source: :coach,
          evidence: "<b>4 of 4</b> tests pass"
        )

      {:ok, view, _html} = live(conn, "/progress")

      assert text(view, "#session-source") =~ "by the coach"
      assert text(view, "#session-evidence") =~ "<b>4 of 4</b> tests pass"
    end

    test "an agent-logged session says by your coding agent, and a page-logged one by you", %{
      conn: conn,
      scope: scope
    } do
      {:ok, view, _html} = live(conn, "/progress")
      assert text(view, "#session-source") =~ "by you"
      refute has_element?(view, "#session-evidence")

      {:ok, %{step: %{skill_id: id}}} = Paths.session_state(scope, Clock.today())
      {:ok, _} = Paths.record_minutes(scope, id, 20, Clock.today(), source: :editor)
      {:ok, view, _html} = live(conn, "/progress")
      assert text(view, "#session-source") =~ "by your coding agent"
    end

    test "?step= takes the badge number and marks that step's bars and no others", %{conn: conn} do
      {:ok, plain, _html} = live(conn, ~p"/progress")
      [first, second | _] = row_ids(plain)
      assert has_element?(plain, "#done-bar-#{first}")
      refute has_element?(plain, "#progress-table [data-pinned]")

      {:ok, view, _html} = live(conn, ~p"/progress?step=1")
      assert has_element?(view, "#planned-bar-#{first}[data-pinned]")
      assert has_element?(view, "#done-bar-#{first}[data-pinned]")
      refute has_element?(view, "#planned-bar-#{second}[data-pinned]")
      assert has_element?(view, "#pin-#{first}[aria-pressed=true]")
      assert has_element?(view, "#pin-#{second}[aria-pressed=false]")
    end

    test "clicking a step pins it in the URL and a second click clears it", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/progress")
      [first, second | _] = row_ids(view)

      view |> element("#pin-#{second}") |> render_click()
      assert_patch(view, ~p"/progress?step=2")
      assert has_element?(view, "#planned-bar-#{second}[data-pinned]")
      refute has_element?(view, "#planned-bar-#{first}[data-pinned]")

      view |> element("#pin-#{second}") |> render_click()
      assert_patch(view, ~p"/progress")
      refute has_element?(view, "#progress-table [data-pinned]")
    end

    test "a step number that is not on the path says so and marks nothing", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/progress?step=99")
      assert has_element?(view, "#step-missing", "No step 99")
      refute has_element?(view, "#progress-table [data-pinned]")
    end
  end

  describe "before a path exists" do
    test "the bare head points at the Learning path", %{conn: conn} do
      {:ok, view, _html} = live(conn, "/progress")

      refute has_element?(view, "#chapter h1 ~ *")
      assert has_element?(view, "#continue-field-title", "Next: your learning path")
      assert has_element?(view, "#to-path", "Open Learning path")
    end

    test "a goal with no skills yet offers no session to log", %{conn: conn, scope: scope} do
      {:ok, _} = Learners.set_goal(scope, %{kind: :project, title: "Ship it", skills: []})

      {:ok, view, _html} = live(conn, "/progress")

      assert has_element?(view, "#continue-field #to-path")
      refute has_element?(view, "#done-today")
      refute has_element?(view, "#done-early")
    end
  end

  describe "today's session" do
    setup %{scope: scope, skills: skills} do
      set_goal(scope, skills)
      :ok
    end

    test "the continue field holds the Today line and Done for today; the session card holds I've finished, then Connect before Open in VS Code in its head",
         %{conn: conn} do
      {:ok, view, _html} = live(conn, "/progress")

      assert has_element?(view, "#continue-field-title", "Today: Elixir, session 1 of")
      assert has_element?(view, "#continue-field #done-today", "Done for today")
      refute has_element?(view, "#continue-field #done-early")
      refute has_element?(view, "#continue-field #open-in-vscode")
      assert has_element?(view, "#session-card #done-early", "I've finished Elixir")
      assert has_element?(view, ~s(#session-card #open-in-vscode[aria-describedby="vscode-help"]))
      refute has_element?(view, "#vscode-help button")
      assert has_element?(view, "#session-card-title ~ div #vscode-connect")
      refute has_element?(view, "#session-card-title ~ div #done-early")

      assert order(view, "#session-card", ~w(vscode-connect open-in-vscode done-early)) ==
               ~w(vscode-connect open-in-vscode done-early)
    end

    test "time logged by the coding agent updates the open page without a reload",
         %{conn: conn, scope: scope, skills: skills} do
      {:ok, view, _html} = live(conn, "/progress")
      assert has_element?(view, "#done-today")

      {:ok, _} =
        Paths.record_minutes(scope, skills["Elixir"].id, 20, Clock.today(), source: :editor)

      refute has_element?(view, "#done-today")
    end

    test "Open in VS Code shows the unmodified VS Code icon as a static image, and no external-link icon",
         %{conn: conn} do
      {:ok, view, _html} = live(conn, "/progress")

      assert has_element?(view, ~s(#open-in-vscode img[src="/images/vscode.svg"][alt=""]))

      refute has_element?(
               view,
               "#open-in-vscode svg, #open-in-vscode .hero-arrow-top-right-on-square"
             )
    end

    test "Open in VS Code types in the prompt the Connect dialog names, and carries nothing else",
         %{conn: conn} do
      {:ok, view, _html} = live(conn, "/progress")
      href = "vscode://anthropic.claude-code/open?prompt=%2Fmcp__switchback__today"

      assert has_element?(view, ~s(#open-in-vscode[href="#{href}"]), "Open in VS Code")
      %{"prompt" => prompt} = href |> URI.parse() |> Map.fetch!(:query) |> URI.decode_query()
      assert has_element?(view, "#agent-connect-prompt code", prompt)
    end

    test "day one shows today's session in place of the chart, and the chart follows a logged session",
         %{conn: conn, scope: scope} do
      {:ok, view, _html} = live(conn, "/progress")

      assert has_element?(view, "#session-card")
      assert has_element?(view, "#session-covers")
      assert has_element?(view, "#session-why")
      assert has_element?(view, "#session-time")
      refute has_element?(view, "#progress-card")
      refute has_element?(view, "#progress-table")

      {:ok, _} = Paths.record_session(scope, Clock.today())
      {:ok, view, _html} = live(conn, "/progress")

      assert has_element?(view, "#session-card")
      assert has_element?(view, "#session-card-done")
      assert has_element?(view, "#progress-card #progress-table")
    end

    test "what it covers names the level being reached from the rubric", %{conn: conn} do
      {:ok, view, _html} = live(conn, "/progress")
      depth = Enum.find(Switchback.Skills.Rubric.levels(), &(&1.level == 3)).depth

      assert has_element?(view, "#session-covers[data-from='0'][data-to='3']")
      assert text(view, "#session-covers") =~ depth
    end

    test "the Time row carries the Estimate chip only for an estimated level", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      {:ok, view, _html} = live(conn, "/progress")
      refute has_element?(view, "#session-time [data-estimate]")

      Learners.put_profile_skill(scope, %{skill_id: skills["Elixir"].id, level: 1})
      {:ok, view, _html} = live(conn, "/progress")
      assert has_element?(view, "#session-time [data-estimate]")

      Learners.put_profile_skill(scope, %{skill_id: skills["Elixir"].id, level: 1}, confirm: true)
      {:ok, view, _html} = live(conn, "/progress")
      refute has_element?(view, "#session-time [data-estimate]")
    end

    test "a row whose step a known skill shortens carries the interchange ring, and the key says so",
         %{conn: conn, scope: scope, skills: skills} do
      Learners.put_profile_skill(scope, %{skill_id: skills["Docker"].id, level: 3}, confirm: true)

      Repo.insert!(%Switchback.Skills.Transfer{
        from_id: skills["Docker"].id,
        to_id: skills["Phoenix"].id,
        percent: 40
      })

      {:ok, _} = Paths.record_session(scope, Clock.today())
      {:ok, view, _html} = live(conn, "/progress")

      assert has_element?(view, "#progress-row-#{skills["Phoenix"].id} [data-interchange]")
      refute has_element?(view, "#progress-row-#{skills["OTP"].id} [data-interchange]")
      assert has_element?(view, "#progress-key [data-interchange]")
    end

    test "day one's week strip starts today and shows planned and off days, none missed",
         %{conn: conn} do
      {:ok, view, _html} = live(conn, "/progress")

      assert has_element?(view, "#week-strip li:first-child[data-state=today]")
      assert has_element?(view, "#week-strip li[data-state=planned]")
      refute has_element?(view, "#week-strip li[data-state=missed]")
      refute has_element?(view, "#week-key li[data-state=missed]")
      assert has_element?(view, "#week-key li[data-state=today]")
      assert has_element?(view, "#last-week")
    end

    test "the week strip, its count, the milestone and the finish sit in their own This week card below Today's session",
         %{conn: conn} do
      {:ok, view, _html} = live(conn, "/progress")

      refute has_element?(view, "#chapter #week-strip")
      assert has_element?(view, "#week-card #week-title", "This week")

      for id <- ~w(week-strip week-key last-week milestone week-finish),
          do: assert(has_element?(view, "#week-card ##{id}"), id)

      assert has_element?(view, "#week-finish", "On plan, finish")
      assert has_element?(view, "#session-card + #week-card")
    end

    test "Ctrl+Enter logs the session, through the hook on the page", %{conn: conn, scope: scope} do
      {:ok, view, _html} = live(conn, "/progress")

      assert has_element?(view, "#done-key[phx-hook]")
      assert has_element?(view, "#done-today[aria-keyshortcuts='Control+Enter']")

      view |> element("#done-key") |> render_hook("log_session", %{})

      assert has_element?(view, "#session-logged")
      assert has_element?(view, "#session-note")
      refute has_element?(view, "#done-key")
      assert {:ok, %{logged_today?: true}} = Paths.session_state(scope, Clock.today())
    end

    test "on a day off it says so, names the next session and offers Study anyway", %{
      conn: conn,
      scope: scope
    } do
      today = Clock.today()
      days = Enum.reject(1..7, &(&1 == Date.day_of_week(today)))
      {:ok, _} = Learners.set_time_budget(scope, %{weekdays: days})
      next = Calendar.strftime(Date.add(today, 1), "%a %-d %b")

      {:ok, view, _html} = live(conn, "/progress")

      assert text(view, "#continue-field-title") =~ "Day off today. Next session #{next}"
      refute has_element?(view, "#done-today")
      refute has_element?(view, "#open-in-vscode")
      assert has_element?(view, "#study-anyway", "Study anyway")

      view |> element("#study-anyway") |> render_click()

      assert has_element?(view, "#session-logged")
      assert {:ok, %{logged_today?: true}} = Paths.session_state(scope, Clock.today())
    end

    test "once the first step is done, the field and the card's early finish name the step the learner is on",
         %{conn: conn, scope: scope} do
      {:ok, plan} = Paths.current(scope)
      [first, second | _] = Paths.path_steps(plan)
      {:ok, _} = Paths.complete_step(scope, first.step.skill_id)

      {:ok, view, _html} = live(conn, "/progress")

      assert has_element?(view, "#continue-field-title", "Today: #{second.step.skill_name}")
      assert has_element?(view, "#done-early", "I've finished #{second.step.skill_name}")
    end

    test "a second Done for today click leaves one session row", %{conn: conn, scope: scope} do
      {:ok, view, _html} = live(conn, "/progress")
      render_click(view, "log_session", %{})
      render_click(view, "log_session", %{})

      assert Repo.aggregate(Switchback.Paths.SessionLog, :count) == 1
      assert {:ok, %{logged_today?: true}} = Paths.session_state(scope, Clock.today())
    end

    test "Done for today logs a session, says when the next one is, and Undo takes it back",
         %{conn: conn, scope: scope} do
      {:ok, view, _html} = live(conn, "/progress")

      view |> element("#done-today") |> render_click()

      assert text(view, "#session-logged") =~ "Logged: Elixir, session 1 of"
      assert text(view, "#session-logged") =~ "Next session"
      assert {:ok, %{logged_today?: true}} = Paths.session_state(scope, Clock.today())
      refute has_element?(view, "#done-today")
      refute has_element?(view, "#open-in-vscode")

      view |> element("#undo-session") |> render_click()

      assert has_element?(view, "#done-today")
      refute has_element?(view, "#session-logged")

      assert {:ok, %{logged_today?: false, logged_minutes: 0}} =
               Paths.session_state(scope, Clock.today())
    end

    test "the done-against-planned table is a real table with a row per step", %{
      conn: conn,
      scope: scope
    } do
      {:ok, _} = Paths.record_session(scope, Clock.today())
      {:ok, view, _html} = live(conn, "/progress")

      assert has_element?(view, "table#progress-table caption")
      assert has_element?(view, "#progress-table th[data-col=done]")
      assert has_element?(view, "#progress-table th[data-col=planned]")
      refute has_element?(view, "#progress-table th[data-col=behind]")
      assert has_element?(view, "#progress-table th[scope=col]:nth-child(4):last-child")
      assert has_element?(view, "#progress-table tbody tr", "Elixir")
      assert has_element?(view, "#progress-table tbody tr", "Phoenix")
    end

    test "today's line ends at the next stop, and at the finish once the last step is today's",
         %{conn: conn, scope: scope} do
      {:ok, view, _html} = live(conn, "/progress")

      assert text(view, "#session-card #next-step") =~ "Phoenix"
      assert has_element?(view, "#session-card #see-path", "See the whole path")
      refute has_element?(view, "#session-finish")

      {:ok, plan} = Paths.current(scope)

      for slot <- plan |> Paths.path_steps() |> Enum.drop(-1),
          do: {:ok, _} = Paths.complete_step(scope, slot.step.skill_id)

      {:ok, view, _html} = live(conn, "/progress")

      assert text(view, "#session-card #session-finish") =~ "finish"
      refute has_element?(view, "#next-step")
    end

    test "a save that cannot happen says nothing changed and offers Try again",
         %{conn: conn, scope: scope, skills: skills} do
      {:ok, view, _html} = live(conn, "/progress")

      for name <- ["Elixir", "Phoenix", "OTP", "Docker"],
          do: Paths.complete_step(scope, skills[name].id)

      view |> element("#done-today") |> render_click()

      assert text(view, "#session-error") =~ "Could not save. Nothing changed."
      assert has_element?(view, "#session-error[role=alert]")
      assert has_element?(view, "#retry-session", "Try again")
    end

    test "an Undo that finds no step left says so instead of failing silently",
         %{conn: conn, scope: scope, skills: skills} do
      {:ok, view, _html} = live(conn, "/progress")
      view |> element("#done-today") |> render_click()

      for name <- ["Elixir", "Phoenix", "OTP", "Docker"],
          do: Paths.complete_step(scope, skills[name].id)

      view |> element("#undo-session") |> render_click()

      assert has_element?(view, "#progress-action-error[role=alert]", "Nothing changed")
      refute has_element?(view, "#flash-error")
    end

    test "Done with a step on a page whose path has finished says so", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      for name <- ["Elixir", "Phoenix", "OTP", "Docker"],
          do: Paths.complete_step(scope, skills[name].id)

      {:ok, view, _html} = live(conn, "/progress")
      render_click(view, "complete_step", %{})

      assert has_element?(view, "#progress-action-error[role=alert]", "Nothing changed")
    end
  end

  describe "done, or need more?" do
    setup %{scope: scope, skills: skills} do
      set_goal(scope, skills)
      use_up_planned_sessions(scope)
      :ok
    end

    test "asks once the planned sessions are used", %{conn: conn} do
      {:ok, view, _html} = live(conn, "/progress")

      assert has_element?(view, "#done-or-more-title", "Done with Elixir, or need more?")
      assert has_element?(view, "#done-with-step", "Done with Elixir")
      assert has_element?(view, "#need-more", "Need more time")

      assert order(view, "#done-or-more", ~w(need-more done-with-step)) ==
               ~w(need-more done-with-step)
    end

    test "Need more time keeps Elixir going", %{conn: conn} do
      {:ok, view, _html} = live(conn, "/progress")

      view |> element("#need-more") |> render_click()

      refute has_element?(view, "#done-or-more")
      assert has_element?(view, "#continue-field-title", "Today: Elixir")
      assert has_element?(view, "#done-today")
    end

    test "Done with Elixir raises the profile and moves on to Phoenix",
         %{conn: conn, scope: scope, skills: skills} do
      {:ok, view, _html} = live(conn, "/progress")

      view |> element("#done-with-step") |> render_click()

      assert text(view, "#step-completed") =~ "Elixir is now level 3 in your Skill profile."
      assert has_element?(view, "#continue-field-title", "Today: Phoenix, session 1 of")

      assert Enum.any?(
               Learners.list_profile(scope),
               &(&1.skill_id == skills["Elixir"].id and &1.level == 3)
             )
    end
  end

  describe "done early" do
    setup %{scope: scope, skills: skills} do
      set_goal(scope, skills)
      :ok
    end

    test "asks inline in Today's session, as a title and three facts, and Cancel leaves it", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      {:ok, view, _html} = live(conn, "/progress")

      view |> element("#done-early") |> render_click()

      assert has_element?(view, "#session-card #confirm-early[role=group]")
      refute has_element?(view, "#continue-field #confirm-early")
      refute has_element?(view, "#done-early")
      assert has_element?(view, "#session-card #vscode-connect")
      assert has_element?(view, "#session-card #open-in-vscode")

      assert has_element?(
               view,
               ~s(#confirm-early[aria-labelledby="confirm-early-title"])
             )

      assert text(view, "#confirm-early-title") =~ "Mark Elixir done?"
      assert text(view, "#confirm-sessions") =~ ~r/\d+ left drop out\.\s+Phoenix starts today\./
      assert text(view, "#confirm-profile") =~ "Elixir at level 3"
      assert text(view, "#confirm-undo") =~ "You can undo it."
      assert has_element?(view, "#confirm-done", "Mark Elixir done")

      assert order(
               view,
               "#confirm-early",
               ~w(confirm-early-title confirm-sessions confirm-finish confirm-profile confirm-undo cancel-early confirm-done)
             ) ==
               ~w(confirm-early-title confirm-sessions confirm-finish confirm-profile confirm-undo cancel-early confirm-done)

      {:ok, now} = Paths.current(scope)
      {:ok, later} = Paths.preview_completion(scope, skills["Elixir"].id)
      finish = text(view, "#confirm-finish")

      assert finish =~ SwitchbackWeb.Format.weekday_date(now.finish_date, Clock.today())
      assert finish =~ SwitchbackWeb.Format.weekday_date(later.finish_date, Clock.today())

      assert has_element?(
               view,
               "#confirm-early[data-from='#{now.finish_date}'][data-to='#{later.finish_date}']"
             )

      assert Date.compare(later.finish_date, now.finish_date) == :lt

      view |> element("#cancel-early") |> render_click()

      assert has_element?(view, "#done-early")
      assert_push_event(view, "sb:focus", %{to: "#done-early"})
      refute has_element?(view, "#confirm-early")
      assert Learners.list_profile(scope) |> Enum.all?(&(&1.level < 3))
    end

    test "while the question is open the continue field shows only its status line", %{
      conn: conn
    } do
      {:ok, view, _html} = live(conn, "/progress")

      view |> element("#done-early") |> render_click()

      assert has_element?(view, "#continue-field-title", "Today: Elixir, session 1 of")
      refute has_element?(view, "#continue-field button")
      refute has_element?(view, "#done-today")
      refute has_element?(view, "#done-hint")

      view |> element("#cancel-early") |> render_click()

      assert has_element?(view, "#continue-field #done-today")
    end

    test "focus goes to the question's title, and Escape cancels it and hands focus back", %{
      conn: conn
    } do
      {:ok, view, _html} = live(conn, "/progress")

      view |> element("#done-early") |> render_click()

      assert_push_event(view, "sb:focus", %{to: "#confirm-early-title"})
      assert has_element?(view, ~s(#confirm-early-title[tabindex="-1"]))

      for id <- ~w(confirm-early-title cancel-early confirm-done),
          do: assert(has_element?(view, ~s(##{id}[phx-keydown="cancel_early"][phx-key="Escape"])))

      view |> element("#confirm-early-title") |> render_keydown(%{"key" => "Escape"})

      refute has_element?(view, "#confirm-early")
      assert has_element?(view, "#done-early")
      assert_push_event(view, "sb:focus", %{to: "#done-early"})
    end

    test "after Mark done, the completed line is announced and focus lands on its Undo", %{
      conn: conn
    } do
      {:ok, view, _html} = live(conn, "/progress")

      assert has_element?(view, ~s(#step-completed-status[role="status"]))

      view |> element("#done-early") |> render_click()
      view |> element("#confirm-done") |> render_click()

      assert has_element?(view, ~s(#step-completed-status[role="status"] #step-completed))
      assert has_element?(view, "#step-completed #undo-complete")
      assert_push_event(view, "sb:focus", %{to: "#undo-complete"})
    end

    test "asking to finish a step that has left the path says so and opens no confirm", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      {:ok, view, _html} = live(conn, "/progress")

      {:ok, _} =
        Learners.set_goal(scope, %{
          kind: :role,
          title: "Docker only",
          skills: [%{skill_id: skills["Docker"].id, target_level: 3}]
        })

      view |> element("#done-early") |> render_click()

      assert has_element?(
               view,
               "#progress-action-error[role=alert]",
               "That step has already changed"
             )

      refute has_element?(view, "#confirm-early")
    end

    test "confirming saves, shows the next step and the path-changed banner", %{conn: conn} do
      {:ok, view, _html} = live(conn, "/progress")

      view |> element("#done-early") |> render_click()
      view |> element("#confirm-done") |> render_click()

      assert text(view, "#step-completed") =~ "Elixir is now level 3 in your Skill profile."
      assert has_element?(view, "#continue-field-title", "Today: Phoenix, session 1 of")
      assert has_element?(view, "#path-banner h2", "Your path changed.")
      assert has_element?(view, "#step-completed #undo-complete")

      view |> element("#banner-toggle") |> render_click()
      assert has_element?(view, "#banner-more")

      view |> element("#banner-dismiss") |> render_click()
      refute has_element?(view, "#path-banner")
    end
  end

  describe "undoing a step marked done early" do
    setup %{scope: scope, skills: skills} do
      set_goal(scope, skills)
      :ok
    end

    test "Undo puts the profile and the step back", %{conn: conn, scope: scope, skills: skills} do
      {:ok, view, _html} = live(conn, "/progress")
      view |> element("#done-early") |> render_click()
      view |> element("#confirm-done") |> render_click()

      assert Enum.any?(Learners.list_profile(scope), &(&1.skill_id == skills["Elixir"].id))

      view |> element("#undo-complete") |> render_click()

      refute has_element?(view, "#step-completed")
      assert has_element?(view, "#continue-field-title", "Today: Elixir")
      refute Enum.any?(Learners.list_profile(scope), &(&1.skill_id == skills["Elixir"].id))
    end
  end

  describe "coming back after missed days" do
    setup %{scope: scope, skills: skills} do
      scope = study_every_day(scope)
      set_goal(scope, skills)
      {:ok, _} = Paths.record_session(scope, Date.add(Clock.today(), -3))
      %{scope: scope}
    end

    test "says what was missed and that nothing is lost; OK hides it", %{conn: conn} do
      {:ok, view, _html} = live(conn, "/progress")

      assert has_element?(view, "#since-banner h2", "Since")
      assert text(view, "#since-banner") =~ "Nothing is lost: the finish moved 2 study days."

      view |> element("#since-ok") |> render_click()

      refute has_element?(view, "#since-banner")
    end

    test "the week strip marks each day done, missed, off or today", %{conn: conn} do
      {:ok, view, _html} = live(conn, "/progress")

      assert has_element?(view, "#week-strip li[data-state=today]")
      assert has_element?(view, "#week-strip li[data-state=done]")
      assert has_element?(view, "#week-strip li[data-state=missed]")
    end
  end

  describe "the whole path finished" do
    test "says so with no button", %{conn: conn, scope: scope, skills: skills} do
      set_goal(scope, skills)
      {:ok, _} = Paths.record_session(scope, Date.add(Clock.today(), -1))

      for name <- ["Elixir", "Phoenix", "OTP", "Docker"],
          do: Paths.complete_step(scope, skills[name].id)

      {:ok, view, _html} = live(conn, "/progress")

      assert text(view, "#finished-title") =~ "All steps done. Finished"
      assert text(view, "#progress-card #finished-line") =~ "4 steps"
      refute has_element?(view, "#done-today")
      refute has_element?(view, "#done-early")
    end
  end

  describe "live updates" do
    setup %{scope: scope, skills: skills} do
      set_goal(scope, skills)
      :ok
    end

    test "a move made on Learning path reaches an open Progress check",
         %{conn: conn, scope: scope, skills: skills} do
      {:ok, progress, _html} = live(conn, "/progress")
      {:ok, path, _html} = live(conn, "/path")
      refute has_element?(progress, "#path-banner")

      id = skills["Docker"].id
      {:ok, plan} = Paths.current(scope)
      assert Enum.find(plan.steps, &(&1.skill_id == id)).position > 1

      path |> element("#open-#{id}") |> render_click()
      path |> element("#move-up-#{id}") |> render_click()

      assert has_element?(progress, "#path-banner h2", "Your path changed.")
    end

    test "a change reaches an open Gap analysis", %{conn: conn, scope: scope, skills: skills} do
      {:ok, gap, _html} = live(conn, "/gap")
      assert has_element?(gap, "#gap-row-#{skills["Docker"].id}")

      {:ok, _} = Learners.remove_goal_skill(scope, skills["Docker"].id)
      {:ok, _} = Paths.current_with_version(scope)

      refute has_element?(gap, "#gap-row-#{skills["Docker"].id}")
    end

    test "a change reaches an open Learning path", %{conn: conn, scope: scope, skills: skills} do
      {:ok, path, _html} = live(conn, "/path")
      assert has_element?(path, "#step-#{skills["Docker"].id}")

      {:ok, _} = Learners.remove_goal_skill(scope, skills["Docker"].id)
      {:ok, _} = Paths.current_with_version(scope)

      refute has_element?(path, "#step-#{skills["Docker"].id}")
    end
  end

  test "a goal the coach sets elsewhere updates the open page", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    {:ok, view, _html} = live(conn, ~p"/progress")
    assert has_element?(view, "#continue-field #to-path")

    {:ok, _} =
      Switchback.Coach.Tools.dispatch(scope, "set_goal", %{
        "kind" => "project",
        "title" => "Ship the API",
        "skills" => [%{"skill_id" => skills["Phoenix"].id, "target_level" => 3}]
      })

    refute has_element?(view, "#continue-field #to-path")
    assert has_element?(view, "#session-card")
  end
end
