defmodule SwitchbackWeb.E2E.GitHubImportTest do
  use SwitchbackWeb.E2ECase

  import SwitchbackWeb.ImportHelpers, only: [insert_skills: 0]

  alias Switchback.GitHubFixtures, as: Fx
  alias Switchback.Learners
  alias Switchback.Learners.Scope

  @moduletag :capture_log

  test "failure row 14: a repo that crashes is named as skipped, and the profile still builds", %{
    conn: conn
  } do
    skills = insert_skills()
    {:ok, learner} = Learners.create_learner()
    scope = Scope.for_learner(learner)

    Fx.stub(
      tree: fn
        _conn, "alpha-api" -> raise "synthetic crash"
        conn, _name -> Req.Test.json(conn, Fx.tree(["package.json", "src/app.js"]))
      end
    )

    conn
    |> sign_in(scope)
    |> visit(~p"/profile")
    |> assert_has(".phx-connected #github-import-input")
    |> type("#github-import-input", Fx.username())
    |> click("#github-import-submit")
    |> assert_has("#import-summary", text: "Read 1 of 2 repos · 1 skipped: could not be read")
    |> assert_has("#import-repo-alpha-api", text: "could not be read")
    |> assert_has("#skill-#{skills["React.js"].id}")
    |> refute_has("#import-error")

    assert Enum.any?(Learners.list_profile(scope), &(&1.skill.name == "React.js"))
  end
end
