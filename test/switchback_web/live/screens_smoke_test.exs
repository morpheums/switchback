defmodule SwitchbackWeb.ScreensSmokeTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias Switchback.Repo
  alias Switchback.Skills.{Prerequisite, Skill}

  setup %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    scope = Scope.for_learner(learner)

    skills =
      for name <- ["Elixir", "Phoenix", "OTP"], into: %{} do
        {name,
         Repo.insert!(%Skill{
           name: name,
           slug: String.downcase(name),
           kind: :tool,
           base_hours: 10.0
         })}
      end

    Repo.insert!(%Prerequisite{
      skill_id: skills["Phoenix"].id,
      requires_id: skills["Elixir"].id,
      strength: :hard
    })

    {:ok, _} =
      Learners.put_profile_skill(scope, %{skill_id: skills["Elixir"].id, level: 2}, confirm: true)

    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :role,
        title: "Backend developer, Elixir",
        skills: for({_, s} <- skills, do: %{skill_id: s.id, target_level: 3})
      })

    %{conn: init_test_session(conn, %{"learner_id" => learner.id})}
  end

  @screens [
    {"/profile", "profile-heading", "skills-table"},
    {"/goal", "goal-heading", "goal-table"},
    {"/gap", "gap-heading", "route-rows"},
    {"/path", "path-heading", "schedule-card"},
    {"/progress", "progress-heading", "progress-card"}
  ]

  test "/ shows its heading and its hero for a learner with no path yet" do
    {:ok, view, _html} = live(build_conn(), "/")
    render_async(view, 2_000)

    assert has_element?(view, "h1#start-heading")
    assert has_element?(view, "#start-ways")
  end

  for {path, heading, hero} <- @screens do
    test "#{path} shows its heading and its hero for a seeded learner", %{conn: conn} do
      {:ok, view, _html} = live(conn, unquote(path))
      render_async(view, 2_000)

      assert has_element?(view, "h1##{unquote(heading)}")
      assert has_element?(view, "##{unquote(hero)}")
    end
  end
end
