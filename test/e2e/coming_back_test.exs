defmodule SwitchbackWeb.E2E.ComingBackTest do
  use SwitchbackWeb.E2ECase

  alias Switchback.{Learners, Repo}
  alias Switchback.Learners.Scope
  alias Switchback.Skills.Skill

  test "E1: a resume link opened in a fresh browser lands on today's session, live", %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    scope = Scope.for_learner(learner)
    skill = Repo.insert!(%Skill{name: "Elixir", slug: "elixir", kind: :tool, base_hours: 10.0})
    {:ok, _} = Learners.set_time_budget(scope, %{weekdays: [1, 2, 3, 4, 5, 6, 7]})

    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :role,
        title: "Backend developer, Elixir",
        skills: [%{skill_id: skill.id, target_level: 3}]
      })

    token = Learners.sign_resume_token(scope, SwitchbackWeb.Endpoint)

    conn
    |> visit(~p"/resume?token=#{token}")
    |> assert_has("#progress-heading")
    |> assert_has(".phx-connected #done-today")
    |> click("#done-today")
    |> assert_has("#session-logged")
  end
end
