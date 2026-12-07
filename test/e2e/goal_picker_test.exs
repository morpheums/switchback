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
    |> assert_has(".phx-connected #template-backend-engineer")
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
end
