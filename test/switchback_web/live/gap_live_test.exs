defmodule SwitchbackWeb.GapLiveTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Switchback.Coach.SkipCheck
  alias Switchback.Fixtures.Anthropic, as: Fixture
  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias Switchback.Paths
  alias Switchback.Repo
  alias Switchback.Skills.{Prerequisite, Skill, Transfer}

  setup %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    scope = Scope.for_learner(learner)

    skills =
      for name <- ["Elixir", "Phoenix", "Docker", "Git", "PostgreSQL"], into: %{} do
        slug = name |> String.downcase() |> String.replace(~r/[^a-z0-9]+/, "-")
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

  defp set_goal(scope, skills, rows) do
    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :role,
        title: "Backend developer, Elixir",
        skills: for({name, level} <- rows, do: %{skill_id: skills[name].id, target_level: level})
      })
  end

  test "without a learner it goes back to the start page" do
    assert {:error, {:redirect, %{to: "/"}}} = live(build_conn(), ~p"/gap")
  end

  test "a quiet note links to Skill profile and counts the estimates until they are confirmed", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    set_goal(scope, skills, [{"Phoenix", 3}, {"Git", 2}])
    phoenix = skills["Phoenix"].id
    git = skills["Git"].id

    for id <- [phoenix, git] do
      {:ok, _} = Learners.record_profile_skill(scope, %{skill_id: id, level: 3, source: :github})
    end

    {:ok, view, _html} = live(conn, ~p"/gap")

    assert has_element?(view, "#gap-estimates-note a[href='/profile']")
    assert has_element?(view, "#gap-estimates-note[data-count='2'][data-source=github]")

    {:ok, _} = Learners.confirm_profile_skill(scope, git)
    {:ok, view, _html} = live(conn, ~p"/gap")
    assert has_element?(view, "#gap-estimates-note[data-count='1']")

    {:ok, _} = Learners.confirm_profile_skill(scope, phoenix)
    {:ok, view, _html} = live(conn, ~p"/gap")
    refute has_element?(view, "#gap-estimates-note")
  end

  test "the note counts only the levels the plan uses, and names the source only when it is GitHub",
       %{conn: conn, scope: scope, skills: skills} do
    set_goal(scope, skills, [{"Phoenix", 3}])

    for {name, source} <- [{"Phoenix", :github}, {"PostgreSQL", :github}, {"Git", :cv}] do
      {:ok, _} =
        Learners.record_profile_skill(scope, %{
          skill_id: skills[name].id,
          level: 2,
          source: source
        })
    end

    {:ok, view, _html} = live(conn, ~p"/gap")
    assert has_element?(view, "#gap-estimates-note[data-count='1'][data-source=github]")

    {:ok, _} =
      Learners.record_profile_skill(scope, %{
        skill_id: skills["Docker"].id,
        level: 2,
        source: :cv
      })

    set_goal(scope, skills, [{"Phoenix", 3}, {"Docker", 3}])
    {:ok, view, _html} = live(conn, ~p"/gap")
    assert has_element?(view, "#gap-estimates-note[data-count='2'][data-source=other]")
  end

  test "the note names at most three estimates and counts the rest", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    names = ["Phoenix", "Git", "Docker", "Elixir"]
    set_goal(scope, skills, for(name <- names, do: {name, 5}))

    for name <- names do
      {:ok, _} =
        Learners.record_profile_skill(scope, %{
          skill_id: skills[name].id,
          level: 2,
          source: :github
        })
    end

    {:ok, view, _html} = live(conn, ~p"/gap")

    assert has_element?(
             view,
             "#gap-estimates-note[data-count='4'][data-named='3'][data-more='1']"
           )
  end

  test "the route card counts its steps and its key lists only the families in use", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    set_goal(scope, skills, [{"Phoenix", 3}, {"Docker", 3}])
    {:ok, view, _html} = live(conn, ~p"/gap")

    assert has_element?(view, "#route-title[data-count='3']")
    assert has_element?(view, "#gap-key [data-family=tool]")
    refute has_element?(view, "#gap-key [data-family=language]")
    assert has_element?(view, "#gap-key [data-partway]")
    assert has_element?(view, "#gap-key [data-interchange]")
    assert has_element?(view, "#gap-key [data-saved]")
    refute has_element?(view, "#gap-key [data-learn]")
  end

  test "the Goal | Gap analysis switch marks Gap current and links back to Goal", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    set_goal(scope, skills, [{"Phoenix", 3}])
    {:ok, view, _html} = live(conn, ~p"/gap")

    assert has_element?(view, "#goal-gap-switch #switch-gap[aria-current=page]")
    refute has_element?(view, "#switch-goal[aria-current]")

    view |> element("#switch-goal") |> render_click()
    assert_redirect(view, ~p"/goal")
  end

  test "without a goal it says so and leads to Goal", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/gap")

    assert has_element?(view, "#gap-no-goal", "No goal yet. Set one to see what you need.")
    assert has_element?(view, "#continue-field-title", "Next: choose a goal")
    assert has_element?(view, "#to-goal")
    refute has_element?(view, "#route-rows-slot")
  end

  test "lists each goal skill with its status and labels the prerequisites it adds", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    set_goal(scope, skills, [{"Phoenix", 3}, {"Docker", 3}, {"Git", 2}])
    Learners.put_profile_skill(scope, %{skill_id: skills["Docker"].id, level: 2})
    Learners.put_profile_skill(scope, %{skill_id: skills["Git"].id, level: 4})

    {:ok, view, _html} = live(conn, ~p"/gap")

    assert has_element?(view, "#route-rows-slot")
    assert has_element?(view, "#gap-row-#{skills["Phoenix"].id}[data-status=missing]")
    assert has_element?(view, "#gap-row-#{skills["Docker"].id}[data-status=partial]")
    assert has_element?(view, "#held-skills #held-#{skills["Git"].id}")
    refute has_element?(view, "#gap-row-#{skills["Git"].id}")

    assert has_element?(view, "#gap-row-#{skills["Elixir"].id}[data-auto=true]")
    assert has_element?(view, "#needs-first-#{skills["Phoenix"].id}", "Elixir")
    refute has_element?(view, "#remove-#{skills["Elixir"].id}")

    assert has_element?(view, "#continue-field-title", "Next: your learning path")
    assert has_element?(view, "#to-path")
  end

  test "a step shows the known skill that shortens it, and the totals are the plan's", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    set_goal(scope, skills, [{"Phoenix", 3}, {"Git", 2}])
    Learners.put_profile_skill(scope, %{skill_id: skills["Docker"].id, level: 3})
    Learners.put_profile_skill(scope, %{skill_id: skills["Git"].id, level: 3})

    Repo.insert!(%Transfer{
      from_id: skills["Docker"].id,
      to_id: skills["Phoenix"].id,
      percent: 40
    })

    {:ok, view, _html} = live(conn, ~p"/gap")
    {:ok, plan} = Paths.current(scope)

    assert has_element?(view, "#helped-by-#{skills["Phoenix"].id}", "Docker")
    assert has_element?(view, "#helped-by-#{skills["Phoenix"].id}", "40%")
    assert has_element?(view, "#route-hours", "#{plan.total_hours} h")

    # Git is skipped: 25% of its 10 h would have taken it to level 2, which rounds to 3 h.
    saved = plan.estimates[skills["Phoenix"].id].credit.hours + 3
    assert has_element?(view, "#route-saves", "#{saved}\u00A0h")
    assert has_element?(view, "#gap-lede #gap-saved-hours", "#{saved}")
    assert has_element?(view, "#gap-lede", "#{saved}\u00A0h")
  end

  test "the hours bar draws only the segments that have hours", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    set_goal(scope, skills, [{"Phoenix", 3}, {"Git", 2}])
    {:ok, view, _html} = live(conn, ~p"/gap")

    refute has_element?(view, "#summary-bar [data-part=known-at]")
    refute has_element?(view, "#summary-bar [data-part=known-part]")
    refute has_element?(view, "#summary-bar [data-part=known-carry]")

    Learners.put_profile_skill(scope, %{skill_id: skills["Git"].id, level: 3})
    {:ok, view, _html} = live(conn, ~p"/gap")

    assert has_element?(view, "#summary-bar [data-part=known-at]")
    refute has_element?(view, "#summary-bar [data-part=known-part]")
  end

  test "the lede has no space before a period or colon and keeps a number with its unit", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    set_goal(scope, skills, [{"Phoenix", 3}, {"Git", 2}])

    {:ok, _} =
      Learners.record_profile_skill(scope, %{
        skill_id: skills["Git"].id,
        level: 3,
        source: :github
      })

    {:ok, view, _html} = live(conn, ~p"/gap")

    for id <- ["#gap-lede", "#gap-estimates-note"] do
      text = view |> element(id) |> render() |> LazyHTML.from_fragment() |> LazyHTML.text()
      refute text =~ ~r/[\s\x{00A0}][.:]/u
    end

    lede = view |> element("#gap-lede") |> render() |> LazyHTML.from_fragment() |> LazyHTML.text()
    assert lede =~ ~r/\d\x{00A0}h\b/u
  end

  describe "the lede's standing sentence drops zero clauses" do
    defp standing(held, partial, new) do
      counts = %{total: held + partial + new, held: held, partial: partial, new: new}

      (&SwitchbackWeb.GapComponents.standing/1)
      |> render_component(counts: counts)
      |> LazyHTML.from_fragment()
      |> LazyHTML.text()
      |> String.replace(~r/\s+/, " ")
      |> String.trim()
    end

    test "all new, all held, and mixes" do
      assert standing(0, 0, 5) == "All 5 are new to you."
      assert standing(0, 0, 1) == "It is new to you."
      assert standing(4, 0, 0) == "You already have all of them."
      assert standing(0, 3, 0) == "All 3 are part-way."
      assert standing(0, 1, 0) == "It is part-way."
      assert standing(2, 0, 3) == "You already have 2, and 3 are new."
      assert standing(0, 1, 4) == "1 is part-way, and 4 are new."
      assert standing(2, 1, 3) == "You already have 2, 1 is part-way, and 3 are new."
    end
  end

  test "a click pins a step in the URL; a second click or clear_pin unpins it; a bad step says so",
       %{
         conn: conn,
         scope: scope,
         skills: skills
       } do
    set_goal(scope, skills, [{"Phoenix", 3}])
    id = skills["Phoenix"].id
    {:ok, view, _html} = live(conn, ~p"/gap")

    number =
      view
      |> element("#pin-#{id} [data-part=badge]")
      |> render()
      |> LazyHTML.from_fragment()
      |> LazyHTML.text()
      |> String.trim()

    view |> element("#gap-row-#{id}") |> render_click()
    assert_patch(view, ~p"/gap?step=#{number}")
    assert has_element?(view, "#pin-#{id}[aria-pressed=true]")

    view |> element("#gap-row-#{id}") |> render_click()
    assert_patch(view, ~p"/gap")
    assert has_element?(view, "#pin-#{id}[aria-pressed=false]")

    {:ok, view, _html} = live(conn, ~p"/gap?step=#{number}")
    assert has_element?(view, "#pin-#{id}[aria-pressed=true]")
    render_hook(view, "clear_pin", %{})
    assert_patch(view, ~p"/gap")
    assert has_element?(view, "#pin-#{id}[aria-pressed=false]")

    {:ok, view, _html} = live(conn, ~p"/gap?step=999999")
    refute has_element?(view, "[aria-pressed=true]")
    assert has_element?(view, "#step-missing", "No step 999999")
  end

  test "known skills that help no step stay folded until Show them", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    set_goal(scope, skills, [{"Docker", 3}])
    Learners.put_profile_skill(scope, %{skill_id: skills["PostgreSQL"].id, level: 2})
    {:ok, view, _html} = live(conn, ~p"/gap")

    assert has_element?(view, "#route-unused", "None of the skills you know shortens a step.")
    refute has_element?(view, "#unused-skills")

    view |> element("#toggle-unused") |> render_click()

    assert has_element?(view, "#toggle-unused[aria-expanded=true]")
    assert has_element?(view, "#unused-#{skills["PostgreSQL"].id}", "PostgreSQL")
  end

  test "when every skill is at target it says there is nothing to learn", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    set_goal(scope, skills, [{"Git", 2}])
    Learners.put_profile_skill(scope, %{skill_id: skills["Git"].id, level: 3})

    {:ok, view, _html} = live(conn, ~p"/gap")

    assert has_element?(view, "#gap-nothing", "You already meet the goal: nothing to learn.")
    assert has_element?(view, "#held-#{skills["Git"].id}")
  end

  test "adding a goal skill updates the gap list", %{conn: conn, scope: scope, skills: skills} do
    set_goal(scope, skills, [{"Git", 2}])
    {:ok, view, _html} = live(conn, ~p"/gap")

    view |> form("#add-goal-skill-form", %{"add" => %{"q" => "Doc"}}) |> render_change()
    view |> element("#result-button-#{skills["Docker"].id}") |> render_click()

    assert has_element?(view, "#gap-row-#{skills["Docker"].id}[data-status=missing]")
    assert Enum.any?(Learners.list_goal_skills(scope), &(&1.skill_id == skills["Docker"].id))
  end

  test "removing a goal skill drops its row and Undo puts it back", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    set_goal(scope, skills, [{"Docker", 4}, {"Git", 2}])
    id = skills["Docker"].id
    {:ok, view, _html} = live(conn, ~p"/gap")

    view |> element("#remove-#{id}") |> render_click()

    refute has_element?(view, "#gap-row-#{id}")
    assert has_element?(view, "#gap-toast", "Removed Docker from the goal.")

    view |> element("#gap-toast-undo") |> render_click()

    assert has_element?(view, "#gap-row-#{id}")
    refute has_element?(view, "#gap-toast")
    assert Enum.find(Learners.list_goal_skills(scope), &(&1.skill_id == id)).target_level == 4
  end

  test "a failed Undo tells the person and changes nothing", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    set_goal(scope, skills, [{"Docker", 3}, {"Git", 2}])
    id = skills["Docker"].id
    {:ok, view, _html} = live(conn, ~p"/gap")
    view |> element("#remove-#{id}") |> render_click()

    {:ok, other} = Learners.create_learner()
    Repo.update!(Ecto.Changeset.change(skills["Docker"], learner_id: other.id))

    view |> element("#gap-toast-undo") |> render_click()

    assert has_element?(view, "#route-rows-slot #gap-action-error[role=alert]", "Could not undo")
    refute has_element?(view, "#flash-error")
    assert has_element?(view, "#gap-toast")
    refute has_element?(view, "#gap-row-#{id}")
    refute Enum.any?(Learners.list_goal_skills(scope), &(&1.skill_id == id))
  end

  test "the toast closes", %{conn: conn, scope: scope, skills: skills} do
    set_goal(scope, skills, [{"Docker", 3}])
    {:ok, view, _html} = live(conn, ~p"/gap")

    view |> element("#remove-#{skills["Docker"].id}") |> render_click()
    view |> element("#gap-toast-close") |> render_click()

    refute has_element?(view, "#gap-toast")
  end

  test "the search offers a custom skill, the form adds it, and the same name again reuses it", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    set_goal(scope, skills, [{"Git", 2}])
    {:ok, view, _html} = live(conn, ~p"/gap")

    view |> form("#add-goal-skill-form", %{"add" => %{"q" => "Gleam"}}) |> render_change()
    view |> element("#add-custom-option") |> render_click()

    assert has_element?(view, "#custom-name[value=Gleam]")

    view
    |> form("#custom-skill-form", %{"custom" => %{"name" => "Gleam", "kind" => "language"}})
    |> render_change()

    view
    |> form("#custom-skill-form", %{
      "custom" => %{"name" => "Gleam", "kind" => "language", "base_hours" => "30"}
    })
    |> render_submit()

    assert has_element?(view, "#gap-toast", "Added Gleam, a custom skill: 30 h.")
    id = custom_id(scope)
    assert has_element?(view, "#gap-row-#{id}")
    assert has_element?(view, "#custom-chip-#{id}", "Custom")
    refute has_element?(view, "#custom-skill-form")

    view |> element("#gap-toast-undo") |> render_click()
    refute has_element?(view, "#gap-row-#{id}")

    view |> form("#add-goal-skill-form", %{"add" => %{"q" => "Gleam"}}) |> render_change()
    view |> element("#add-custom-option") |> render_click()

    view
    |> form("#custom-skill-form", %{
      "custom" => %{"name" => "gleam", "kind" => "language", "base_hours" => "30"}
    })
    |> render_submit()

    assert has_element?(view, "#gap-row-#{id}")
    refute has_element?(view, "#custom-errors")
  end

  test "one mistake in the custom skill form shows no summary and moves focus to its field", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    set_goal(scope, skills, [{"Git", 2}])
    {:ok, view, _html} = live(conn, ~p"/gap")
    view |> form("#add-goal-skill-form", %{"add" => %{"q" => "Gleam"}}) |> render_change()
    view |> element("#add-custom-option") |> render_click()

    view
    |> form("#custom-skill-form", %{
      "custom" => %{"name" => "Gleam", "kind" => "language", "base_hours" => "0"}
    })
    |> render_submit()

    refute has_element?(view, "#custom-errors")
    assert has_element?(view, "#custom-base-hours[aria-invalid=true]")
    assert_push_event(view, "sb:focus", %{to: "#custom-base-hours"})
  end

  test "two mistakes list in a focused summary that links each field, and the form stays open", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    set_goal(scope, skills, [{"Git", 2}])
    {:ok, view, _html} = live(conn, ~p"/gap")
    view |> form("#add-goal-skill-form", %{"add" => %{"q" => "Gleam"}}) |> render_change()
    view |> element("#add-custom-option") |> render_click()

    view
    |> form("#custom-skill-form", %{
      "custom" => %{"name" => "Gleam", "kind" => "", "base_hours" => "0"}
    })
    |> render_submit()

    assert has_element?(view, "#custom-errors[role=alert]", "2 things to fix")
    assert_push_event(view, "sb:focus", %{to: "#custom-errors"})

    assert has_element?(
             view,
             "#custom-errors a[href='#custom-kind']",
             "Choose what kind of skill it is"
           )

    assert has_element?(
             view,
             "#custom-errors a[href='#custom-base-hours']",
             "Enter the hours to learn it, from 1 to 500"
           )

    assert has_element?(view, "#custom-kind-error", "Choose what kind of skill it is.")
    assert has_element?(view, "#custom-skill-form")
  end

  test "a custom skill keeps its chosen kind and no other learner sees it", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    set_goal(scope, skills, [{"Git", 2}])
    {:ok, view, _html} = live(conn, ~p"/gap")
    view |> form("#add-goal-skill-form", %{"add" => %{"q" => "Gleam"}}) |> render_change()
    view |> element("#add-custom-option") |> render_click()

    view
    |> form("#custom-skill-form", %{
      "custom" => %{"name" => "Gleam", "kind" => "language", "base_hours" => "30"}
    })
    |> render_submit()

    assert has_element?(view, "#glyph-#{custom_id(scope)}[data-kind=language]")

    {:ok, other} = Learners.create_learner()
    other_conn = init_test_session(build_conn(), %{"learner_id" => other.id})
    {:ok, other_view, _html} = live(other_conn, ~p"/gap")
    refute has_element?(other_view, "#gap-row-#{custom_id(scope)}")
  end

  defp custom_id(scope) do
    scope
    |> Learners.list_goal_skills()
    |> Enum.find(&(&1.skill.name == "Gleam"))
    |> Map.fetch!(:skill_id)
  end

  describe "where each skip comes from" do
    defp coach_key(key) do
      previous = Application.fetch_env(:switchback, :anthropic_api_key)
      Application.put_env(:switchback, :anthropic_api_key, key)

      on_exit(fn ->
        case previous do
          {:ok, value} -> Application.put_env(:switchback, :anthropic_api_key, value)
          :error -> Application.delete_env(:switchback, :anthropic_api_key)
        end
      end)
    end

    defp carry_over(scope, skills) do
      set_goal(scope, skills, [{"Phoenix", 3}])
      Learners.put_profile_skill(scope, %{skill_id: skills["Docker"].id, level: 3})

      Repo.insert!(%Transfer{
        from_id: skills["Docker"].id,
        to_id: skills["Phoenix"].id,
        percent: 40
      })

      skills["Phoenix"].id
    end

    defp check!(scope, skill_id, verdict, source \\ :coach) do
      {:ok, _} =
        Learners.record_skip_check(scope, %{
          skill_id: skill_id,
          verdict: verdict,
          source: source,
          question: "What happens when the email is taken?",
          answer: "it returns the changeset with an error",
          reason: "It named the changeset path."
        })
    end

    test "with the coach off every credit reads generic estimate and the check is disabled", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      coach_key(nil)
      phoenix = carry_over(scope, skills)
      {:ok, view, _html} = live(conn, ~p"/gap")

      assert has_element?(view, "#helped-by-#{phoenix}", "generic estimate")
      refute has_element?(view, "#helped-by-#{phoenix} [data-basis=checked]")
      assert has_element?(view, "#check-skips[disabled]")
      assert has_element?(view, "#check-skips-reason", "ANTHROPIC_API_KEY")
    end

    test "with the coach on, the action sends the request on this transport", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      coach_key("test-key-not-real")
      carry_over(scope, skills)
      :ok = SkipCheck.subscribe(self())

      Req.Test.stub(
        Switchback.Coach.Anthropic,
        &Req.Test.json(&1, Fixture.text("Which can I skip?"))
      )

      {:ok, view, _html} = live(conn, ~p"/gap")
      coach = find_live_child(view, "coach-live")
      Req.Test.allow(Switchback.Coach.Anthropic, self(), coach.pid)

      refute has_element?(view, "#check-skips[disabled]")
      view |> element("#check-skips") |> render_click()

      assert_receive :check_skips
      render_async(coach)
    end

    test "a checked row says so and its detail shows the check", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      phoenix = carry_over(scope, skills)
      check!(scope, phoenix, :shown)
      {:ok, view, _html} = live(conn, ~p"/gap")

      assert has_element?(view, "#helped-by-#{phoenix} [data-basis=checked]", "checked")
      refute has_element?(view, "#check-detail-#{phoenix}")

      view |> element("#gap-row-#{phoenix}") |> render_click()

      assert has_element?(
               view,
               "#check-detail-#{phoenix}",
               "What happens when the email is taken?"
             )

      assert has_element?(
               view,
               "#check-detail-#{phoenix}",
               "it returns the changeset with an error"
             )

      assert has_element?(view, "#check-detail-#{phoenix}", "It named the changeset path.")
      assert has_element?(view, "#clear-check-#{phoenix}", "Clear check")
    end

    test "an editor check reads as reported by the coding agent", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      phoenix = carry_over(scope, skills)
      check!(scope, phoenix, :partly, :editor)
      {:ok, view, _html} = live(conn, ~p"/gap")

      assert has_element?(view, "#helped-by-#{phoenix}", "reported by your coding agent")
    end

    test "Clear check returns the row to the generic estimate and Undo puts the check back", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      phoenix = carry_over(scope, skills)
      {:ok, generic} = Paths.current(scope)
      check!(scope, phoenix, :not_shown)
      {:ok, view, _html} = live(conn, ~p"/gap")
      {:ok, checked} = Paths.current(scope)
      generic_percent = generic.estimates[phoenix].credit.percent
      checked_percent = checked.estimates[phoenix].credit.percent
      assert checked_percent != generic_percent
      assert has_element?(view, "#helped-by-#{phoenix}", "#{checked_percent}%")

      view |> element("#gap-row-#{phoenix}") |> render_click()
      view |> element("#clear-check-#{phoenix}") |> render_click()

      assert has_element?(view, "#helped-by-#{phoenix}", "generic estimate")
      refute has_element?(view, "#check-detail-#{phoenix}")
      assert has_element?(view, "#gap-toast", "generic estimate")
      assert Learners.list_skip_checks(scope) == []
      assert List.first(Paths.versions(scope)).author == :you
      assert has_element?(view, "#helped-by-#{phoenix}", "#{generic_percent}%")
      assert has_element?(view, "#gap-row-#{phoenix}", "#{generic.estimates[phoenix].total} h")

      view |> element("#gap-toast-undo") |> render_click()

      assert has_element?(view, "#helped-by-#{phoenix} [data-basis=checked]")
      assert [%{skill_id: ^phoenix, verdict: :not_shown}] = Learners.list_skip_checks(scope)
      assert has_element?(view, "#helped-by-#{phoenix}", "#{checked_percent}%")
    end

    test "a check whose credit has gone still shows its detail and can be cleared", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      phoenix = carry_over(scope, skills)
      check!(scope, phoenix, :shown)
      Repo.delete_all(Transfer)
      {:ok, view, _html} = live(conn, ~p"/gap")

      refute has_element?(view, "#helped-by-#{phoenix} [data-part=helper]")
      view |> element("#gap-row-#{phoenix}") |> render_click()
      assert has_element?(view, "#check-detail-#{phoenix}")

      view |> element("#clear-check-#{phoenix}") |> render_click()

      assert Learners.list_skip_checks(scope) == []
      refute has_element?(view, "#check-detail-#{phoenix}")
      assert has_element?(view, "#gap-toast", "Cleared the check on Phoenix")
      refute has_element?(view, "#gap-toast", "generic estimate")
    end

    test "a clear_check event with no id says nothing changed instead of crashing", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      carry_over(scope, skills)
      {:ok, view, _html} = live(conn, ~p"/gap")

      render_hook(view, "clear_check", %{})
      assert has_element?(view, "#gap-action-error[role=alert]", "Nothing changed")
    end

    test "the helped-by cell names its basis in words, with no tooltip to hover for", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      phoenix = carry_over(scope, skills)
      {:ok, view, _html} = live(conn, ~p"/gap")

      assert has_element?(
               view,
               "#helped-by-#{phoenix} [data-part=credit-source][data-basis=generic]"
             )

      refute has_element?(view, "#helped-by-#{phoenix} [title]")

      check!(scope, phoenix, :shown)
      {:ok, view, _html} = live(conn, ~p"/gap")

      assert has_element?(
               view,
               "#helped-by-#{phoenix} [data-part=credit-source][data-basis=checked]",
               "checked"
             )

      refute has_element?(view, "#helped-by-#{phoenix} [title]")
      assert has_element?(view, "#helped-by-#{phoenix} [data-part=helper]", "Docker")
    end

    test "the summary draws hours from zero, minus what you know, equals your hours", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      carry_over(scope, skills)
      {:ok, plan} = Paths.current(scope)
      route = Paths.route(scope, plan)
      {:ok, view, _html} = live(conn, ~p"/gap")

      assert has_element?(view, "#summary-hours[data-value='#{plan.total_hours}']")
      assert has_element?(view, "#summary-known[data-value='#{route.saves}']")
      assert has_element?(view, "#summary-zero[data-value='#{plan.total_hours + route.saves}']")
      assert has_element?(view, "#summary-finish[data-date='#{plan.finish_date}']")
      refute has_element?(view, "#summary-was-hours")
    end

    test "a recorded check moves the summary and the finish, and the summary shows what it was",
         %{
           conn: conn,
           scope: scope,
           skills: skills
         } do
      phoenix = carry_over(scope, skills)
      {:ok, before} = Paths.current(scope)
      {:ok, view, _html} = live(conn, ~p"/gap")

      check!(scope, phoenix, :not_shown)
      {:ok, now} = Paths.current(scope)
      assert now.total_hours != before.total_hours
      send(view.pid, {:plan_changed, 0})

      assert has_element?(view, "#summary-hours[data-value='#{now.total_hours}']")
      assert has_element?(view, "#summary-was-hours[data-value='#{before.total_hours}']")
      assert has_element?(view, "#gap-summary[data-moved]")
    end

    test "the search adds a skill through the shared search panel", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      set_goal(scope, skills, [{"Phoenix", 3}])
      {:ok, view, _html} = live(conn, ~p"/gap")
      git = skills["Git"].id

      view |> form("#add-goal-skill-form", %{"add" => %{"q" => "Git"}}) |> render_change()
      assert has_element?(view, "#search-results #result-button-#{git}")
      refute has_element?(view, "#result-button-#{skills["Phoenix"].id}")

      view |> element("#result-button-#{git}") |> render_click()

      assert has_element?(view, "#gap-row-#{git}")
      refute has_element?(view, "#search-results #result-button-#{git}")
    end
  end

  test "a goal the coach sets elsewhere updates the open page", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    {:ok, view, _html} = live(conn, ~p"/gap")
    assert has_element?(view, "#gap-no-goal")

    {:ok, _} =
      Switchback.Coach.Tools.dispatch(scope, "set_goal", %{
        "kind" => "project",
        "title" => "Ship the API",
        "skills" => [%{"skill_id" => skills["Phoenix"].id, "target_level" => 3}]
      })

    refute has_element?(view, "#gap-no-goal")
    assert has_element?(view, "#gap-lede")
  end
end
