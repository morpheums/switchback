defmodule Switchback.Coach.WalkthroughTest do
  use Switchback.DataCase, async: false

  alias Switchback.Coach.Walkthrough
  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias Switchback.Skills.Skill

  setup do
    {:ok, learner} = Learners.create_learner()

    elixir =
      Repo.insert!(%Skill{name: "Elixir", slug: "elixir", kind: :language, base_hours: 10.0})

    docker = Repo.insert!(%Skill{name: "Docker", slug: "docker", kind: :tool, base_hours: 5.0})
    %{scope: Scope.for_learner(learner), elixir: elixir, docker: docker}
  end

  test "the starter names each estimate with its level and evidence, and skips confirmed rows", %{
    scope: scope,
    elixir: elixir,
    docker: docker
  } do
    {:ok, _} =
      Learners.record_profile_skill(scope, %{
        skill_id: elixir.id,
        level: 3,
        source: :github,
        evidence: "6 repos use it"
      })

    {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: docker.id, level: 2}, confirm: true)

    assert {:ok, text} = Walkthrough.starter(scope)
    assert text =~ "Elixir (skill_id #{elixir.id}): estimate level 3, Working"
    assert text =~ "Evidence: 6 repos use it"
    refute text =~ "Docker"
    assert text =~ "only after I confirm"
  end

  test "there is no starter when every level is confirmed", %{scope: scope, elixir: elixir} do
    {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: elixir.id, level: 2}, confirm: true)

    assert Walkthrough.starter(scope) == :none
  end
end
