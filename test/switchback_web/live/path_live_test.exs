defmodule SwitchbackWeb.PathLiveTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Switchback.{Learners, Paths}
  alias Switchback.Learners.Scope
  alias Switchback.Repo
  alias Switchback.Skills.{Prerequisite, Skill, Transfer}

  setup %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    scope = Scope.for_learner(learner)

    skills =
      for name <- ["Elixir", "Phoenix", "OTP", "RabbitMQ", "Docker"], into: %{} do
        slug = String.downcase(name)
        {name, Repo.insert!(%Skill{name: name, slug: slug, kind: :tool, base_hours: 10.0})}
      end

    Repo.insert!(%Prerequisite{
      skill_id: skills["Phoenix"].id,
      requires_id: skills["Elixir"].id,
      strength: :hard
    })

    Repo.insert!(%Prerequisite{
      skill_id: skills["RabbitMQ"].id,
      requires_id: skills["OTP"].id,
      strength: :recommended
    })

    %{
      conn: init_test_session(conn, %{"learner_id" => learner.id}),
      scope: scope,
      skills: skills
    }
  end

  defp set_goal(scope, skills, rows \\ nil) do
    rows = rows || for name <- Map.keys(skills), do: {name, 3}

    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :role,
        title: "Backend developer, Elixir",
        skills: for({name, level} <- rows, do: %{skill_id: skills[name].id, target_level: level})
      })
  end

  defp step_ids(view) do
    view
    |> render()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query("#steps-table tbody[id^=step-]")
    |> LazyHTML.attribute("id")
    |> Enum.map(&(&1 |> String.replace_prefix("step-", "") |> String.to_integer()))
  end

  defp finish_text(view), do: view |> element("#finish-date") |> render() |> text()

  defp text(html), do: html |> LazyHTML.from_fragment() |> LazyHTML.text() |> String.trim()

  describe "the page" do
    test "without a learner it goes back to the start page" do
      assert {:error, {:redirect, %{to: "/"}}} = live(build_conn(), ~p"/path")
    end

    test "without a goal the bare head leads to Goal", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/path")

      refute has_element?(view, "#chapter h1 ~ *")
      assert has_element?(view, "#continue-field-title", "Next: choose a goal")
      assert has_element?(view, "#continue-field #to-goal[href='/goal']")
      refute has_element?(view, "#steps-table")
    end

    test "with nothing to learn the bare head asks to raise a target", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills, [{"Docker", 2}])
      Learners.put_profile_skill(scope, %{skill_id: skills["Docker"].id, level: 3})

      {:ok, view, _html} = live(conn, ~p"/path")

      refute has_element?(view, "#chapter h1 ~ *")
      assert has_element?(view, "#continue-field-title", "First: raise a target")

      refute has_element?(view, "#steps-table")
    end

    test "the finish line sits in the route's head, with no space before a colon and minutes kept with their number",
         %{conn: conn, scope: scope, skills: skills} do
      set_goal(scope, skills)
      {:ok, view, _html} = live(conn, ~p"/path")

      refute has_element?(view, "#chapter #path-lede")
      assert has_element?(view, "#steps-section #steps-heading ~ #path-lede #finish-date")

      text =
        view |> element("#path-lede") |> render() |> LazyHTML.from_fragment() |> LazyHTML.text()

      refute text =~ ~r/[\s\x{00A0}][.:]/u
      assert text =~ ~r/Finish\s.+\sat 20\x{00A0}minutes a day/su
    end

    test "lists the steps in order with hours, sessions and the reason", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      {:ok, plan} = Paths.current(scope)
      {:ok, view, _html} = live(conn, ~p"/path")

      assert step_ids(view) == Enum.map(plan.steps, & &1.skill_id)
      assert has_element?(view, "#steps-total", "In all #{plan.total_hours}\u00A0h")

      [first | _] = plan.steps
      assert has_element?(view, "#step-#{first.skill_id}[data-current]")

      level = view |> element("#step-#{first.skill_id} [data-level]") |> render() |> text()
      assert level =~ ~r/^#{first.held_level}\s*→\s*to\s*#{first.target_level}$/

      assert has_element?(
               view,
               "#step-#{first.skill_id} [data-hours]",
               "#{plan.estimates[first.skill_id].total} h"
             )
    end

    test "a date shows its year only when it is not this year's", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      long = Repo.insert!(%Skill{name: "Kotlin", slug: "kotlin", kind: :tool, base_hours: 400.0})

      {:ok, _} =
        Learners.set_goal(scope, %{
          kind: :role,
          title: "Backend developer, Elixir",
          skills: [
            %{skill_id: skills["Elixir"].id, target_level: 3},
            %{skill_id: long.id, target_level: 3}
          ]
        })

      {:ok, plan} = Paths.current(scope)
      {:ok, view, _html} = live(conn, ~p"/path")
      this_year = Switchback.Clock.today().year
      slots = Paths.path_steps(plan)
      shows_year? = &(&1 =~ ~r/\b20\d\d\b/)

      assert Enum.any?(slots, &(&1.step.skill_id == long.id and &1.end_date.year != this_year))

      for slot <- slots do
        dates = view |> element("#step-#{slot.step.skill_id} [data-dates]") |> render() |> text()

        assert shows_year?.(dates) ==
                 Enum.any?([slot.start_date, slot.end_date], &(&1.year != this_year))
      end

      assert shows_year?.(finish_text(view)) == (plan.finish_date.year != this_year)

      assert shows_year?.(view |> element("#steps-terminus") |> render() |> text()) ==
               (plan.finish_date.year != this_year)
    end

    test "the line ends at a terminus that names the finish date", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      {:ok, plan} = Paths.current(scope)
      {:ok, view, _html} = live(conn, ~p"/path")

      finish = SwitchbackWeb.Format.weekday_date(plan.finish_date, Switchback.Clock.today())
      assert has_element?(view, "#steps-table tfoot #steps-terminus", finish)
    end

    test "each station carries its status, and only today's step is you-are-here", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      {:ok, plan} = Paths.current(scope)
      {:ok, view, _html} = live(conn, ~p"/path")
      [first | rest] = plan.steps

      assert has_element?(view, "#step-#{first.skill_id} [data-station][data-here]")
      assert has_element?(view, "#steps-table [data-station][data-status=learn]")

      for step <- rest do
        refute has_element?(view, "#step-#{step.skill_id} [data-here]")
      end
    end

    test "only the current step says Today", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      {:ok, plan} = Paths.current(scope)
      {:ok, view, _html} = live(conn, ~p"/path")

      [first | _] = plan.steps
      assert has_element?(view, "#step-#{first.skill_id} #today-tag", ~r/today/)

      assert view
             |> render()
             |> LazyHTML.from_fragment()
             |> LazyHTML.query("#today-tag")
             |> Enum.count() == 1
    end

    test "the continue field goes to today's session, which is logged on Progress check", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      {:ok, _} = Learners.set_time_budget(scope, %{weekdays: [1, 2, 3, 4, 5, 6, 7]})
      {:ok, view, _html} = live(conn, ~p"/path")

      assert has_element?(view, "section#continue-field #to-progress")
      refute has_element?(view, "#done-today")

      view |> element("#to-progress") |> render_click()
      assert_redirect(view, ~p"/progress")
    end

    test "on a day off the field still goes to Progress check, with no Study anyway", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      today = Switchback.Clock.today()
      days = Enum.reject(1..7, &(&1 == Date.day_of_week(today)))
      {:ok, _} = Learners.set_time_budget(scope, %{weekdays: days})
      {:ok, view, _html} = live(conn, ~p"/path")

      assert has_element?(view, "#continue-field-title", "Day off today")
      assert has_element?(view, "#to-progress")
      refute has_element?(view, "#study-anyway")
    end
  end

  describe "the route card" do
    test "comes before the schedule, and its key names only the families in use", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      {:ok, view, html} = live(conn, ~p"/path")

      {route, _} = :binary.match(html, "id=\"steps-section\"")
      {schedule, _} = :binary.match(html, "id=\"schedule-card\"")
      assert route < schedule

      assert has_element?(view, "#steps-section #route-key [data-family=tool]")
      refute has_element?(view, "#route-key [data-family=language]")
      assert has_element?(view, "#route-key [data-here]")
      refute has_element?(view, "#route-key [data-interchange]")
    end

    test "the key adds the interchange entry once a known skill shortens a step", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills, [{"Phoenix", 3}, {"Elixir", 3}])
      Learners.put_profile_skill(scope, %{skill_id: skills["Docker"].id, level: 3})

      Repo.insert!(%Transfer{
        from_id: skills["Docker"].id,
        to_id: skills["Phoenix"].id,
        percent: 40
      })

      {:ok, view, _html} = live(conn, ~p"/path")
      assert has_element?(view, "#route-key [data-interchange]")
    end

    test "each step's sub line carries its session count", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      {:ok, plan} = Paths.current(scope)
      {:ok, view, _html} = live(conn, ~p"/path")

      for slot <- tl(Paths.path_steps(plan)) do
        sub = view |> element("#step-#{slot.step.skill_id} [data-part=sub]") |> render() |> text()
        assert sub =~ "#{slot.sessions} session"
      end
    end

    test "a known skill whose credit rounds to no hours saves less than an hour, never 0 h", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills, [{"Elixir", 1}])
      Learners.put_profile_skill(scope, %{skill_id: skills["Docker"].id, level: 3})

      Repo.insert!(%Transfer{
        from_id: skills["Docker"].id,
        to_id: skills["Elixir"].id,
        percent: 40
      })

      {:ok, view, _html} = live(conn, ~p"/path")
      sub = view |> element("#step-#{skills["Elixir"].id} [data-part=sub]") |> render() |> text()
      sub = String.replace(sub, ~r/\s+/, " ")

      assert sub =~ "Docker saves less than an hour"
      refute sub =~ "0 h"
    end

    test "today's step counts its session out of the planned ones", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      {:ok, plan} = Paths.current(scope)
      %{session: session} = Paths.today(scope, Switchback.Clock.today(), plan)
      first = hd(Paths.path_steps(plan)).step.skill_id
      {:ok, view, _html} = live(conn, ~p"/path")

      assert has_element?(
               view,
               "#step-#{first} #today-tag[data-session='#{session.number}'][data-of='#{session.planned}']"
             )

      assert view
             |> render()
             |> LazyHTML.from_fragment()
             |> LazyHTML.query("[data-of]")
             |> Enum.count() == 1
    end

    test "a held level that is an estimate carries the Estimate chip in the level column", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills, [{"Elixir", 3}, {"Phoenix", 3}])
      Learners.put_profile_skill(scope, %{skill_id: skills["Elixir"].id, level: 2})

      Learners.put_profile_skill(scope, %{skill_id: skills["Phoenix"].id, level: 1},
        confirm: true
      )

      {:ok, view, _html} = live(conn, ~p"/path")

      assert has_element?(view, "#step-#{skills["Elixir"].id} [data-level] [data-estimate]")
      refute has_element?(view, "#step-#{skills["Phoenix"].id} [data-estimate]")
    end

    test "an open step lays its facts out as labelled rows", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      elixir = skills["Elixir"].id
      {:ok, view, _html} = live(conn, ~p"/path")
      view |> element("#open-#{elixir}") |> render_click()

      for row <- ~w(needs-first helped-by time why-here) do
        assert has_element?(view, "#step-detail-#{elixir} dd##{row}-#{elixir}")
      end
    end
  end

  describe "an open step" do
    test "names the known skill that shortens it, with the share it skips", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills, [{"Phoenix", 3}, {"Elixir", 3}])
      Learners.put_profile_skill(scope, %{skill_id: skills["Docker"].id, level: 3})

      Repo.insert!(%Transfer{
        from_id: skills["Docker"].id,
        to_id: skills["Phoenix"].id,
        percent: 40
      })

      phoenix = skills["Phoenix"].id
      {:ok, view, _html} = live(conn, ~p"/path")
      view |> element("#open-#{phoenix}") |> render_click()

      assert has_element?(view, "#helped-by-#{phoenix}", "Docker")
      assert has_element?(view, "#helped-by-#{phoenix}", "40% of the step skipped")
      assert has_element?(view, "#needs-first-#{phoenix}", "Elixir")

      view |> element("#open-#{skills["Elixir"].id}") |> render_click()
      assert has_element?(view, "#helped-by-#{skills["Elixir"].id}", "Nothing you know")
    end

    test "the skip line says where the credit comes from, and a check shows as a banner line", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills, [{"Phoenix", 3}, {"Elixir", 3}])
      Learners.put_profile_skill(scope, %{skill_id: skills["Docker"].id, level: 3})

      Repo.insert!(%Transfer{
        from_id: skills["Docker"].id,
        to_id: skills["Phoenix"].id,
        percent: 40
      })

      phoenix = skills["Phoenix"].id
      {:ok, view, _html} = live(conn, ~p"/path")
      view |> element("#open-#{phoenix}") |> render_click()
      assert has_element?(view, "#helped-by-#{phoenix}", "generic estimate")

      {:ok, _} =
        Learners.record_skip_check(scope, %{
          skill_id: phoenix,
          verdict: :not_shown,
          question: "What does a changeset do?",
          answer: "no idea",
          reason: "It could not say."
        })

      {:ok, _} = Paths.current_with_version(scope, author: :coach)

      assert has_element?(view, "#helped-by-#{phoenix} [data-basis=checked]", "checked")
      assert has_element?(view, "#banner-line", "Phoenix: skip 40% to")
      assert has_element?(view, "#banner-line", "after a check")
    end

    test "clearing a check reads as clearing it, not as a new check", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills, [{"Phoenix", 3}])
      Learners.put_profile_skill(scope, %{skill_id: skills["Docker"].id, level: 3})

      Repo.insert!(%Transfer{
        from_id: skills["Docker"].id,
        to_id: skills["Phoenix"].id,
        percent: 40
      })

      phoenix = skills["Phoenix"].id

      {:ok, _} =
        Learners.record_skip_check(scope, %{
          skill_id: phoenix,
          verdict: :shown,
          question: "What does a changeset do?",
          answer: "it validates",
          reason: "Right."
        })

      {:ok, _} = Paths.current_with_version(scope, author: :coach)
      {:ok, view, _html} = live(conn, ~p"/path")

      {:ok, _} = Paths.clear_skip_check(scope, phoenix)

      assert has_element?(view, "#banner-line", "after clearing its check")
      refute has_element?(view, "#banner-line", "after a check")
    end

    test "a part-way step's Time row is the worked sum from zero, with the Estimate chip", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills, [{"Elixir", 3}])
      Learners.put_profile_skill(scope, %{skill_id: skills["Elixir"].id, level: 2})
      elixir = skills["Elixir"].id
      {:ok, view, _html} = live(conn, ~p"/path")
      view |> element("#open-#{elixir}") |> render_click()

      assert has_element?(
               view,
               "#time-#{elixir}[data-zero='4'][data-saved='2'][data-net='2']"
             )

      assert has_element?(view, "#time-#{elixir} [data-saving]", "2 h")
      assert has_element?(view, "#time-#{elixir} [data-estimate]")
    end

    test "a confirmed level has no Estimate chip on the Time row", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills, [{"Elixir", 3}])
      Learners.put_profile_skill(scope, %{skill_id: skills["Elixir"].id, level: 2}, confirm: true)
      elixir = skills["Elixir"].id
      {:ok, view, _html} = live(conn, ~p"/path")
      view |> element("#open-#{elixir}") |> render_click()

      assert has_element?(view, "#time-#{elixir}[data-zero='4']")
      refute has_element?(view, "#time-#{elixir} [data-estimate]")
    end

    test "an open step shows no Pinned line; its chevron closes it", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      elixir = skills["Elixir"].id
      {:ok, view, _html} = live(conn, ~p"/path")
      view |> element("#open-#{elixir}") |> render_click()

      assert has_element?(view, "#step-detail-#{elixir}")
      refute has_element?(view, "#pin-line")
      refute has_element?(view, "#clear-pin")

      view |> element("#open-#{elixir}") |> render_click()
      refute has_element?(view, "#step-detail-#{elixir}")
    end

    test "the level column is headed Have to need", %{conn: conn, scope: scope, skills: skills} do
      set_goal(scope, skills)
      {:ok, view, _html} = live(conn, ~p"/path")

      assert has_element?(view, "#steps-table th[data-col=level]")

      assert view |> element("#steps-table th[data-col=level]") |> render() |> text() =~
               "Have → need"
    end

    test "shows the hours math, and one row is open at a time", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      phoenix = skills["Phoenix"].id
      elixir = skills["Elixir"].id
      {:ok, view, _html} = live(conn, ~p"/path")

      refute has_element?(view, "#step-detail-#{phoenix}")

      view |> element("#open-#{phoenix}") |> render_click()

      assert has_element?(view, "#open-#{phoenix}[aria-expanded=true]")
      assert has_element?(view, "#step-detail-#{phoenix}", "4 h base")

      view |> element("#open-#{elixir}") |> render_click()

      refute has_element?(view, "#step-detail-#{phoenix}")
      assert has_element?(view, "#step-detail-#{elixir}")
    end
  end

  describe "time budget" do
    test "the button states the budget and opens the drawer", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      {:ok, view, _html} = live(conn, ~p"/path")

      assert has_element?(
               view,
               "#budget-toggle[aria-expanded=false]",
               "20\u00A0min a day · Mon to Fri"
             )

      refute has_element?(view, "#budget-drawer")

      view |> element("#budget-toggle") |> render_click()

      assert has_element?(view, "#budget-toggle[aria-expanded=true]")
      assert has_element?(view, "#budget-drawer")
      assert has_element?(view, "#budget-note", "At 40 minutes a day you would finish on")
    end

    test "changing minutes per day saves it and redraws the finish, the bars and the flag", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      {:ok, plan} = Paths.current(scope)
      first = hd(plan.steps).skill_id
      {:ok, view, _html} = live(conn, ~p"/path")

      sessions = fn ->
        view
        |> element("#bar-#{first}")
        |> render()
        |> LazyHTML.from_fragment()
        |> LazyHTML.attribute("data-sessions")
        |> hd()
      end

      flag = fn -> view |> element("#schedule-finish") |> render() |> text() end
      {before_sessions, before_flag, before} = {sessions.(), flag.(), finish_text(view)}

      view |> element("#budget-toggle") |> render_click()
      view |> form("#budget-form", %{"budget" => %{"minutes" => "40"}}) |> render_change()

      assert finish_text(view) != before
      assert Learners.get_learner(scope.learner.id).minutes_per_day == 40
      assert has_element?(view, "#budget-toggle", "40\u00A0min a day · Mon to Fri")
      assert String.to_integer(sessions.()) < String.to_integer(before_sessions)
      assert flag.() != before_flag
    end

    test "Other takes any minutes from 10 to 240", %{conn: conn, scope: scope, skills: skills} do
      set_goal(scope, skills)
      {:ok, view, _html} = live(conn, ~p"/path")
      view |> element("#budget-toggle") |> render_click()

      view |> form("#budget-form", %{"budget" => %{"minutes" => "other"}}) |> render_change()
      assert has_element?(view, "#budget-other")

      view
      |> form("#budget-form", %{"budget" => %{"minutes" => "other", "other" => "45"}})
      |> render_change()

      assert Learners.get_learner(scope.learner.id).minutes_per_day == 45
      assert has_element?(view, "#budget-toggle", "45\u00A0min a day")
      refute has_element?(view, "#budget-minutes-error")
    end

    test "a saved budget that is not a preset opens with Other selected and its value filled", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      {:ok, _} = Learners.set_time_budget(scope, %{minutes_per_day: 55, weekdays: [1, 2, 3]})
      {:ok, view, _html} = live(conn, ~p"/path")
      view |> element("#budget-toggle") |> render_click()

      assert has_element?(view, "#budget-other[value='55']")
    end

    test "minutes out of range get the field error and the schedule keeps the last budget", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      {:ok, view, _html} = live(conn, ~p"/path")
      before = finish_text(view)
      view |> element("#budget-toggle") |> render_click()
      view |> form("#budget-form", %{"budget" => %{"minutes" => "other"}}) |> render_change()

      view
      |> form("#budget-form", %{"budget" => %{"minutes" => "other", "other" => "300"}})
      |> render_change()

      assert has_element?(view, "#budget-minutes-error", "Enter 10 to 240 minutes.")
      assert has_element?(view, "#budget-other[aria-invalid=true]")
      assert has_element?(view, "#budget-other[aria-describedby~=budget-minutes-error]")
      assert Learners.get_learner(scope.learner.id).minutes_per_day == 20
      assert finish_text(view) == before

      view
      |> form("#budget-form", %{"budget" => %{"minutes" => "other", "other" => "ten"}})
      |> render_change()

      assert has_element?(view, "#budget-minutes-error", "Enter 10 to 240 minutes.")
    end

    test "an unsaved Other entry and its error survive a plan change in the same tab", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      docker = skills["Docker"].id
      {:ok, view, _html} = live(conn, ~p"/path")
      view |> element("#budget-toggle") |> render_click()
      view |> form("#budget-form", %{"budget" => %{"minutes" => "other"}}) |> render_change()

      view
      |> form("#budget-form", %{"budget" => %{"minutes" => "other", "other" => "300"}})
      |> render_change()

      view |> element("#open-#{docker}") |> render_click()
      view |> element("#move-up-#{docker}") |> render_click()

      assert Enum.at(step_ids(view), -2) == docker
      assert has_element?(view, "#budget-other[value='300'][aria-invalid=true]")
      assert has_element?(view, "#budget-minutes-error", "Enter 10 to 240 minutes.")
    end

    test "a budget event with no minutes changes nothing and does not crash", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      {:ok, view, _html} = live(conn, ~p"/path")
      before = finish_text(view)

      render_hook(view, "budget_change", %{"budget" => %{"other" => "45"}})

      assert Learners.get_learner(scope.learner.id).minutes_per_day == 20
      assert finish_text(view) == before
    end

    test "study days toggle and the schedule follows", %{conn: conn, scope: scope, skills: skills} do
      set_goal(scope, skills)
      {:ok, view, _html} = live(conn, ~p"/path")
      view |> element("#budget-toggle") |> render_click()

      assert has_element?(view, "#day-6[aria-pressed=false]")
      view |> element("#day-6") |> render_click()

      assert has_element?(view, "#day-6[aria-pressed=true]")
      assert Learners.get_learner(scope.learner.id).weekdays == [1, 2, 3, 4, 5, 6]
      assert has_element?(view, "#budget-toggle", "Mon to Sat")
    end

    test "the last study day stays on, with a polite line", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      {:ok, _} = Learners.set_time_budget(scope, %{minutes_per_day: 20, weekdays: [5]})
      {:ok, view, _html} = live(conn, ~p"/path")
      view |> element("#budget-toggle") |> render_click()

      view |> element("#day-5") |> render_click()

      assert has_element?(view, "#day-5[aria-pressed=true]")
      assert has_element?(view, "#days-message[role=status]", "Keep at least one study day.")
      assert Learners.get_learner(scope.learner.id).weekdays == [5]
    end
  end

  describe "manual reorder" do
    test "a free move is applied and announced with Undo", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      docker = skills["Docker"].id
      {:ok, view, _html} = live(conn, ~p"/path")
      assert List.last(step_ids(view)) == docker

      view |> element("#open-#{docker}") |> render_click()
      view |> element("#move-up-#{docker}") |> render_click()

      assert Enum.at(step_ids(view), -2) == docker
      assert has_element?(view, "#steps-status[role=status]", "Moved Docker to step 4.")
      assert has_element?(view, "#undo-move")

      view |> element("#undo-move") |> render_click()

      assert List.last(step_ids(view)) == docker
      assert Learners.get_learner(scope.learner.id).order_preferences == []
    end

    test "an Undo that can no longer be applied says so in the steps section", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      docker = skills["Docker"].id
      {:ok, view, _html} = live(conn, ~p"/path")

      view |> element("#open-#{docker}") |> render_click()
      view |> element("#move-up-#{docker}") |> render_click()
      view |> element("#move-up-#{docker}") |> render_click()

      {:ok, other} = Learners.create_learner()
      Repo.update!(Ecto.Changeset.change(skills["Docker"], learner_id: other.id))
      view |> element("#undo-move") |> render_click()

      assert has_element?(
               view,
               "#steps-section #path-action-error[role=alert]",
               "Nothing changed"
             )

      refute has_element?(view, "#flash-error")
    end

    test "a move that would break a prerequisite says so before it is made", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)

      %{elixir: elixir, phoenix: phoenix} = %{
        elixir: skills["Elixir"].id,
        phoenix: skills["Phoenix"].id
      }

      {:ok, view, _html} = live(conn, ~p"/path")
      order = step_ids(view)
      assert Enum.at(order, Enum.find_index(order, &(&1 == elixir)) + 1) == phoenix

      view |> element("#open-#{phoenix}") |> render_click()
      assert has_element?(view, "#up-hint-#{phoenix}", "Needs Elixir first")
      refute has_element?(view, "#down-hint-#{phoenix}")

      view |> element("#open-#{elixir}") |> render_click()
      assert has_element?(view, "#down-hint-#{elixir}", "Phoenix needs it first")
      refute has_element?(view, "#up-hint-#{elixir}")
    end

    test "a hard-prerequisite move is refused with its chain and nothing moves", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      phoenix = skills["Phoenix"].id
      {:ok, view, _html} = live(conn, ~p"/path")
      before = step_ids(view)

      view |> element("#open-#{phoenix}") |> render_click()
      view |> element("#move-up-#{phoenix}") |> render_click()

      assert has_element?(view, "#rule-check", "Same rule as the AI coach")

      assert has_element?(
               view,
               "#rule-check",
               "Phoenix needs Elixir first. That is a hard prerequisite, so Phoenix can't move ahead of Elixir. To start Phoenix sooner, move other steps after it."
             )

      assert has_element?(view, "#rule-chain", "Phoenix")
      assert has_element?(view, "#rule-chain", "needs")
      assert has_element?(view, "#rule-chain", "Elixir")
      refute has_element?(view, "#move-anyway")
      assert step_ids(view) == before
      assert Learners.get_learner(scope.learner.id).order_preferences == []

      view |> element("#rule-ok") |> render_click()

      refute has_element?(view, "#rule-check")
    end

    test "a recommended-order move is pushed back; Keep the order leaves it", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      rabbit = skills["RabbitMQ"].id
      {:ok, view, _html} = live(conn, ~p"/path")
      before = step_ids(view)

      view |> element("#open-#{rabbit}") |> render_click()
      view |> element("#move-up-#{rabbit}") |> render_click()

      assert has_element?(view, "#rule-check", "Same rule as the AI coach")
      assert has_element?(view, "#rule-check", "RabbitMQ is recommended after OTP")
      assert has_element?(view, "#rule-check", "Move it anyway?")
      assert step_ids(view) == before

      view |> element("#keep-order") |> render_click()

      refute has_element?(view, "#rule-check")
      assert step_ids(view) == before
      assert Learners.get_learner(scope.learner.id).order_preferences == []
    end

    test "a path change from elsewhere clears an open pushback", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      rabbit = skills["RabbitMQ"].id
      {:ok, view, _html} = live(conn, ~p"/path")

      view |> element("#open-#{rabbit}") |> render_click()
      view |> element("#move-up-#{rabbit}") |> render_click()
      assert has_element?(view, "#rule-check")

      {:ok, _} = Learners.set_order(scope, [skills["Docker"].id], [])
      {:ok, _} = Paths.current_with_version(scope)
      _ = :sys.get_state(view.pid)
      assert hd(step_ids(view)) == skills["Docker"].id

      refute has_element?(view, "#rule-check")
      refute has_element?(view, "#move-anyway")
    end

    test "Move anyway saves the learner's order as their preference", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      rabbit = skills["RabbitMQ"].id
      {:ok, view, _html} = live(conn, ~p"/path")

      view |> element("#open-#{rabbit}") |> render_click()
      view |> element("#move-up-#{rabbit}") |> render_click()
      view |> element("#move-anyway") |> render_click()

      refute has_element?(view, "#rule-check")
      assert has_element?(view, "#undo-move")
      assert has_element?(view, "#steps-status", "Moved RabbitMQ to step")
      refute has_element?(view, "#steps-status", "recommended order keeps")

      assert Enum.find_index(step_ids(view), &(&1 == rabbit)) <
               Enum.find_index(step_ids(view), &(&1 == skills["OTP"].id))

      assert Learners.get_learner(scope.learner.id).order_waivers == [
               [rabbit, skills["OTP"].id]
             ]
    end

    test "Undo after Move anyway puts the order and the recommended edge back", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      rabbit = skills["RabbitMQ"].id
      {:ok, view, _html} = live(conn, ~p"/path")
      before = step_ids(view)

      view |> element("#open-#{rabbit}") |> render_click()
      view |> element("#move-up-#{rabbit}") |> render_click()
      view |> element("#move-anyway") |> render_click()
      view |> element("#undo-move") |> render_click()

      assert step_ids(view) == before
      assert Learners.get_learner(scope.learner.id).order_waivers == []
    end

    test "a saved move shows the path-changed banner, and Dismiss hides it", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      docker = skills["Docker"].id
      {:ok, view, _html} = live(conn, ~p"/path")
      refute has_element?(view, "#path-banner")

      view |> element("#open-#{docker}") |> render_click()
      view |> element("#move-up-#{docker}") |> render_click()

      assert has_element?(view, "#path-banner[role=status]", "Your path changed.")
      assert has_element?(view, "#banner-line", "Docker moved to step 4")
      refute has_element?(view, "#banner-more")

      view |> element("#banner-toggle") |> render_click()

      assert has_element?(view, "#banner-toggle[aria-expanded=true]")
      assert has_element?(view, "#banner-more", "Kept")
      assert has_element?(view, "#banner-more", "Moved")

      view |> element("#banner-dismiss") |> render_click()

      refute has_element?(view, "#path-banner")
    end
  end

  describe "history and live changes" do
    test "a plan change made elsewhere updates the open page", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      {:ok, view, _html} = live(conn, ~p"/path")
      refute has_element?(view, "#path-banner")

      {:ok, _} = Learners.set_order(scope, [skills["Docker"].id], [])
      {:ok, _} = Paths.current_with_version(scope)

      assert has_element?(view, "#path-banner", "Your path changed.")
      assert hd(step_ids(view)) == skills["Docker"].id
    end
  end

  describe "another tab" do
    test "a budget saved elsewhere updates the minutes the page states", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      {:ok, view, _html} = live(conn, ~p"/path")
      assert has_element?(view, "#path-lede", "at 20\u00A0minutes a day")

      {:ok, _} = Learners.set_time_budget(scope, %{minutes_per_day: 40})
      {:ok, _} = Paths.current_with_version(scope)

      assert has_element?(view, "#path-lede", "at 40\u00A0minutes a day")
      assert has_element?(view, "#budget-toggle", "40\u00A0min a day")
    end
  end

  describe "Paths.reorder/4" do
    defp order(scope) do
      {:ok, plan} = Paths.current(scope)
      Enum.map(plan.steps, & &1.skill_id)
    end

    test "a free move reorders the path and keeps the order as the learner's preferences", %{
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      docker = skills["Docker"].id

      assert {:ok, plan} = Paths.reorder(scope, docker, 1)

      assert hd(plan.steps).skill_id == docker
      assert order(scope) == Enum.map(plan.steps, & &1.skill_id)
      assert Learners.get_learner(scope.learner.id).order_preferences == order(scope)
    end

    test "a move against a hard prerequisite is refused with the chain and the routes", %{
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      before = order(scope)

      assert {:refused, chain, routes} = Paths.reorder(scope, skills["Phoenix"].id, 1)

      assert Enum.map(chain, & &1.name) == ["Phoenix", "Elixir"]
      assert Enum.map(routes, & &1.action) == [:mark_known, :drop_skill]
      assert order(scope) == before
      assert Learners.get_learner(scope.learner.id).order_preferences == []
    end

    test "insisting does not override a hard prerequisite", %{scope: scope, skills: skills} do
      set_goal(scope, skills)

      assert {:refused, _, _} = Paths.reorder(scope, skills["Phoenix"].id, 1, insist: true)
      assert Learners.get_learner(scope.learner.id).order_preferences == []
    end

    test "a move against a recommended order is pushed back once and stores nothing", %{
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      rabbit = skills["RabbitMQ"].id
      position = Enum.find_index(order(scope), &(&1 == skills["OTP"].id)) + 1

      assert {:pushback, reason, alternative} = Paths.reorder(scope, rabbit, position)

      assert reason =~ "RabbitMQ is recommended after OTP"
      assert alternative.skill_id == rabbit
      assert Learners.get_learner(scope.learner.id).order_preferences == []
    end

    test "insisting stores a recommended-order move through Learners", %{
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      rabbit = skills["RabbitMQ"].id
      position = Enum.find_index(order(scope), &(&1 == skills["OTP"].id)) + 1

      assert {:ok, _plan} = Paths.reorder(scope, rabbit, position, insist: true)

      stored = Learners.get_learner(scope.learner.id).order_preferences
      assert Enum.find_index(stored, &(&1 == rabbit)) == position - 1
    end

    test "an insisted recommended-order move changes the plan: it lands before its predecessor",
         %{
           scope: scope,
           skills: skills
         } do
      set_goal(scope, skills)
      %{"RabbitMQ" => %{id: rabbit}, "OTP" => %{id: otp}} = skills
      position = Enum.find_index(order(scope), &(&1 == otp)) + 1
      assert Enum.find_index(order(scope), &(&1 == rabbit)) > position - 1

      assert {:ok, plan} = Paths.reorder(scope, rabbit, position, insist: true)

      planned = Enum.map(plan.steps, & &1.skill_id)
      assert Enum.find_index(planned, &(&1 == rabbit)) < Enum.find_index(planned, &(&1 == otp))
      assert order(scope) == planned
      assert Learners.get_learner(scope.learner.id).order_waivers == [[rabbit, otp]]
    end

    test "an ordinary preference still loses to the recommended order", %{
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      %{"RabbitMQ" => %{id: rabbit}, "OTP" => %{id: otp}} = skills
      {:ok, _} = Learners.set_order(scope, [rabbit | order(scope) -- [rabbit]], [])

      planned = order(scope)
      assert Enum.find_index(planned, &(&1 == otp)) < Enum.find_index(planned, &(&1 == rabbit))
    end

    test "a hard-prerequisite move stays refused with insist and writes no waiver", %{
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills)
      before = order(scope)

      assert {:refused, _, _} = Paths.reorder(scope, skills["Phoenix"].id, 1, insist: true)

      assert order(scope) == before
      assert Learners.get_learner(scope.learner.id).order_waivers == []
    end

    test "waivers cannot be cast from params", %{scope: scope} do
      {:ok, learner} =
        scope.learner
        |> Switchback.Learners.Learner.changeset(%{"order_waivers" => [[1, 2]]})
        |> Repo.update()

      assert learner.order_waivers == []
    end

    test "a waiver is dropped once its edge no longer applies", %{scope: scope, skills: skills} do
      set_goal(scope, skills)
      %{"RabbitMQ" => %{id: rabbit}, "OTP" => %{id: otp}, "Docker" => %{id: docker}} = skills
      position = Enum.find_index(order(scope), &(&1 == otp)) + 1
      {:ok, _} = Paths.reorder(scope, rabbit, position, insist: true)
      assert Learners.get_learner(scope.learner.id).order_waivers == [[rabbit, otp]]

      {:ok, _} = Learners.remove_goal_skill(scope, otp)
      assert {:ok, _} = Paths.reorder(scope, docker, 1)

      assert Learners.get_learner(scope.learner.id).order_waivers == []
    end

    test "a skill that is not in the path, or no goal, is an error", %{
      scope: scope,
      skills: skills
    } do
      assert {:error, :no_goal} = Paths.reorder(scope, skills["Docker"].id, 1)

      set_goal(scope, skills)
      assert {:error, :not_in_path} = Paths.reorder(scope, 0, 1)
    end
  end
end
