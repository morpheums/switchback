defmodule SwitchbackWeb.E2E.UndoToastTest do
  use SwitchbackWeb.E2ECase

  alias Switchback.Learners

  # The .Toast hook closes an untouched toast after 8 s.
  @toast_life 8_000

  test "E2: Undo restores a removed goal skill, and a toast left alone leaves by itself", %{
    conn: conn
  } do
    scope = learner_with_goal([{"Docker", 3}, {"Git", 2}])
    ids = Map.new(Learners.list_goal_skills(scope), &{&1.skill.name, &1.skill_id})

    conn
    |> sign_in(scope)
    |> visit(~p"/goal")
    |> assert_has(".phx-connected #goal-skill-#{ids["Docker"]}")
    |> click("#remove-#{ids["Docker"]}")
    |> assert_has("#goal-toast", text: "Removed Docker")
    |> refute_has("#goal-skill-#{ids["Docker"]}")
    |> click("#goal-toast-undo")
    |> assert_has("#goal-skill-#{ids["Docker"]}")
    |> refute_has("#goal-toast")
    |> click("#remove-#{ids["Git"]}")
    |> assert_has("#goal-toast", text: "Removed Git")
    |> refute_has("#goal-toast", timeout: @toast_life + 3_000)
    |> refute_has("#goal-skill-#{ids["Git"]}")

    assert [%{skill_id: docker, target_level: 3}] = Learners.list_goal_skills(scope)
    assert docker == ids["Docker"]
  end
end
