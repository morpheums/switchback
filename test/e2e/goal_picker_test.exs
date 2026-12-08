defmodule SwitchbackWeb.E2E.GoalPickerTest do
  use SwitchbackWeb.E2ECase

  alias Switchback.{Learners, Repo}
  alias Switchback.Learners.Scope
  alias Switchback.Skills.Skill

  @names ["SQL", "PostgreSQL", "REST API", "Docker", "Git", "Microservices", "Elixir"]

  test "E11: a role then a stack by keyboard sets one goal, and focus moves on to the next step",
       %{conn: conn} do
    {:ok, learner} = Learners.create_learner()

    skills =
      for name <- @names, into: %{} do
        slug = name |> String.downcase() |> String.replace(~r/[^a-z0-9]+/, "-")
        {name, Repo.insert!(%Skill{name: name, slug: slug, kind: :tool, base_hours: 5.0})}
      end

    conn
    |> sign_in(Scope.for_learner(learner))
    |> visit(~p"/goal")
    |> assert_has(".phx-connected #more-templates-toggle")
    |> press("#more-templates-toggle", "Enter")
    |> assert_has("#more-templates-toggle[aria-expanded=true]")
    |> press("#template-backend-engineer", "Enter")
    |> assert_has("#stack-choice-stack-typescript:focus")
    |> press("#other-stacks-toggle", "Enter")
    |> assert_has("#other-stacks-toggle[aria-expanded=true]")
    |> press("#stack-choice-stack-elixir", "Enter")
    |> assert_has("#goal-title", text: "Backend engineer · Elixir")
    |> assert_has("#goal-skill-#{skills["SQL"].id}")
    |> assert_has("#goal-skill-#{skills["Elixir"].id}")
    |> refute_has("#stack-step")
    |> assert_has("#to-gap:focus")
  end

  test "E11b: Choose a goal lands on the first stack, and a picked stack hands focus to Set my goal",
       %{conn: conn} do
    {:ok, learner} = Learners.create_learner()

    for name <- @names,
        do:
          Repo.insert!(%Skill{
            name: name,
            slug: String.downcase(name),
            kind: :tool,
            base_hours: 5.0
          })

    conn
    |> sign_in(Scope.for_learner(learner))
    |> visit(~p"/goal")
    |> assert_has(".phx-connected #choose-goal")
    |> press("#choose-goal", "Enter")
    |> assert_has("#stack-tiles button:focus")
    |> press("#stack-tile-stack-typescript", "Enter")
    |> assert_has("#set-stack-role:focus")
    |> press("#set-stack-role", "Enter")
    |> assert_has("#goal-title", text: "Backend engineer · TypeScript")
    |> assert_has("#to-gap:focus")
  end
end
