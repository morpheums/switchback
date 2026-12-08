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
    render_async(view)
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
    assert_push_event(view, "sb:focus", %{to: "#level-" <> checked})
    assert has_element?(view, "#level-#{checked}[checked]")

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

  test "a picked skill waits for its level: Add is disabled until one is chosen, then saves it confirmed",
       %{conn: conn, scope: scope, elixir: elixir} do
    {:ok, view, _html} = live(conn, ~p"/profile")

    view |> form("#add-skill-form", %{"add" => %{"q" => "elix"}}) |> render_change()
    view |> element("#result-button-#{elixir.id}") |> render_click()

    assert has_element?(view, "#add-line-form", "Elixir")
    assert has_element?(view, "#add-save[disabled]")
    assert has_element?(view, "#add-reason", "Pick a level first")
    assert Learners.list_profile(scope) == []

    view |> form("#add-line-form", %{"add_line" => %{"level" => "3"}}) |> render_change()
    refute has_element?(view, "#add-save[disabled]")
    refute has_element?(view, "#add-reason")

    view |> form("#add-line-form") |> render_submit()

    assert has_element?(view, "#skill-#{elixir.id}")
    refute has_element?(view, "#add-line-form")
    refute has_element?(view, "#skill-#{elixir.id} [data-inferred]")

    assert [%{skill_id: id, level: 3, source: :manual, confirmed: true}] =
             Learners.list_profile(scope)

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
            {"apply", %{"draft" => %{"level" => "2"}}},
            {"add_save", %{"add_line" => %{"level" => "2"}}},
            {"add_result", %{"id" => "abc"}},
            {"confirm", %{"id" => "abc"}},
            {"remove", %{"id" => "abc"}}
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

  test "submitting the search picks the first match for the add line, or says nothing matched", %{
    conn: conn,
    scope: scope,
    docker: docker
  } do
    {:ok, view, _html} = live(conn, ~p"/profile")

    html = view |> form("#add-skill-form", %{"add" => %{"q" => "zzzz"}}) |> render_submit()
    assert html =~ "add-skill-q-error"

    view |> form("#add-skill-form", %{"add" => %{"q" => "dock"}}) |> render_submit()
    assert has_element?(view, "#add-line-form", docker.name)
    assert Learners.list_profile(scope) == []
  end

  describe "the row editor" do
    defp open_row(view, skill), do: view |> element("#toggle-#{skill.id}") |> render_click()

    defp draft(view, skill, params),
      do: view |> form("#editor-form-#{skill.id}", %{"draft" => params}) |> render_change()

    test "changes stay a draft until Apply, which saves them confirmed; Undo puts the estimate back",
         %{conn: conn, scope: scope, elixir: elixir} do
      record!(scope, elixir, %{source: :github, level: 2, years: 1.0, evidence: "6 repos use it"})
      {:ok, view, _html} = live(conn, ~p"/profile")

      open_row(view, elixir)

      draft(view, elixir, %{
        "level" => "4",
        "years" => "6",
        "last_month" => "4",
        "last_year" => "2026"
      })

      assert has_element?(view, "#unsaved-#{elixir.id}", "Unsaved changes")
      assert has_element?(view, "#years-was-#{elixir.id}", "was 1")
      assert [%{level: 2, years: 1.0, confirmed: false}] = Learners.list_profile(scope)

      view |> form("#editor-form-#{elixir.id}") |> render_submit()

      assert [%{level: 4, years: 6.0, last_used_on: ~D[2026-04-01], confirmed: true}] =
               Learners.list_profile(scope)

      assert has_element?(
               view,
               "#profile-toast[role=status]",
               "Saved: Elixir · 4 Strong, 6 years"
             )

      assert has_element?(view, "#toggle-#{elixir.id}[aria-expanded=false]")
      assert has_element?(view, "#years-cell-#{elixir.id}", "6")

      view |> element("#profile-toast-undo") |> render_click()

      assert [
               %{
                 level: 2,
                 years: 1.0,
                 last_used_on: nil,
                 source: :github,
                 evidence: "6 repos use it",
                 confirmed: false
               }
             ] = Learners.list_profile(scope)

      assert has_element?(view, "#skill-#{elixir.id} [data-inferred]")
    end

    test "Cancel drops the draft and closes the editor", %{
      conn: conn,
      scope: scope,
      elixir: elixir
    } do
      put!(scope, elixir, %{level: 3})
      {:ok, view, _html} = live(conn, ~p"/profile")

      open_row(view, elixir)
      draft(view, elixir, %{"level" => "5"})
      view |> element("#cancel-#{elixir.id}") |> render_click()

      assert has_element?(view, "#skill-detail-#{elixir.id}[hidden]")
      assert [%{level: 3}] = Learners.list_profile(scope)

      open_row(view, elixir)
      assert has_element?(view, "#level-#{elixir.id}-3[checked]")
      refute has_element?(view, "#unsaved-#{elixir.id}")
    end

    test "with unsaved changes, another row stays shut and the editor asks to apply or cancel", %{
      conn: conn,
      scope: scope,
      elixir: elixir,
      docker: docker
    } do
      put!(scope, elixir, %{level: 3})
      put!(scope, docker, %{level: 2})
      {:ok, view, _html} = live(conn, ~p"/profile")

      open_row(view, elixir)
      draft(view, elixir, %{"level" => "4"})
      open_row(view, docker)

      assert has_element?(
               view,
               "#editor-guard-#{elixir.id}",
               "Apply or cancel your changes to Elixir first"
             )

      assert has_element?(view, "#toggle-#{docker.id}[aria-expanded=false]")
      assert has_element?(view, "#level-#{elixir.id}-4[checked]")
      apply = "#apply-#{elixir.id}"
      assert_push_event(view, "sb:focus", %{to: ^apply})

      open_row(view, elixir)
      assert has_element?(view, "#toggle-#{elixir.id}[aria-expanded=true]")
      assert [%{level: 3}, %{level: 2}] = Learners.list_profile(scope)
    end

    test "years far from the level suggest a level, which only moves the draft", %{
      conn: conn,
      scope: scope,
      elixir: elixir
    } do
      put!(scope, elixir, %{level: 4, years: 0.0})
      {:ok, view, _html} = live(conn, ~p"/profile")

      assert has_element?(view, "#years-mark-#{elixir.id}", "0 years usually reads as 1 · Novice")

      open_row(view, elixir)
      draft(view, elixir, %{"years" => "3"})
      refute has_element?(view, "#use-level-#{elixir.id}")

      draft(view, elixir, %{"years" => "0"})
      assert has_element?(view, "#suggest-#{elixir.id}", "0 years usually reads as 1 · Novice.")

      view |> element("#use-level-#{elixir.id}", "Use 1 · Novice") |> render_click()

      assert has_element?(view, "#level-#{elixir.id}-1[checked]")
      refute has_element?(view, "#use-level-#{elixir.id}")
      assert [%{level: 4}] = Learners.list_profile(scope)
    end

    test "0 years at level 2 suggests Novice, while 1 year at level 2 suggests nothing", %{
      conn: conn,
      scope: scope,
      elixir: elixir
    } do
      put!(scope, elixir, %{level: 2, years: 1.0})
      {:ok, view, _html} = live(conn, ~p"/profile")
      open_row(view, elixir)

      refute has_element?(view, "#use-level-#{elixir.id}")

      draft(view, elixir, %{"years" => "0"})
      assert has_element?(view, "#suggest-#{elixir.id}", "0 years usually reads as 1 · Novice.")
      assert has_element?(view, "#use-level-#{elixir.id}", "Use 1 · Novice")

      draft(view, elixir, %{"level" => "1"})
      refute has_element?(view, "#use-level-#{elixir.id}")
    end

    test "last used is a month and a year select that save as the first of the month", %{
      conn: conn,
      scope: scope,
      elixir: elixir
    } do
      put!(scope, elixir, %{level: 3, last_used_on: ~D[2024-05-01]})
      {:ok, view, _html} = live(conn, ~p"/profile")
      open_row(view, elixir)

      assert has_element?(
               view,
               "select#last-used-#{elixir.id} option[selected][value='5']",
               "May"
             )

      assert has_element?(
               view,
               "select#last-used-year-#{elixir.id} option[selected][value='2024']"
             )

      refute has_element?(view, "input[type=month]")

      draft(view, elixir, %{"last_month" => "11", "last_year" => "2025"})
      view |> form("#editor-form-#{elixir.id}") |> render_submit()
      assert [%{last_used_on: ~D[2025-11-01]}] = Learners.list_profile(scope)

      open_row(view, elixir)
      draft(view, elixir, %{"last_month" => "", "last_year" => ""})
      view |> form("#editor-form-#{elixir.id}") |> render_submit()
      assert [%{last_used_on: nil}] = Learners.list_profile(scope)
    end

    test "choosing only a month or only a year fills the other so the date is whole", %{
      conn: conn,
      scope: scope,
      elixir: elixir
    } do
      put!(scope, elixir, %{level: 3})
      {:ok, view, _html} = live(conn, ~p"/profile")
      open_row(view, elixir)

      draft(view, elixir, %{"last_month" => "3", "last_year" => ""})
      this_year = Date.utc_today().year

      assert has_element?(
               view,
               "select#last-used-year-#{elixir.id} option[selected][value='#{this_year}']"
             )

      view |> form("#editor-form-#{elixir.id}") |> render_submit()
      assert [%{last_used_on: date}] = Learners.list_profile(scope)
      assert {date.year, date.month, date.day} == {this_year, 3, 1}
    end

    test "a level change is announced once, by a polite live region holding only the new line", %{
      conn: conn,
      scope: scope,
      elixir: elixir
    } do
      put!(scope, elixir, %{level: 3})
      {:ok, view, _html} = live(conn, ~p"/profile")
      open_row(view, elixir)

      assert has_element?(
               view,
               "#levels-#{elixir.id}[aria-describedby='rubric-line-#{elixir.id}']"
             )

      assert has_element?(
               view,
               "#rubric-live-#{elixir.id}.sr-only[aria-live=polite]",
               "built and shipped real work"
             )

      draft(view, elixir, %{"level" => "5"})

      assert has_element?(view, "#rubric-live-#{elixir.id}", "others rely on you")
      refute has_element?(view, "#rubric-live-#{elixir.id}", "built and shipped real work")
    end

    test "the level is five labelled radios with the chosen level's rubric line", %{
      conn: conn,
      scope: scope,
      elixir: elixir
    } do
      put!(scope, elixir, %{level: 3})
      {:ok, view, _html} = live(conn, ~p"/profile")
      open_row(view, elixir)

      assert has_element?(view, "#levels-#{elixir.id}[role=radiogroup] legend", "Level of Elixir")

      for {name, n} <- Enum.with_index(~w(Novice Beginner Working Strong Expert), 1) do
        assert has_element?(view, "label[for=level-#{elixir.id}-#{n}]", "#{n} #{name}")
      end

      assert has_element?(view, "#level-#{elixir.id}-3[checked]")
      assert has_element?(view, "#rubric-line-#{elixir.id}", "built and shipped real work")

      draft(view, elixir, %{"level" => "5"})
      assert has_element?(view, "#rubric-line-#{elixir.id}", "others rely on you")
      assert has_element?(view, "#level-rubric[hidden] #rubric-5")
    end

    test "a refused Apply keeps the draft and says why beside the field", %{
      conn: conn,
      scope: scope,
      elixir: elixir
    } do
      record!(scope, elixir, %{source: :github, level: 3, years: 2.5})
      {:ok, view, _html} = live(conn, ~p"/profile")
      open_row(view, elixir)

      view
      |> form("#editor-form-#{elixir.id}", %{"draft" => %{"level" => "4", "years" => "100"}})
      |> render_submit()

      assert has_element?(
               view,
               "#years-#{elixir.id}-error",
               ~r/^\s*Not saved: enter 0 to 80 years\.\s*$/
             )

      assert has_element?(
               view,
               "#years-#{elixir.id}[value='100'][aria-invalid=true][aria-describedby='years-#{elixir.id}-error']"
             )

      assert has_element?(view, "#level-#{elixir.id}-4[checked]")
      assert has_element?(view, "#years-cell-#{elixir.id}", "2.5")
      assert [%{level: 3, years: 2.5, confirmed: false}] = Learners.list_profile(scope)
    end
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

    view |> element("#confirm-row-#{elixir.id}") |> render_click()

    refute has_element?(view, "#confirm-row-#{elixir.id}")
    refute has_element?(view, "#skill-#{elixir.id} [data-inferred]")
    assert has_element?(view, "#confirm-row-#{docker.id}")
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

    view |> element("#toggle-#{elixir.id}") |> render_click()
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

    test "failure row 1: with the coach off, an estimate row has Confirm and the level control",
         %{conn: conn, scope: scope, elixir: elixir, docker: docker} do
      coach_key(nil)
      record!(scope, elixir, %{source: :github})
      put!(scope, docker, %{}) |> then(&Learners.confirm_profile_skill(scope, &1.skill_id))
      {:ok, view, _html} = live(conn, ~p"/profile")

      refute has_element?(view, "#check-levels")
      assert has_element?(view, "#to-goal")
      view |> element("#toggle-#{elixir.id}") |> render_click()
      assert has_element?(view, "#levels-#{elixir.id} input[type=radio]")
      assert has_element?(view, "#skill-#{elixir.id} #confirm-row-#{elixir.id}")
      refute has_element?(view, "#skill-#{docker.id} button", "Confirm")

      view |> element("#confirm-row-#{elixir.id}") |> render_click()

      refute has_element?(view, "#skill-#{elixir.id} [data-inferred]")
      assert Enum.all?(Learners.list_profile(scope), & &1.confirmed)
    end

    test "with the coach on, Continue stays the primary beside the coach check, and each estimate row has Confirm",
         %{conn: conn, scope: scope, elixir: elixir, docker: docker} do
      coach_key("test-key-not-real")
      record!(scope, elixir, %{source: :github})
      record!(scope, docker, %{source: :cv})
      {:ok, view, _html} = live(conn, ~p"/profile")

      assert has_element?(view, "#continue-field #check-levels", "Check my levels with the coach")
      assert has_element?(view, "#continue-field #to-goal", ~r/^\s*Continue to Goal\s*$/)
      assert has_element?(view, "#skill-#{elixir.id} #confirm-row-#{elixir.id}")
      assert has_element?(view, "#skill-#{docker.id} #confirm-row-#{docker.id}")

      view |> element("#confirm-all") |> render_click()

      refute has_element?(view, "#check-levels")
      refute has_element?(view, "[id^=confirm-row-]")
      assert has_element?(view, "#continue-field #to-goal")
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

  test "the home stack sits in the Your skills head, not under the h1", %{
    conn: conn,
    scope: scope,
    elixir: elixir
  } do
    put!(scope, elixir, %{})
    scope.learner |> Ecto.Changeset.change(home_stack: "Elixir") |> Repo.update!()
    {:ok, view, _html} = live(conn, ~p"/profile")

    assert has_element?(view, "#skills-title ~ #home-stack", "Home stack")
    assert has_element?(view, "#home-stack b", "Elixir")
    refute has_element?(view, "#chapter h1 ~ *")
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
      assert has_element?(view, "#stage-goal", "done")
      refute has_element?(view, "#stage-gap", "done")

      {:ok, _} = Switchback.Paths.current_with_version(scope)
      {:ok, view, _html} = live(conn, ~p"/profile")

      assert has_element?(view, "#stages #stage-progress #today-marker")
      assert has_element?(view, "#stage-gap", "done")
      assert has_element?(view, "#stage-path", "done")
    end
  end

  describe "the continue field once a path exists" do
    test "a stage with a path keeps its own next step, and the Progress tab carries Today", %{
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

      assert has_element?(view, "section#continue-field #to-goal")
      refute has_element?(view, "#to-progress")
      assert has_element?(view, "#stage-progress #today-marker")

      {:ok, gap, _html} = live(conn, ~p"/gap")
      assert has_element?(gap, "section#continue-field #to-path")

      {:ok, path, _html} = live(conn, ~p"/path")
      assert has_element?(path, "section#continue-field #to-progress")
    end
  end

  describe "the book look" do
    test "an empty profile's first step is adding a skill, with the search open and focused", %{
      conn: conn
    } do
      {:ok, view, _html} = live(conn, ~p"/profile")

      assert has_element?(view, "#continue-field-title", "First: add a skill")
      assert has_element?(view, "#continue-field #to-goal", ~r/^\s*Skip to Goal\s*$/)
      refute has_element?(view, "#add-skill-panel[hidden]")
      assert has_element?(view, "#add-skill-q[autofocus]")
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

    test "focus moves to the row's button after Confirm, and onward after Remove", %{
      conn: conn,
      scope: scope,
      elixir: elixir,
      docker: docker
    } do
      record!(scope, elixir, %{source: :github})
      record!(scope, docker, %{source: :cv})
      {:ok, view, _html} = live(conn, ~p"/profile")

      view |> element("#confirm-row-#{elixir.id}") |> render_click()
      assert_push_event(view, "sb:focus", %{to: to})
      assert to == "#toggle-#{elixir.id}"

      view |> element("#toggle-#{docker.id}") |> render_click()
      assert_push_event(view, "sb:focus", %{to: "#level-" <> _})
      view |> element("#remove-#{docker.id}") |> render_click()
      assert_push_event(view, "sb:focus", %{to: to})
      assert to == "#toggle-#{elixir.id}"

      view |> element("#toggle-#{elixir.id}") |> render_click()
      assert_push_event(view, "sb:focus", %{to: "#level-" <> _})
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

      view |> element("#toggle-#{elixir.id}") |> render_click()

      view
      |> form("#editor-form-#{elixir.id}", %{"draft" => %{"years" => "3"}})
      |> render_submit()

      refute has_element?(view, "#skills-table[data-no-years]")
      assert has_element?(view, "#skills-table[data-no-last-used]")
    end
  end

  test "a skill the coach records elsewhere appears on the open page", %{
    conn: conn,
    scope: scope,
    elixir: elixir,
    docker: docker
  } do
    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :project,
        title: "Ship the API",
        skills: [%{skill_id: elixir.id, target_level: 3}]
      })

    {:ok, view, _html} = live(conn, ~p"/profile")
    refute has_element?(view, "#skill-#{elixir.id}")

    {:ok, _} =
      Switchback.Coach.Tools.dispatch(scope, "update_profile", %{
        "action" => "set",
        "skill_id" => elixir.id,
        "level" => 2
      })

    assert has_element?(view, "#skill-#{elixir.id}")
    refute has_element?(view, "#skill-#{docker.id}")
  end
end
