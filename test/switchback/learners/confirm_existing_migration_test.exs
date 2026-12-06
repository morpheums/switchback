defmodule Switchback.Learners.ConfirmExistingMigrationTest do
  use Switchback.DataCase, async: false

  alias Ecto.Migrator
  alias Switchback.Learners
  alias Switchback.Learners.{ProfileSkill, Scope}
  alias Switchback.Repo.Migrations.ConfirmExistingProfileSkills, as: Migration
  alias Switchback.Skills.Skill

  @version 20_261_206_173_518

  setup_all do
    [file] =
      Path.wildcard(Application.app_dir(:switchback, "priv/repo/migrations/#{@version}_*.exs"))

    Code.require_file(file)
    :ok
  end

  setup do
    {:ok, learner} = Learners.create_learner()

    skill =
      Repo.insert!(%Skill{name: "Elixir", slug: "elixir", kind: :language, base_hours: 10.0})

    scope = Scope.for_learner(learner)

    {:ok, _} =
      Learners.record_profile_skill(scope, %{skill_id: skill.id, level: 3, source: :github})

    %{scope: scope}
  end

  test "up confirms rows saved before it, and down leaves the table as it was", %{scope: scope} do
    assert [%ProfileSkill{confirmed: false}] = Learners.list_profile(scope)

    assert :ok = run(:down)
    assert [%ProfileSkill{confirmed: false}] = Learners.list_profile(scope)

    assert :ok = run(:up)

    assert [%ProfileSkill{confirmed: true, level: 3, source: :github}] =
             Learners.list_profile(scope)
  end

  defp run(direction) do
    apply(Migrator, direction, [Repo, @version, Migration, [log: false]])
  end
end
