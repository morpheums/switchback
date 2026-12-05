defmodule SwitchbackWeb.ProfileLiveTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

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

  test "without a learner it goes back to the start page calmly" do
    assert {:error, {:redirect, %{to: "/"}}} = live(build_conn(), ~p"/profile")
  end

  test "shows the rubric heading and an empty state that names the action", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/profile")

    assert has_element?(view, "h1#profile-heading", "Skill profile")
    assert has_element?(view, "#profile-empty")
    assert has_element?(view, "#add-skill-form #add-skill-q")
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

  test "an unconfirmed row says Inferred and one Confirm confirms only it", %{
    conn: conn,
    scope: scope,
    elixir: elixir,
    docker: docker
  } do
    put!(scope, elixir, %{source: :github, evidence: "6 repos use it"})
    put!(scope, docker, %{source: :cv})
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
    put!(scope, elixir, %{source: :github})
    put!(scope, docker, %{source: :answer})
    {:ok, view, _html} = live(conn, ~p"/profile")

    view |> element("#confirm-all") |> render_click()

    refute has_element?(view, "#confirm-all")
    refute has_element?(view, "[data-inferred]")
    assert Enum.all?(Learners.list_profile(scope), & &1.confirmed)
  end

  test "removing a skill drops its row", %{conn: conn, scope: scope, elixir: elixir} do
    put!(scope, elixir, %{})
    {:ok, view, _html} = live(conn, ~p"/profile")

    view |> element("#remove-#{elixir.id}") |> render_click()

    refute has_element?(view, "#skill-#{elixir.id}")
    assert has_element?(view, "#profile-empty")
    assert Learners.list_profile(scope) == []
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

  test "the Skill profile tab is the current page", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/profile")

    assert has_element?(view, "#stage-profile[aria-current=page]")
  end
end
