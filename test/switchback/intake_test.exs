defmodule Switchback.IntakeTest do
  use Switchback.DataCase, async: false

  import SwitchbackWeb.ImportHelpers, only: [fail_profile_writes: 0, insert_skills: 0]

  alias Switchback.GitHubFixtures, as: Fx
  alias Switchback.Intake
  alias Switchback.Learners
  alias Switchback.Learners.Scope

  @moduletag :capture_log
  @user Fx.username()

  setup do
    %{skills: insert_skills()}
  end

  describe "Intake.import/3 with a failing write" do
    test "Intake counts the failure apart from skills outside the catalogue" do
      {:ok, learner} = Learners.create_learner()
      scope = Scope.for_learner(learner)

      Fx.stub(
        repos: [
          Fx.repo("solo", %{"language" => "Elixir"}),
          Fx.repo("other", %{"language" => "Rust"})
        ],
        manifest: "{}",
        tree: fn conn, _name -> Req.Test.json(conn, Fx.tree([])) end
      )

      fail_profile_writes()

      assert {:ok, %{added: 0, outside: 1, failed: 1} = summary} =
               Intake.import(scope, @user, fn _ -> :ok end)

      assert Intake.problem_text(summary) == "1 skill could not be saved."
    end

    test "a home stack that could not be saved is named, alone or after failed skills" do
      assert Intake.problem_text(%{failed: 0, home_stack_failed?: true}) ==
               "Your home stack could not be saved."

      assert Intake.problem_text(%{failed: 1, home_stack_failed?: true}) ==
               "1 skill could not be saved. Your home stack could not be saved."

      assert Intake.problem_text(%{failed: 0, home_stack_failed?: false}) == nil
    end
  end

  test "the running bar is a percentage of the repos, capped at 99, and unknown without a total" do
    assert Intake.percent(3, 10) == 30
    assert Intake.percent(10, 10) == 99
    assert Intake.percent(0, 7) == 0
    assert Intake.percent(2, nil) == nil
    assert Intake.percent(0, 0) == nil
  end

  describe "Intake.import/3" do
    test "sends the repo total before the first repo is read, live and from the cache" do
      {:ok, learner} = Learners.create_learner()
      scope = Scope.for_learner(learner)
      Fx.stub()
      parent = self()
      notify = &send(parent, &1)

      assert {:ok, %{cached?: false}} = Intake.import(scope, @user, notify)
      {:messages, messages} = Process.info(self(), :messages)

      assert [{:total, 2}, {:repo, _}, {:repo, _}] =
               Enum.filter(messages, &(elem(&1, 0) in [:total, :repo]))

      assert_received {:total, 2}
      assert_received {:repo, %{name: "alpha-api"}}
      assert_received {:repo, %{name: "beta-ui"}}

      assert {:ok, %{cached?: true}} = Intake.import(scope, @user, notify)
      assert_received {:total, 2}
      assert_received {:repo, %{name: "alpha-api"}}
    end

    test "a GitHub row saves no years, while its evidence still names the repo span" do
      {:ok, learner} = Learners.create_learner()
      scope = Scope.for_learner(learner)
      Fx.stub()

      assert {:ok, %{added: 3}} = Intake.import(scope, @user, fn _ -> :ok end)

      for row <- Learners.list_profile(scope) do
        assert row.years == nil, "#{row.skill.name} saved repo span as years"
        assert row.evidence =~ ~r/\d+ repos? since \d{4}/
      end
    end

    test "leaves skills the learner typed or confirmed alone", %{skills: skills} do
      {:ok, learner} = Learners.create_learner()
      scope = Scope.for_learner(learner)

      {:ok, _} =
        Learners.put_profile_skill(scope, %{skill_id: skills["JavaScript"].id, level: 5},
          confirm: true
        )

      Fx.stub()

      assert {:ok, %{added: 2, kept: 1}} = Intake.import(scope, @user, fn _ -> :ok end)

      row = Enum.find(Learners.list_profile(scope), &(&1.skill.name == "JavaScript"))
      assert row.source == :manual and row.level == 5 and row.confirmed
    end
  end
end
