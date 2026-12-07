defmodule SwitchbackWeb.ProfileLiveTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest
  import SwitchbackWeb.ImportHelpers, only: [mount_live: 2]

  alias Switchback.GitHub.CacheEntry
  alias Switchback.GitHubFixtures, as: Fx
  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias Switchback.Repo
  alias Switchback.Skills.Skill

  setup %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    scope = Scope.for_learner(learner)

    elixir =
      Repo.insert!(%Skill{name: "Elixir", slug: "elixir", kind: :language, base_hours: 10.0})

    docker = Repo.insert!(%Skill{name: "Docker", slug: "docker", kind: :tool, base_hours: 5.0})

    %{
      conn: init_test_session(conn, %{"learner_id" => learner.id}),
      scope: scope,
      elixir: elixir,
      docker: docker
    }
  end

  defp put!(scope, skill, attrs) do
    {:ok, row} =
      Learners.put_profile_skill(scope, Map.merge(%{skill_id: skill.id, level: 2}, attrs))

    row
  end

  defp record!(scope, skill, attrs) do
    {:ok, row} =
      Learners.record_profile_skill(scope, Map.merge(%{skill_id: skill.id, level: 2}, attrs))

    row
  end

  defp read_github(view) do
    Repo.delete_all(CacheEntry)
    view |> form("#github-import-form", %{"username" => Fx.username()}) |> render_submit()
    render_async(view, 2_000)
  end

  @tag :capture_log
  test "a thin GitHub import shows a notice that opens an estimate row; a rich one hides it", %{
    conn: conn
  } do
    js =
      Repo.insert!(%Skill{
        name: "JavaScript",
        slug: "javascript",
        kind: :language,
        base_hours: 10.0
      })

    view = mount_live(conn, ~p"/profile")

    Fx.stub()
    read_github(view)
    assert has_element?(view, "#thin-import-notice")
    view |> element("#thin-import-edit") |> render_click()
    assert has_element?(view, "#toggle-#{js.id}[aria-expanded=true]")
    levels = "#levels-#{js.id}"
    assert_push_event(view, "sb:focus", %{to: ^levels})

    one_each =
      for lang <- ~w(Elixir Rust Ruby Python Shell),
          do: Fx.repo(lang, %{"language" => lang, "created_at" => "2026-06-01T00:00:00Z"})

    Fx.stub(repos: one_each, tree: fn conn, _name -> Req.Test.json(conn, Fx.tree([])) end)
    read_github(view)
    assert has_element?(view, "#thin-import-notice")

    Fx.stub(repos: for(n <- 1..6, do: Fx.repo("app-#{n}")))
    read_github(view)
    refute has_element?(view, "#thin-import-notice")
  end

  test "without a learner it goes back to the start page calmly" do
    assert {:error, {:redirect, %{to: "/"}}} = live(build_conn(), ~p"/profile")
  end

  test "searching offers skills and adding one puts it in the profile", %{
    conn: conn,
    scope: scope,
    elixir: elixir
  } do
    {:ok, view, _html} = live(conn, ~p"/profile")

    view |> form("#add-skill-form", %{"add" => %{"q" => "elix"}}) |> render_change()
    assert has_element?(view, "#search-result-#{elixir.id}")

    view |> element("#result-button-#{elixir.id}") |> render_click()

    assert has_element?(view, "#skill-#{elixir.id}")
    refute has_element?(view, "#profile-empty")
    assert [%{skill_id: id, source: :manual}] = Learners.list_profile(scope)
    assert id == elixir.id
  end

  test "a search with no matches shows the empty state", %{conn: conn, elixir: elixir} do
    {:ok, view, _html} = live(conn, ~p"/profile")

    view |> form("#add-skill-form", %{"add" => %{"q" => "zzzz"}}) |> render_change()
    assert has_element?(view, "#search-empty")

    view |> form("#add-skill-form", %{"add" => %{"q" => "elix"}}) |> render_change()
    refute has_element?(view, "#search-empty")
    assert has_element?(view, "#search-result-#{elixir.id}")

    view |> form("#add-skill-form", %{"add" => %{"q" => ""}}) |> render_change()
    refute has_element?(view, "#search-empty")
  end

  test "adding a skill already held keeps its level and says so", %{
    conn: conn,
    scope: scope,
    elixir: elixir
  } do
    put!(scope, elixir, %{level: 4})
    {:ok, view, _html} = live(conn, ~p"/profile")

    render_hook(view, "add_result", %{"id" => to_string(elixir.id)})

    assert has_element?(view, "#flash-info", "already in your profile")
    assert [%{level: 4}] = Learners.list_profile(scope)
  end

  test "submitting the GitHub form with a blank name asks for a username and reads nothing", %{
    conn: conn,
    scope: scope
  } do
    {:ok, view, _html} = live(conn, ~p"/profile")

    view |> form("#github-import-form", %{"username" => "   "}) |> render_submit()

    assert has_element?(view, "#import-error[role=alert]", "Type a GitHub username first.")
    assert has_element?(view, "#github-import-input[aria-invalid=true]")
    assert Learners.list_profile(scope) == []
  end

  describe "bad client input" do
    test "non-numeric ids neither crash nor change anything", %{
      conn: conn,
      scope: scope,
      elixir: elixir
    } do
      put!(scope, elixir, %{level: 3})
      {:ok, view, _html} = live(conn, ~p"/profile")

      for {event, payload} <- [
            {"add_result", %{"id" => "abc"}},
            {"confirm", %{"id" => "abc"}},
            {"remove", %{"id" => "abc"}},
            {"update_row", %{"row" => %{"skill_id" => "abc", "level" => "2", "years" => "1"}}},
            {"update_row", %{"row" => %{"level" => "2"}}}
          ] do
        assert render_hook(view, event, payload) =~ "profile-heading"
      end

      assert has_element?(view, "#profile-action-error[role=alert]")
      refute has_element?(view, "#flash-error")
      assert [%{level: 3}] = Learners.list_profile(scope)
    end

    test "another learner's custom skill is refused calmly", %{conn: conn, scope: scope} do
      {:ok, other} = Learners.create_learner()

      foreign =
        Repo.insert!(%Skill{
          name: "Theirs",
          slug: "theirs",
          kind: :tool,
          base_hours: 1.0,
          learner_id: other.id
        })

      {:ok, view, _html} = live(conn, ~p"/profile")
      render_hook(view, "add_result", %{"id" => to_string(foreign.id)})

      assert has_element?(view, "#profile-action-error[role=alert]")
      assert Learners.list_profile(scope) == []
    end

    test "confirming or removing a skill that is not held flashes an error", %{
      conn: conn,
      elixir: elixir
    } do
      {:ok, view, _html} = live(conn, ~p"/profile")

      render_hook(view, "confirm", %{"id" => to_string(elixir.id)})
      assert has_element?(view, "#profile-action-error[role=alert]")

      render_hook(view, "remove", %{"id" => to_string(elixir.id)})
      assert has_element?(view, "#profile-action-error[role=alert]")
    end
  end

  test "submitting the search adds the first match, or says nothing matched", %{
    conn: conn,
    scope: scope
  } do
    {:ok, view, _html} = live(conn, ~p"/profile")

    html = view |> form("#add-skill-form", %{"add" => %{"q" => "zzzz"}}) |> render_submit()
    assert html =~ "add-skill-q-error"
    assert Learners.list_profile(scope) == []

    view |> form("#add-skill-form", %{"add" => %{"q" => "dock"}}) |> render_submit()
    assert [_] = Learners.list_profile(scope)
  end

  test "changing the level and years saves them", %{conn: conn, scope: scope, elixir: elixir} do
    put!(scope, elixir, %{level: 2})
    {:ok, view, _html} = live(conn, ~p"/profile")

    assert has_element?(view, "#level-#{elixir.id}-2[checked]")

    view
    |> form("#row-form-#{elixir.id}", %{"row" => %{"level" => "4", "years" => "3.5"}})
    |> render_change()

    assert [%{level: 4, years: 3.5}] = Learners.list_profile(scope)
    assert has_element?(view, "#level-#{elixir.id}-4[checked]")
  end

  test "a row's level label links to its line in the folded level rubric", %{
    conn: conn,
    scope: scope,
    elixir: elixir
  } do
    put!(scope, elixir, %{level: 3})
    {:ok, view, _html} = live(conn, ~p"/profile")

    assert has_element?(
             view,
             "#level-rubric-toggle[aria-controls=level-rubric][aria-expanded=false]"
           )

    assert has_element?(view, "#level-rubric[hidden] #rubric-3")
    assert has_element?(view, "#level-link-#{elixir.id}[href='#rubric-3']")

    view
    |> form("#row-form-#{elixir.id}", %{"row" => %{"level" => "5"}})
    |> render_change()

    assert has_element?(view, "#level-link-#{elixir.id}[href='#rubric-5']")
  end

  test "the level control is a labelled group of radios", %{
    conn: conn,
    scope: scope,
    elixir: elixir
  } do
    put!(scope, elixir, %{level: 3})
    {:ok, view, _html} = live(conn, ~p"/profile")

    assert has_element?(view, "#levels-#{elixir.id}[role=radiogroup][aria-labelledby]")
    assert has_element?(view, "#levels-#{elixir.id} input[type=radio]")
    assert render(view) =~ "Elixir level"
  end

  test "an unconfirmed row is marked Estimate and one Confirm confirms only it", %{
    conn: conn,
    scope: scope,
    elixir: elixir,
    docker: docker
  } do
    record!(scope, elixir, %{source: :github, evidence: "6 repos use it"})
    record!(scope, docker, %{source: :cv})
    {:ok, view, _html} = live(conn, ~p"/profile")

    assert has_element?(view, "#skill-#{elixir.id} [data-inferred]")
    assert has_element?(view, "#evidence-#{elixir.id}", "6 repos use it")
    assert has_element?(view, "#source-#{elixir.id}", "GitHub")
    assert has_element?(view, "#source-#{docker.id}", "CV")

    view |> element("#confirm-#{elixir.id}") |> render_click()

    refute has_element?(view, "#confirm-#{elixir.id}")
    refute has_element?(view, "#skill-#{elixir.id} [data-inferred]")
    assert has_element?(view, "#confirm-#{docker.id}")
    assert [%{confirmed: true}, %{confirmed: false}] = Learners.list_profile(scope)
  end

  test "Confirm all confirms every row and then disappears", %{
    conn: conn,
    scope: scope,
    elixir: elixir,
    docker: docker
  } do
    record!(scope, elixir, %{source: :github})
    record!(scope, docker, %{source: :answer})
    {:ok, view, _html} = live(conn, ~p"/profile")

    view |> element("#confirm-all") |> render_click()

    refute has_element?(view, "#confirm-all")
    refute has_element?(view, "[data-inferred]")
    assert Enum.all?(Learners.list_profile(scope), & &1.confirmed)
  end

  test "removing a skill offers Undo, which brings back the row with its level and years", %{
    conn: conn,
    scope: scope,
    elixir: elixir
  } do
    put!(scope, elixir, %{level: 4, years: 2.5})
    {:ok, view, _html} = live(conn, ~p"/profile")

    view |> element("#remove-#{elixir.id}") |> render_click()

    assert has_element?(view, "#profile-toast", "Removed Elixir")
    refute has_element?(view, "#skill-#{elixir.id}")
    assert has_element?(view, "#profile-empty")
    assert Learners.list_profile(scope) == []

    view |> element("#profile-toast-undo") |> render_click()

    assert has_element?(view, "#skill-#{elixir.id}")
    refute has_element?(view, "#profile-toast")
    assert [%{level: 4, years: 2.5}] = Learners.list_profile(scope)
  end

  test "skills sit under their family heading", %{
    conn: conn,
    scope: scope,
    elixir: elixir,
    docker: docker
  } do
    put!(scope, elixir, %{})
    put!(scope, docker, %{})
    {:ok, view, _html} = live(conn, ~p"/profile")

    assert has_element?(view, "#family-language #skill-#{elixir.id}")
    assert has_element?(view, "#family-tool #skill-#{docker.id}")
    assert has_element?(view, "#family-framework[hidden]")
  end

  describe "estimate, then confirm" do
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

    test "a skill added by hand is saved confirmed, with no Estimate tag", %{
      conn: conn,
      scope: scope,
      elixir: elixir
    } do
      {:ok, view, _html} = live(conn, ~p"/profile")

      render_hook(view, "add_result", %{"id" => to_string(elixir.id)})

      assert has_element?(view, "#skill-#{elixir.id}")
      refute has_element?(view, "#skill-#{elixir.id} [data-inferred]")
      refute has_element?(view, "#confirm-#{elixir.id}")
      assert [%{source: :manual, confirmed: true}] = Learners.list_profile(scope)
    end

    test "failure row 1: with the coach off, an estimate row has Confirm and the level control",
         %{conn: conn, scope: scope, elixir: elixir, docker: docker} do
      coach_key(nil)
      record!(scope, elixir, %{source: :github})
      put!(scope, docker, %{}) |> then(&Learners.confirm_profile_skill(scope, &1.skill_id))
      {:ok, view, _html} = live(conn, ~p"/profile")

      refute has_element?(view, "#check-levels")
      assert has_element?(view, "#to-goal")
      assert has_element?(view, "#levels-#{elixir.id} input[type=radio]")
      assert has_element?(view, "#skill-#{elixir.id} #confirm-row-#{elixir.id}")
      refute has_element?(view, "#skill-#{docker.id} button", "Confirm")

      view |> element("#confirm-row-#{elixir.id}") |> render_click()

      refute has_element?(view, "#skill-#{elixir.id} [data-inferred]")
      assert Enum.all?(Learners.list_profile(scope), & &1.confirmed)
    end

    test "with the coach on, Check my levels is the one primary until no estimate remains", %{
      conn: conn,
      scope: scope,
      elixir: elixir
    } do
      coach_key("test-key-not-real")
      record!(scope, elixir, %{source: :github})
      {:ok, view, _html} = live(conn, ~p"/profile")

      assert has_element?(
               view,
               "#check-levels-field #check-levels",
               "Check my levels with the coach"
             )

      refute has_element?(view, "#confirm-row-#{elixir.id}")
      assert has_element?(view, "#to-goal")

      view |> element("#confirm-all") |> render_click()

      refute has_element?(view, "#check-levels-field")
      assert has_element?(view, "#continue-field #to-goal")
    end

    test "changing an estimate's level or years by hand confirms it; an untouched one stays an estimate",
         %{conn: conn, scope: scope, elixir: elixir, docker: docker} do
      git = Repo.insert!(%Skill{name: "Git", slug: "git", kind: :tool, base_hours: 5.0})
      record!(scope, elixir, %{source: :github})
      record!(scope, docker, %{source: :cv})
      record!(scope, git, %{source: :coach})
      {:ok, view, _html} = live(conn, ~p"/profile")

      render_hook(view, "update_row", %{
        "row" => %{"skill_id" => to_string(elixir.id), "level" => "4", "years" => ""}
      })

      render_hook(view, "update_row", %{
        "row" => %{"skill_id" => to_string(docker.id), "level" => "2", "years" => "3"}
      })

      for skill <- [elixir, docker] do
        refute has_element?(view, "#skill-#{skill.id} [data-inferred]")
        refute has_element?(view, "#confirm-#{skill.id}")
      end

      assert has_element?(view, "#skill-#{git.id} [data-inferred]")
      assert has_element?(view, "#confirm-#{git.id}")

      rows =
        Map.new(Learners.list_profile(scope), &{&1.skill_id, {&1.level, &1.years, &1.confirmed}})

      assert rows == %{
               elixir.id => {4, nil, true},
               docker.id => {2, 3.0, true},
               git.id => {2, nil, false}
             }
    end

    test "years out of range save nothing and say so at the field and in the summary", %{
      conn: conn,
      scope: scope,
      elixir: elixir
    } do
      record!(scope, elixir, %{source: :github, level: 3, years: 2.5})
      {:ok, view, _html} = live(conn, ~p"/profile")
      message = ~r/^\s*Not saved: enter 0 to 80 years\.\s*$/

      for years <- ["100", "-1"] do
        render_hook(view, "update_row", %{
          "row" => %{"skill_id" => to_string(elixir.id), "level" => "3", "years" => years}
        })

        assert has_element?(view, "#years-#{elixir.id}-error", message)

        assert has_element?(
                 view,
                 "#years-#{elixir.id}[aria-invalid=true][aria-describedby='years-#{elixir.id}-error']"
               )

        assert has_element?(view, "#years-cell-#{elixir.id}", "2.5")
        assert [%{years: 2.5, confirmed: false}] = Learners.list_profile(scope)
      end

      render_hook(view, "update_row", %{
        "row" => %{"skill_id" => to_string(elixir.id), "level" => "9", "years" => "100"}
      })

      assert has_element?(view, "#row-errors-#{elixir.id} a[href='#years-#{elixir.id}']", message)
    end
  end

  describe "arriving from Start" do
    test "?add=1 opens the add-skill search and focuses it", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/profile?add=1")

      refute has_element?(view, "#add-skill-panel[hidden]")
      assert has_element?(view, "#add-skill-toggle[aria-expanded=true]")
      assert has_element?(view, "#add-skill-q[autofocus]")
    end
  end

  test "the Skill profile tab is the current page", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/profile")

    assert has_element?(view, "#stage-profile[aria-current=page]")
  end

  describe "the stage marks" do
    test "once a path exists the ribbon moves to Progress check and Gap and Path show done", %{
      conn: conn,
      scope: scope,
      elixir: elixir
    } do
      put!(scope, elixir, %{})

      {:ok, _} =
        Learners.set_goal(scope, %{
          kind: :role,
          title: "Backend developer",
          skills: [%{skill_id: elixir.id, target_level: 3}]
        })

      {:ok, view, _html} = live(conn, ~p"/profile")
      assert has_element?(view, "#stages #stage-gap [data-ribbon]")
      refute has_element?(view, "#stage-gap", "done")

      {:ok, _} = Switchback.Paths.current_with_version(scope)
      {:ok, view, _html} = live(conn, ~p"/profile")

      assert has_element?(view, "#stages #stage-progress [data-ribbon]")
      assert has_element?(view, "#stage-gap", "done")
      assert has_element?(view, "#stage-path", "done")
    end
  end

  describe "the continue field once a path exists" do
    test "points at today's session, never at setting a goal", %{
      conn: conn,
      scope: scope,
      elixir: elixir
    } do
      put!(scope, elixir, %{})

      {:ok, _} =
        Learners.set_goal(scope, %{
          kind: :role,
          title: "Backend developer",
          skills: [%{skill_id: elixir.id, target_level: 3}]
        })

      {:ok, _} = Switchback.Paths.current_with_version(scope)
      {:ok, view, _html} = live(conn, ~p"/profile")

      assert has_element?(view, "section#continue-field #to-progress", "Open Progress check")
      assert has_element?(view, "#continue-field [data-ribbon]")
      refute has_element?(view, "#to-goal")
    end
  end

  describe "the book look" do
    test "without a goal the continue field leads to Goal and carries the ribbon", %{
      conn: conn
    } do
      {:ok, view, _html} = live(conn, ~p"/profile")

      assert has_element?(view, "section#continue-field #to-goal", "Continue to Goal")
      assert has_element?(view, "#continue-field [data-ribbon]")
    end

    test "the running head shows with a goal and gives way to Set a goal without one", %{
      conn: conn,
      scope: scope
    } do
      {:ok, view, _html} = live(conn, ~p"/profile")
      refute has_element?(view, "#running-head")
      assert has_element?(view, "#no-goal #set-goal")

      {:ok, _} = Learners.set_goal(scope, %{kind: :project, title: "Ship it", skills: []})
      {:ok, view, _html} = live(conn, ~p"/profile")

      assert has_element?(view, "#running-head", "Ship it")
      assert has_element?(view, "#running-head #change-goal")
      refute has_element?(view, "#no-goal")
    end

    test "rows are one table with a caption, and a row opens on request, one at a time", %{
      conn: conn,
      scope: scope,
      elixir: elixir,
      docker: docker
    } do
      record!(scope, elixir, %{source: :github, evidence: "6 repos use it"})
      put!(scope, docker, %{})
      {:ok, view, _html} = live(conn, ~p"/profile")

      assert has_element?(view, "table#skills-table caption")
      assert has_element?(view, "#toggle-#{elixir.id}[aria-expanded=false]")
      assert has_element?(view, "#skill-detail-#{elixir.id}[hidden]")

      view |> element("#toggle-#{elixir.id}") |> render_click()
      assert has_element?(view, "#toggle-#{elixir.id}[aria-expanded=true]")
      refute has_element?(view, "#skill-detail-#{elixir.id}[hidden]")

      view |> element("#toggle-#{docker.id}") |> render_click()
      refute has_element?(view, "#skill-detail-#{docker.id}[hidden]")
      assert has_element?(view, "#toggle-#{elixir.id}[aria-expanded=false]")
      assert has_element?(view, "#skill-detail-#{elixir.id}[hidden]")

      view |> element("#toggle-#{docker.id}") |> render_click()
      assert has_element?(view, "#skill-detail-#{docker.id}[hidden]")
    end

    test "two bad values in one row lead with a summary that links to both fields",
         %{conn: conn, scope: scope, elixir: elixir} do
      put!(scope, elixir, %{level: 3, years: 2.5})
      {:ok, view, _html} = live(conn, ~p"/profile")

      render_hook(view, "update_row", %{
        "row" => %{"skill_id" => to_string(elixir.id), "level" => "9", "years" => "-3"}
      })

      assert has_element?(view, "#row-errors-#{elixir.id}[role=alert]", "2 things to fix")
      assert has_element?(view, "#row-errors-#{elixir.id} a[href='#years-#{elixir.id}']")
      assert has_element?(view, "#row-errors-#{elixir.id} a[href='#levels-#{elixir.id}']")
      assert has_element?(view, "#levels-#{elixir.id}[role=radiogroup][tabindex='-1']")
    end

    test "a bad write shows its error beside the field and the row form shows the stored value",
         %{conn: conn, scope: scope, elixir: elixir} do
      put!(scope, elixir, %{level: 3, years: 2.5})
      {:ok, view, _html} = live(conn, ~p"/profile")

      render_hook(view, "update_row", %{
        "row" => %{"skill_id" => to_string(elixir.id), "level" => "4", "years" => "-3"}
      })

      assert has_element?(view, "#years-#{elixir.id}-error")
      assert has_element?(view, "#level-#{elixir.id}-3[checked]")
      refute has_element?(view, "#level-#{elixir.id}-4[checked]")
      assert has_element?(view, "#years-#{elixir.id}[value='2.5']")
      refute has_element?(view, "#skill-detail-#{elixir.id}[hidden]")
      assert [%{level: 3, years: 2.5}] = Learners.list_profile(scope)
    end

    test "focus moves to the row's button after Confirm, and onward after Remove", %{
      conn: conn,
      scope: scope,
      elixir: elixir,
      docker: docker
    } do
      record!(scope, elixir, %{source: :github})
      record!(scope, docker, %{source: :cv})
      {:ok, view, _html} = live(conn, ~p"/profile")

      view |> element("#confirm-#{elixir.id}") |> render_click()
      assert_push_event(view, "sb:focus", %{to: to})
      assert to == "#toggle-#{elixir.id}"

      view |> element("#remove-#{docker.id}") |> render_click()
      assert_push_event(view, "sb:focus", %{to: to})
      assert to == "#toggle-#{elixir.id}"

      view |> element("#remove-#{elixir.id}") |> render_click()
      assert_push_event(view, "sb:focus", %{to: to})
      assert to == "#add-skill-toggle"
    end

    test "Add a skill opens on request, and is open while the profile is empty", %{
      conn: conn,
      scope: scope,
      elixir: elixir
    } do
      {:ok, empty, _html} = live(conn, ~p"/profile")
      refute has_element?(empty, "#add-skill-panel[hidden]")

      put!(scope, elixir, %{})
      {:ok, view, _html} = live(conn, ~p"/profile")
      assert has_element?(view, "#add-skill-panel[hidden]")
      assert has_element?(view, "#add-skill-toggle[aria-controls=add-skill-panel]")
    end

    test "GitHub import is a card-head control once skills exist, and the open well while empty",
         %{
           conn: conn,
           scope: scope,
           elixir: elixir
         } do
      {:ok, empty, _html} = live(conn, ~p"/profile")
      refute has_element?(empty, "#github-import-toggle")
      refute has_element?(empty, "#github-import[hidden]")

      put!(scope, elixir, %{})
      {:ok, view, _html} = live(conn, ~p"/profile")
      assert has_element?(view, "#github-import-toggle[aria-controls=github-import]")
      assert has_element?(view, "#github-import[hidden]")
      assert has_element?(view, "#github-import-form")
    end

    test "an empty Years and Last used cell is announced in words and its dash is hidden from readers",
         %{
           conn: conn,
           scope: scope,
           elixir: elixir
         } do
      record!(scope, elixir, %{source: :github})
      {:ok, view, _html} = live(conn, ~p"/profile")

      assert has_element?(view, "#years-cell-#{elixir.id} [aria-hidden=true]", "—")
      assert has_element?(view, "#years-cell-#{elixir.id} .sr-only", "no years given")
      assert has_element?(view, "#last-used-cell-#{elixir.id} [aria-hidden=true]", "—")
      assert has_element?(view, "#last-used-cell-#{elixir.id} .sr-only", "not known")
    end

    test "the Years and Last used columns appear only once a row has a value", %{
      conn: conn,
      scope: scope,
      elixir: elixir,
      docker: docker
    } do
      put!(scope, elixir, %{})
      put!(scope, docker, %{})
      {:ok, view, _html} = live(conn, ~p"/profile")
      assert has_element?(view, "#skills-table[data-no-years][data-no-last-used]")

      view
      |> form("#row-form-#{elixir.id}", %{"row" => %{"level" => "2", "years" => "3"}})
      |> render_change()

      refute has_element?(view, "#skills-table[data-no-years]")
      assert has_element?(view, "#skills-table[data-no-last-used]")
    end
  end
end
