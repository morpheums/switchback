defmodule Switchback.Learners.GoalTest do
  use Switchback.DataCase, async: false

  alias Switchback.Learners
  alias Switchback.Learners.{Goal, GoalSkill, Learner, Scope}
  alias Switchback.Repo
  alias Switchback.Skills
  alias Switchback.Skills.Skill

  setup do
    {:ok, a} = Learners.create_learner()
    {:ok, b} = Learners.create_learner()

    skills =
      for {name, slug} <- [{"SQL", "sql"}, {"Docker", "docker"}, {"Git", "git"}] do
        Repo.insert!(%Skill{name: name, slug: slug, kind: :tool, base_hours: 5.0})
      end

    %{a: Scope.for_learner(a), b: Scope.for_learner(b), skills: skills}
  end

  defp skill(skills, name), do: Enum.find(skills, &(&1.name == name))

  describe "set_goal from a template" do
    test "creates goal skills with target levels and the level held now", %{a: a, skills: skills} do
      sql = skill(skills, "SQL")
      {:ok, _} = Learners.put_profile_skill(a, %{skill_id: sql.id, level: 2})

      assert {:ok, %Goal{kind: :role, template_key: "backend-engineer"} = goal} =
               Learners.set_goal(a, %{template: "backend-engineer"})

      assert goal.title == "Backend engineer"
      rows = Learners.list_goal_skills(a)
      by_skill = Map.new(rows, &{&1.skill_id, &1})

      assert %GoalSkill{target_level: 4, level_at_add: 2, auto_added: false} = by_skill[sql.id]
      assert %GoalSkill{target_level: 3, level_at_add: 0} = by_skill[skill(skills, "Docker").id]
      assert %GoalSkill{target_level: 4} = by_skill[skill(skills, "Git").id]
      assert length(rows) == 3
    end

    test "a stack template records the target stack", %{a: a} do
      assert {:ok, %Goal{kind: :stack, target_stack: stack}} =
               Learners.set_goal(a, %{template: "stack-elixir"})

      assert stack == Skills.get_template("stack-elixir").name
    end

    test "an unknown template is an error and keeps the old goal", %{a: a} do
      {:ok, _} = Learners.set_goal(a, %{template: "backend-engineer"})
      assert {:error, :unknown_template} = Learners.set_goal(a, %{template: "nope"})
      assert %Goal{template_key: "backend-engineer"} = Learners.get_goal(a)
    end

    test "setting a new goal replaces the old goal and its skills", %{a: a, skills: skills} do
      {:ok, _} = Learners.set_goal(a, %{template: "backend-engineer"})
      git = skill(skills, "Git")
      assert {:ok, %Goal{kind: :project}} = set_manual(a, git)
      assert [%GoalSkill{skill_id: id}] = Learners.list_goal_skills(a)
      assert id == git.id
      assert Repo.aggregate(Goal, :count) == 1
    end
  end

  defp set_manual(scope, git) do
    Learners.set_goal(scope, %{
      kind: :project,
      title: "Ship it",
      skills: [%{skill_id: git.id, target_level: 3}]
    })
  end

  describe "set_goal manual" do
    test "validates kind and title", %{a: a} do
      assert {:error, %Ecto.Changeset{}} = Learners.set_goal(a, %{kind: :role, title: ""})
      assert {:error, %Ecto.Changeset{}} = Learners.set_goal(a, %{kind: :nope, title: "X"})
    end

    test "rejects an unknown goal skill and keeps the old goal", %{a: a} do
      {:ok, _} = Learners.set_goal(a, %{template: "backend-engineer"})

      assert {:error, :unknown_skill} =
               Learners.set_goal(a, %{
                 kind: :project,
                 title: "X",
                 skills: [%{skill_id: 0, target_level: 3}]
               })

      assert %Goal{kind: :role} = Learners.get_goal(a)
    end

    test "learner_id is never cast" do
      changeset = Goal.changeset(%Goal{}, %{kind: :role, title: "X", learner_id: 99})
      assert Ecto.Changeset.get_field(changeset, :learner_id) == nil
    end
  end

  def forward_query(_event, _measurements, %{source: source}, test) do
    if self() == test, do: send(test, {:query, source})
  end

  defp skill_reads(fun) do
    id = {__MODULE__, make_ref()}
    :ok = :telemetry.attach(id, [:switchback, :repo, :query], &__MODULE__.forward_query/4, self())
    result = fun.()
    :telemetry.detach(id)
    {result, count_skill_reads(0)}
  end

  defp count_skill_reads(n) do
    receive do
      {:query, "skills"} -> count_skill_reads(n + 1)
      {:query, _other} -> count_skill_reads(n)
    after
      0 -> n
    end
  end

  describe "set_goal reads the skills table a fixed number of times" do
    test "a manual goal checks all its skills' visibility in one query", %{a: a} do
      rows =
        for n <- 1..5 do
          extra =
            Repo.insert!(%Skill{
              name: "Extra #{n}",
              slug: "extra-#{n}",
              kind: :tool,
              base_hours: 1.0
            })

          %{skill_id: extra.id, target_level: 2}
        end

      {result, reads} =
        skill_reads(fn -> Learners.set_goal(a, %{kind: :project, title: "X", skills: rows}) end)

      assert {:ok, _} = result
      assert length(Learners.list_goal_skills(a)) == 5
      assert reads == 1
    end

    test "a template goal finds its skills by name in one query and checks them in one", %{a: a} do
      {result, reads} =
        skill_reads(fn -> Learners.set_goal(a, %{template: "backend-engineer"}) end)

      assert {:ok, _} = result
      assert length(Learners.list_goal_skills(a)) == 3
      assert reads == 2
    end
  end

  describe "fetch_goal_skill/2" do
    test "finds the scope's own live row with its skill, and nothing else", %{
      a: a,
      b: b,
      skills: skills
    } do
      git = skill(skills, "Git")
      assert {:error, :not_found} = Learners.fetch_goal_skill(a, git.id)

      {:ok, _} = set_manual(a, git)

      {:ok, _} =
        Learners.set_goal(b, %{
          kind: :project,
          title: "B",
          skills: [%{skill_id: git.id, target_level: 5}]
        })

      assert {:ok, %GoalSkill{target_level: 3, skill: %Skill{name: "Git"}}} =
               Learners.fetch_goal_skill(a, git.id)

      assert {:ok, %GoalSkill{target_level: 5}} = Learners.fetch_goal_skill(b, git.id)
      assert {:error, :not_found} = Learners.fetch_goal_skill(a, skill(skills, "SQL").id)

      {:ok, _} = Learners.remove_goal_skill(a, git.id)
      assert {:error, :not_found} = Learners.fetch_goal_skill(a, git.id)
    end
  end

  describe "goal skills" do
    test "add needs a goal, a visible skill and a valid level", %{a: a, skills: skills} do
      git = skill(skills, "Git")
      assert {:error, :no_goal} = Learners.add_goal_skill(a, %{skill_id: git.id, target_level: 3})

      {:ok, _} = Learners.set_goal(a, %{kind: :project, title: "X"})

      assert {:error, :unknown_skill} =
               Learners.add_goal_skill(a, %{skill_id: 0, target_level: 3})

      assert {:error, %Ecto.Changeset{}} =
               Learners.add_goal_skill(a, %{skill_id: git.id, target_level: 6})

      assert {:ok, %GoalSkill{target_level: 3, level_at_add: 0}} =
               Learners.add_goal_skill(a, %{skill_id: git.id, target_level: 3})
    end

    test "add stores the level held now and does not cast program-set flags", %{
      a: a,
      skills: skills
    } do
      git = skill(skills, "Git")
      {:ok, _} = Learners.put_profile_skill(a, %{skill_id: git.id, level: 2})
      {:ok, _} = Learners.set_goal(a, %{kind: :project, title: "X"})

      assert {:ok, %GoalSkill{level_at_add: 2, auto_added: false, removed: false}} =
               Learners.add_goal_skill(a, %{
                 skill_id: git.id,
                 target_level: 4,
                 level_at_add: 9,
                 auto_added: true,
                 removed: true
               })
    end

    test "remove is soft and add brings the row back", %{a: a, skills: skills} do
      git = skill(skills, "Git")
      {:ok, _} = Learners.set_goal(a, %{kind: :project, title: "X"})
      {:ok, _} = Learners.add_goal_skill(a, %{skill_id: git.id, target_level: 3})

      assert {:ok, %GoalSkill{removed: true}} = Learners.remove_goal_skill(a, git.id)
      assert Learners.list_goal_skills(a) == []
      assert [%GoalSkill{removed: true}] = Learners.list_goal_skills(a, include_removed: true)

      assert {:ok, %GoalSkill{removed: false, target_level: 5}} =
               Learners.add_goal_skill(a, %{skill_id: git.id, target_level: 5})

      assert Repo.aggregate(GoalSkill, :count) == 1
    end

    test "remove of a skill not in the goal is not found", %{a: a, skills: skills} do
      {:ok, _} = Learners.set_goal(a, %{kind: :project, title: "X"})
      assert {:error, :not_found} = Learners.remove_goal_skill(a, skill(skills, "Git").id)
    end
  end

  describe "time budget" do
    test "stores minutes and sorted unique weekdays", %{a: a} do
      assert {:ok, %Learner{minutes_per_day: 45, weekdays: [1, 3, 5]}} =
               Learners.set_time_budget(a, %{minutes_per_day: 45, weekdays: [5, 1, 3, 3]})
    end

    test "validates minutes 10..240 and weekdays 1..7, at least one", %{a: a} do
      for bad <- [
            %{minutes_per_day: 9, weekdays: [1]},
            %{minutes_per_day: 241, weekdays: [1]},
            %{minutes_per_day: 30, weekdays: []},
            %{minutes_per_day: 30, weekdays: [0]},
            %{minutes_per_day: 30, weekdays: [8]}
          ] do
        assert {:error, %Ecto.Changeset{}} = Learners.set_time_budget(a, bad)
      end

      assert {:ok, _} = Learners.set_time_budget(a, %{minutes_per_day: 10, weekdays: [1]})
      assert {:ok, _} = Learners.set_time_budget(a, %{minutes_per_day: 240, weekdays: [1, 7]})
    end
  end

  describe "goal integrity" do
    test "duplicate skill ids in a manual goal keep the highest target level", %{
      a: a,
      skills: skills
    } do
      git = skill(skills, "Git")
      docker = skill(skills, "Docker")

      assert {:ok, _} =
               Learners.set_goal(a, %{
                 kind: :project,
                 title: "X",
                 skills: [
                   %{skill_id: git.id, target_level: 2},
                   %{skill_id: docker.id, target_level: 3},
                   %{skill_id: git.id, target_level: 5},
                   %{skill_id: git.id, target_level: 4}
                 ]
               })

      by_skill = Map.new(Learners.list_goal_skills(a), &{&1.skill_id, &1.target_level})
      assert by_skill == %{git.id => 5, docker.id => 3}
    end

    test "the database refuses a second goal or a repeated goal skill as a changeset error", %{
      a: a,
      skills: skills
    } do
      git = skill(skills, "Git")
      {:ok, goal} = Learners.set_goal(a, %{kind: :project, title: "X"})
      {:ok, _} = Learners.add_goal_skill(a, %{skill_id: git.id, target_level: 3})

      assert {:error, %Ecto.Changeset{errors: [learner_id: _]}} =
               %Goal{learner_id: a.learner.id}
               |> Goal.changeset(%{kind: :project, title: "Y"})
               |> Repo.insert()

      assert {:error, %Ecto.Changeset{}} =
               %GoalSkill{goal_id: goal.id}
               |> GoalSkill.changeset(%{skill_id: git.id, target_level: 2})
               |> Repo.insert()
    end

    test "a failed replacement leaves the old goal in place", %{a: a, skills: skills} do
      git = skill(skills, "Git")
      {:ok, _} = Learners.set_goal(a, %{kind: :project, title: "Old"})
      {:ok, _} = Learners.add_goal_skill(a, %{skill_id: git.id, target_level: 3})

      assert {:error, :unknown_skill} =
               Learners.set_goal(a, %{
                 kind: :project,
                 title: "New",
                 skills: [%{skill_id: 0, target_level: 3}]
               })

      assert %Goal{title: "Old"} = Learners.get_goal(a)
      assert [_] = Learners.list_goal_skills(a)
    end
  end

  describe "order preferences" do
    test "stores skill ids in order and rejects unknown or repeated ones", %{a: a, skills: skills} do
      [x, y | _] = skills

      assert {:ok, %Learner{order_preferences: ids}} =
               Learners.set_order_preferences(a, [y.id, x.id])

      assert ids == [y.id, x.id]
      assert {:error, :unknown_skill} = Learners.set_order_preferences(a, [x.id, 0])
      assert {:error, :unknown_skill} = Learners.set_order_preferences(a, [x.id, x.id])
    end

    test "set_order stores order and waivers together, and refuses a bad pair", %{
      a: a,
      skills: skills
    } do
      [x, y | _] = skills

      assert {:ok, %Learner{order_preferences: [yid, xid], order_waivers: [[xid, yid]]}} =
               Learners.set_order(a, [y.id, x.id], [[x.id, y.id]])

      for bad <- [[[x.id, 0]], [[x.id]], [[x.id, y.id, y.id]], [["a", "b"]]] do
        assert {:error, :unknown_skill} = Learners.set_order(a, [y.id, x.id], bad)
      end

      assert {:error, :unknown_skill} = Learners.set_order(a, [x.id, x.id], [])
      assert Repo.get!(Learner, a.learner.id).order_waivers == [[x.id, y.id]]
    end

    test "set_order refuses a waiver for a skill outside the order", %{a: a, skills: skills} do
      [x, y, z | _] = skills
      assert {:error, :unknown_skill} = Learners.set_order(a, [x.id, y.id], [[x.id, z.id]])
    end
  end

  test "scope isolation: A cannot read or change B's goal", %{a: a, b: b, skills: skills} do
    git = skill(skills, "Git")
    {:ok, _} = Learners.set_goal(b, %{template: "backend-engineer"})

    assert Learners.get_goal(a) == nil
    assert Learners.list_goal_skills(a) == []
    assert {:error, :no_goal} = Learners.add_goal_skill(a, %{skill_id: git.id, target_level: 3})
    assert {:error, :no_goal} = Learners.remove_goal_skill(a, git.id)
    assert length(Learners.list_goal_skills(b)) == 3
    assert Enum.all?(Learners.list_goal_skills(b), &(not &1.removed))

    {:ok, _} = Learners.set_time_budget(a, %{minutes_per_day: 99, weekdays: [2]})
    assert Repo.get!(Learner, b.learner.id).minutes_per_day == 20
  end
end
