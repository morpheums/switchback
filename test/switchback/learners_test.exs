defmodule Switchback.LearnersTest do
  use Switchback.DataCase, async: false

  import ExUnit.CaptureLog

  alias Switchback.Learners
  alias Switchback.Learners.{Learner, Scope}
  alias Switchback.Skills.Skill

  @secret String.duplicate("s", 64)
  @day 86_400

  setup do
    {:ok, learner} = Learners.create_learner()
    %{learner: learner, scope: Scope.for_learner(learner)}
  end

  test "a new learner has 20 minutes a day on Monday to Friday", %{learner: learner} do
    assert learner.minutes_per_day == 20
    assert learner.weekdays == [1, 2, 3, 4, 5]
    assert learner.order_preferences == []
    assert Learners.get_learner(learner.id).id == learner.id
    assert Learners.get_learner(0) == nil
    assert Learners.get_learner(nil) == nil
  end

  describe "change_goal/2" do
    test "is valid for a titled goal and names what a blank title or a bad kind lacks", %{
      scope: scope
    } do
      assert Learners.change_goal(scope, %{kind: :project, title: "Ship it"}).valid?

      errors = Learners.change_goal(scope, %{"kind" => "nonsense", "title" => " "}).errors
      assert Keyword.has_key?(errors, :title)
      assert Keyword.has_key?(errors, :kind)
    end

    test "a title past 160 characters is refused", %{scope: scope} do
      refute Learners.change_goal(scope, %{kind: :role, title: String.duplicate("a", 161)}).valid?
    end
  end

  describe "discard_unstarted/1" do
    test "deletes a learner with no goal", %{learner: learner, scope: scope} do
      assert :ok = Learners.discard_unstarted(scope)
      assert Learners.get_learner(learner.id) == nil
    end

    test "refuses a learner who has a goal and keeps them", %{learner: learner, scope: scope} do
      skill = Repo.insert!(%Skill{name: "Elixir", slug: "elixir", kind: :tool, base_hours: 10.0})

      {:ok, _} =
        Learners.set_goal(scope, %{
          kind: :role,
          title: "Backend",
          skills: [%{skill_id: skill.id, target_level: 3}]
        })

      assert {:error, :has_goal} = Learners.discard_unstarted(scope)
      assert Learners.get_learner(learner.id)
    end
  end

  test "refresh_learner/1 reads the learner's current row, not the scope's copy", %{scope: scope} do
    {:ok, _} = Learners.set_time_budget(scope, %{minutes_per_day: 45, weekdays: [2]})

    assert scope.learner.minutes_per_day == 20
    assert %Learner{minutes_per_day: 45, weekdays: [2]} = Learners.refresh_learner(scope)
  end

  test "change_time_budget/2 applies the budget rules without storing anything", %{scope: scope} do
    assert Learners.change_time_budget(scope, %{minutes_per_day: 45, weekdays: [2]}).valid?

    too_few = Learners.change_time_budget(scope, %{minutes_per_day: 9, weekdays: []})
    refute too_few.valid?
    assert Keyword.has_key?(too_few.errors, :minutes_per_day)
    assert Keyword.has_key?(too_few.errors, :weekdays)
    assert Learners.refresh_learner(scope).minutes_per_day == 20
  end

  test "set_home_stack/2 stores the stack and refuses one over 80 characters", %{
    scope: scope,
    learner: learner
  } do
    assert {:ok, %Learner{home_stack: "Elixir (Phoenix)"}} =
             Learners.set_home_stack(scope, "Elixir (Phoenix)")

    assert {:error, changeset} = Learners.set_home_stack(scope, String.duplicate("x", 81))
    assert %{home_stack: [_]} = errors_on(changeset)
    assert Learners.get_learner(learner.id).home_stack == "Elixir (Phoenix)"
  end

  test "home_stack/1 reads the profile when no import set one, and keeps an import's stack", %{
    scope: scope
  } do
    csharp = Repo.insert!(%Skill{name: "C#", slug: "csharp", kind: :language, base_hours: 10.0})
    assert Learners.home_stack(scope) == nil

    {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: csharp.id, level: 5})
    assert Learners.home_stack(scope) == "C# (.NET)"

    {:ok, _} = Learners.set_home_stack(scope, "Go")
    assert Learners.home_stack(scope) == "Go"
  end

  test "the general changeset never casts the time budget or last_seen_at" do
    changeset =
      Learner.changeset(%Learner{}, %{
        minutes_per_day: 999,
        weekdays: [8],
        last_seen_at: ~U[2026-01-01 00:00:00Z],
        home_stack: "Elixir"
      })

    assert changeset.valid?
    assert changeset.changes == %{home_stack: "Elixir"}
  end

  test "the budget changeset accepts 10 and 240 minutes and rejects 9 and 241" do
    for {minutes, valid?} <- [{9, false}, {10, true}, {240, true}, {241, false}] do
      changeset = Learner.budget_changeset(%Learner{}, %{minutes_per_day: minutes, weekdays: [1]})
      assert changeset.valid? == valid?, "#{minutes} minutes"
    end
  end

  test "the budget changeset needs at least one weekday" do
    refute Learner.budget_changeset(%Learner{}, %{minutes_per_day: 30, weekdays: []}).valid?
  end

  test "a token round-trips to the same learner", %{scope: scope, learner: learner} do
    token = Learners.sign_resume_token(scope, @secret)
    assert {:ok, %Learner{id: id}} = Learners.verify_resume_token(@secret, token)
    assert id == learner.id
  end

  test "an expired token is rejected", %{learner: learner} do
    old = System.system_time(:second) - 181 * @day
    token = Phoenix.Token.sign(@secret, "switchback resume token", learner.id, signed_at: old)
    assert {:error, :expired} = Learners.verify_resume_token(@secret, token)
  end

  test "a token just inside 180 days is accepted", %{learner: learner} do
    recent = System.system_time(:second) - 179 * @day
    token = Phoenix.Token.sign(@secret, "switchback resume token", learner.id, signed_at: recent)
    assert {:ok, _} = Learners.verify_resume_token(@secret, token)
  end

  test "tampered, wrong-salt, wrong-secret and missing tokens are rejected", %{
    scope: scope,
    learner: learner
  } do
    token = Learners.sign_resume_token(scope, @secret)
    assert {:error, :invalid} = Learners.verify_resume_token(@secret, token <> "x")
    assert {:error, :invalid} = Learners.verify_resume_token(String.duplicate("t", 64), token)

    other_salt = Phoenix.Token.sign(@secret, "another salt", learner.id)
    assert {:error, :invalid} = Learners.verify_resume_token(@secret, other_salt)
    assert {:error, :missing} = Learners.verify_resume_token(@secret, nil)
  end

  test "a token for a deleted learner is rejected", %{scope: scope, learner: learner} do
    token = Learners.sign_resume_token(scope, @secret)
    Repo.delete!(learner)
    assert {:error, :not_found} = Learners.verify_resume_token(@secret, token)
  end

  describe "import_profile_skills/2" do
    setup do
      skills =
        for n <- 1..12 do
          Repo.insert!(%Skill{
            name: "Skill #{n}",
            slug: "skill-#{n}",
            kind: :tool,
            base_hours: 5.0
          })
        end

      %{skills: skills}
    end

    defp row(skill, extra \\ %{}) do
      Map.merge(
        %{
          skill_id: skill.id,
          level: 2,
          years: 1.0,
          source: :github,
          confidence: 40,
          evidence: "e"
        },
        extra
      )
    end

    defp count_queries(fun) do
      parent = self()
      id = {:queries, make_ref()}

      :telemetry.attach(
        id,
        [:switchback, :repo, :query],
        fn _, _, _, _ -> send(parent, :query) end,
        nil
      )

      result = fun.()
      :telemetry.detach(id)
      {result, drain(0)}
    end

    defp drain(n) do
      receive do
        :query -> drain(n + 1)
      after
        0 -> n
      end
    end

    test "writes any number of rows in a fixed number of queries and keeps confirmed rows",
         %{scope: scope, skills: [first | _] = skills} do
      {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: first.id, level: 5}, confirm: true)

      {summary, queries} =
        count_queries(fn -> Learners.import_profile_skills(scope, Enum.map(skills, &row/1)) end)

      assert summary == %{saved: 11, kept: 1, failed: 0}
      assert queries <= 8
      assert length(Learners.list_profile(scope)) == 12
      assert Enum.find(Learners.list_profile(scope), &(&1.skill_id == first.id)).level == 5
    end

    test "a row that fails validation is counted and the valid rows are still saved",
         %{scope: scope, skills: [bad, good | _]} do
      rows = [row(bad, %{years: 500.0}), row(good)]

      assert %{saved: 1, kept: 0, failed: 1} = Learners.import_profile_skills(scope, rows)
      assert [%{skill_id: id}] = Learners.list_profile(scope)
      assert id == good.id
    end

    test "a write the database refuses counts every row as failed and logs no row data",
         %{scope: scope, skills: [first, second | _]} do
      Repo.query!("""
      CREATE TRIGGER fail_profile_writes BEFORE INSERT ON profile_skills
      BEGIN SELECT RAISE(ABORT, 'synthetic write failure'); END
      """)

      rows = [
        row(first, %{evidence: "evidence-alpha"}),
        row(second, %{evidence: "evidence-beta"})
      ]

      log =
        capture_log(fn ->
          assert Learners.import_profile_skills(scope, rows) == %{saved: 0, kept: 0, failed: 2}
        end)

      assert log =~ "GitHub import: skills not saved: synthetic write failure"
      refute log =~ "evidence-"
      refute log =~ first.name
      assert Learners.list_profile(scope) == []
    end

    test "re-importing replaces the rows a previous import wrote", %{
      scope: scope,
      skills: [skill | _]
    } do
      Learners.import_profile_skills(scope, [row(skill)])
      Learners.import_profile_skills(scope, [row(skill, %{level: 4})])

      assert [%{level: 4, source: :github}] = Learners.list_profile(scope)
    end
  end
end
