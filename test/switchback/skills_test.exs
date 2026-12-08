defmodule Switchback.SkillsTest do
  use Switchback.DataCase, async: false

  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias Switchback.Repo
  alias Switchback.Skills
  alias Switchback.Skills.{Graph, Seed, Skill}

  setup do
    Seed.run!()
  end

  test "two shared skills cannot carry the same name, but a custom skill may reuse one" do
    dup = %Skill{name: "Elixir", slug: "elixir-two", kind: :language, base_hours: 5.0}
    assert_raise Ecto.ConstraintError, fn -> Repo.insert!(dup) end

    {:ok, learner} = Learners.create_learner()
    scope = Scope.for_learner(learner)

    assert {:ok, _} =
             Skills.create_custom_skill(scope, %{name: "Elixir", kind: :language, base_hours: 5})
  end

  test "search/3 ignores case and limits results" do
    assert Enum.any?(Skills.search(nil, "postgre"), &(&1.name == "PostgreSQL"))
    assert Enum.any?(Skills.search(nil, "POSTGRE"), &(&1.name == "PostgreSQL"))
    assert length(Skills.search(nil, "a", 3)) == 3
    assert Skills.search(nil, "") == []
    assert Skills.search(nil, "100%_") == []
  end

  test "search/3 treats LIKE wildcards and backslashes as literal text" do
    for q <- ["_", "%", "\\", "e_i"], do: assert(Skills.search(nil, q) == [])
  end

  test "graph/1 carries prerequisites and transfers from the seed" do
    %Graph{} = graph = Skills.graph(nil)
    phoenix = Skills.get_by_name("Phoenix")
    elixir = Skills.get_by_name("Elixir")

    assert elixir.id in Map.fetch!(graph.hard, phoenix.id)
    assert graph.transfers != []
  end

  test "every template skill name resolves and each tier-table stack has a template" do
    templates = Skills.list_templates()
    assert length(Enum.filter(templates, &(&1.kind == :role))) >= 8

    for t <- templates, s <- Enum.concat([t.skills | Map.values(t.skills_by_stack)]) do
      assert Skills.get_by_name(s.skill), "#{t.slug}: #{s.skill}"
      assert s.level in 1..5
    end

    assert Seed.unresolved_template_skills() == []

    tier_stacks =
      ~w(TypeScript JavaScript Python PHP Ruby Java C# Kotlin Scala Swift Dart Golang Rust C++ Elixir Clojure)

    stack_skills = for %{kind: :stack} = t <- templates, do: hd(t.skills).skill
    assert tier_stacks -- stack_skills == []
  end

  test "every role's stacks resolve to stack templates, and Frontend engineer · React holds React.js once" do
    roles = for %{kind: :role} = t <- Skills.list_templates(), do: t
    assert length(roles) == 8

    for role <- roles do
      stacks = Skills.role_stacks(role.slug)
      assert stacks != [], role.slug
      assert Enum.map(stacks, & &1.slug) == role.stacks
      assert Enum.all?(stacks, &(&1.kind == :stack))
      assert Map.keys(role.skills_by_stack) -- role.stacks == [], role.slug
    end

    react = Skills.get_template("frontend-engineer", "stack-react")
    assert react.name == "Frontend engineer · React"
    assert [%{level: 4}] = Enum.filter(react.skills, &(&1.skill == "React.js"))

    for role <- ["frontend-engineer", "fullstack-engineer"] do
      refute Enum.any?(Skills.get_template(role).skills, &(&1.skill == "React.js")), role
    end
  end

  test "the Frontend engineer · React plan puts HTML and CSS before React.js" do
    {:ok, learner} = Learners.create_learner()
    scope = Scope.for_learner(learner)
    {:ok, _} = Learners.set_goal(scope, %{template: "frontend-engineer", stack: "stack-react"})

    assert {:ok, plan} = Switchback.Paths.current(scope)
    names = Enum.map(plan.steps, & &1.skill_name)
    react = Enum.find_index(names, &(&1 == "React.js"))

    for foundation <- ["HTML", "CSS"] do
      assert Enum.find_index(names, &(&1 == foundation)) < react, foundation
    end
  end

  test "Full-stack engineer · Elixir sets the Elixir stack and a web layer, with no Node.js or TypeScript" do
    {:ok, learner} = Learners.create_learner()
    scope = Scope.for_learner(learner)

    assert {:ok, %{title: "Full-stack engineer · Elixir"}} =
             Learners.set_goal(scope, %{template: "fullstack-engineer", stack: "stack-elixir"})

    names = Enum.map(Learners.list_goal_skills(scope), & &1.skill.name)
    assert ~w(Phoenix LiveView HTML CSS) -- names == []
    refute "Node.js" in names or "TypeScript" in names

    parts = Skills.goal_parts("fullstack-engineer+stack-elixir")
    for name <- names, do: assert(Enum.any?(parts, &(name in &1.names)), name)

    react = Skills.get_template("fullstack-engineer", "stack-react")
    assert "Node.js" in Enum.map(react.skills, & &1.skill)
  end

  test "goal_parts/1 names the stack then the role a goal was built from, and nothing for no template" do
    assert [%{key: :stack, title: "From the Elixir stack", names: stack_names}, role] =
             Skills.goal_parts("backend-engineer+stack-elixir")

    assert role.key == :role and role.title == "From the Backend engineer role"
    assert "Phoenix" in stack_names and "SQL" in role.names

    assert [%{key: :stack}] = Skills.goal_parts("stack-go")
    assert [%{key: :role}] = Skills.goal_parts("backend-engineer")
    assert Skills.goal_parts(nil) == []
    assert Skills.goal_parts("not-a-template") == []
  end

  test "stack_groups/1 puts a stack under Frameworks when its first skill is a framework" do
    stacks = Enum.filter(Skills.list_templates(), &(&1.kind == :stack))
    {languages, frameworks} = Skills.stack_groups(stacks)

    assert Enum.map(frameworks, & &1.slug) ==
             ~w(stack-react stack-vue stack-angular stack-svelte)

    assert length(languages) == 16
    assert Enum.all?(languages, &String.starts_with?(&1.slug, "stack-"))
  end

  test "a role combines only with a stack on its list" do
    assert Skills.get_template("frontend-engineer", "stack-elixir") == nil
    assert Skills.get_template("backend-engineer", "stack-react") == nil
    assert Skills.get_template("frontend-engineer", "stack-vue").name == "Frontend engineer · Vue"
  end

  test "a role with a stack takes both skill sets once each, at the higher target level" do
    role = %{
      slug: "mobile-developer",
      name: "Mobile developer",
      kind: :role,
      skills: [
        %{skill: "Kotlin", level: 3},
        %{skill: "Flutter", level: 4},
        %{skill: "Git", level: 3}
      ]
    }

    stack = %{
      slug: "stack-dart",
      name: "Learn Dart",
      kind: :stack,
      skills: [
        %{skill: "Dart", level: 4},
        %{skill: "Flutter", level: 3},
        %{skill: "Kotlin", level: 4}
      ]
    }

    combined = Skills.combine_templates(role, stack)

    assert combined.name == "Mobile developer · Dart"
    assert combined.kind == :role
    assert combined.target_stack == "Learn Dart"

    assert Enum.sort(Enum.map(combined.skills, &{&1.skill, &1.level})) ==
             [{"Dart", 4}, {"Flutter", 4}, {"Git", 3}, {"Kotlin", 4}]

    assert Skills.get_template("backend-engineer", "stack-elixir").name ==
             "Backend engineer · Elixir"

    assert Skills.get_template("backend-engineer", "stack-cobol") == nil
    assert Skills.get_template("stack-go", "stack-elixir") == nil
  end

  describe "learner-scoped skills" do
    setup do
      {:ok, a} = Learners.create_learner()
      {:ok, b} = Learners.create_learner()

      mine =
        Repo.insert!(%Skill{
          name: "Mine",
          slug: "mine",
          kind: :tool,
          base_hours: 2.0,
          learner_id: a.id
        })

      %{a: Scope.for_learner(a), b: Scope.for_learner(b), mine: mine}
    end

    test "fetch_skill/2 finds shared skills and the learner's own custom ones", %{
      a: a,
      b: b,
      mine: mine
    } do
      elixir = Skills.get_by_name("Elixir")

      assert {:ok, %Skill{name: "Elixir"}} = Skills.fetch_skill(a, elixir.id)
      assert {:ok, %Skill{name: "Mine"}} = Skills.fetch_skill(a, mine.id)
      assert {:error, :not_found} = Skills.fetch_skill(b, mine.id)
      assert {:error, :not_found} = Skills.fetch_skill(a, 0)
      assert {:error, :not_found} = Skills.fetch_skill(a, "abc")
    end

    test "visible_ids/2 keeps shared skills and the learner's own custom ones, never another's",
         %{
           a: a,
           b: b,
           mine: mine
         } do
      elixir = Skills.get_by_name("Elixir")
      ids = [elixir.id, mine.id, 0, nil, "abc"]

      assert Skills.visible_ids(a, ids) == MapSet.new([elixir.id, mine.id])
      assert Skills.visible_ids(b, ids) == MapSet.new([elixir.id])
    end

    test "search/3 includes the learner's own custom skills and no one else's", %{a: a, b: b} do
      assert [%{name: "Mine"}] = Skills.search(a, "mine")
      assert Skills.search(b, "mine") == []
      assert Skills.search(nil, "mine") == []
    end

    test "list_custom_skills/1 returns only the learner's own", %{a: a, b: b, mine: mine} do
      assert [%{id: id}] = Skills.list_custom_skills(a)
      assert id == mine.id
      assert Skills.list_custom_skills(b) == []
    end

    test "graph/1 with a scope adds that learner's custom skills only", %{a: a, b: b, mine: mine} do
      assert Map.has_key?(Skills.graph(a).skills, mine.id)
      refute Map.has_key?(Skills.graph(b).skills, mine.id)
      refute Map.has_key?(Skills.graph(nil).skills, mine.id)
      assert map_size(Skills.graph(b).skills) == 111
    end

    test "change_custom_skill/2 validates without writing and carries the owner's slug", %{a: a} do
      good = Skills.change_custom_skill(a, %{name: "Gleam", kind: :language, base_hours: 30})
      assert good.valid?
      assert Ecto.Changeset.get_field(good, :slug) == "mine-#{a.learner.id}-gleam"

      bad = Skills.change_custom_skill(a, %{name: "", kind: :language, base_hours: 0})
      assert Keyword.has_key?(bad.errors, :name)
      assert Keyword.has_key?(bad.errors, :base_hours)
      assert Repo.get_by(Skill, slug: "mine-#{a.learner.id}-gleam") == nil
    end

    test "create_custom_skill/2 stores hard prerequisites the learner can see", %{a: a, b: b} do
      elixir = Skills.get_by_name("Elixir")

      attrs = %{name: "Gleam", kind: :language, base_hours: 30, prerequisites: [elixir.id]}
      assert {:ok, gleam} = Skills.create_custom_skill(a, attrs)

      assert elixir.id in Map.fetch!(Skills.graph(a).hard, gleam.id)
      refute Map.has_key?(Skills.graph(b).skills, gleam.id)
    end

    test "create_custom_skill/2 refuses a prerequisite the learner cannot see", %{a: a, b: b} do
      {:ok, theirs} = Skills.create_custom_skill(b, %{name: "Theirs", kind: :tool, base_hours: 3})
      attrs = %{name: "Mine too", kind: :tool, base_hours: 3, prerequisites: [theirs.id]}

      assert {:error, :unknown_prerequisite} = Skills.create_custom_skill(a, attrs)
      assert Repo.get_by(Skill, slug: "mine-#{a.learner.id}-mine-too") == nil
    end

    test "graph/1 leaves out a prerequisite row whose required skill is another learner's", %{
      a: a,
      b: b,
      mine: mine
    } do
      phoenix = Skills.get_by_name("Phoenix")

      Repo.insert!(%Skills.Prerequisite{
        skill_id: phoenix.id,
        requires_id: mine.id,
        strength: :hard
      })

      assert mine.id in Map.fetch!(Skills.graph(a).hard, phoenix.id)
      refute mine.id in Map.fetch!(Skills.graph(b).hard, phoenix.id)
      refute Enum.any?(Skills.graph(nil).hard, fn {_k, v} -> mine.id in v end)
    end
  end

  test "the level rubric has five ordered levels, each with years, depth and recency" do
    rubric = Skills.level_rubric()

    assert Enum.map(rubric, & &1.level) == [1, 2, 3, 4, 5]

    for level <- rubric, field <- [:name, :years, :depth, :recency] do
      assert String.trim(Map.fetch!(level, field)) != "", "level #{level.level} lacks #{field}"
    end
  end
end
