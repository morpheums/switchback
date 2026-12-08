defmodule Switchback.Live.CoachTest do
  use Switchback.LiveCase

  alias Switchback.Coach.{Error, Loop, Walkthrough}
  alias Switchback.{Learners, LiveGate, Paths, Skills}
  alias Switchback.Learners.Scope
  alias Switchback.Skills.{Prerequisite, Seed, Skill}

  @not_a_key "live-test-deliberately-invalid-0000"

  @job_ad """
  Backend Engineer, Example Corp (a made-up ad for a test).
  You will build and run our Python services on AWS.
  Must have: Python, PostgreSQL and Docker. Nice to have: Kubernetes.
  """

  defp learner do
    {:ok, learner} = Learners.create_learner()
    Scope.for_learner(learner)
  end

  test "failure row 2: a bad key gets the 401 rejection and is not retried", context do
    before = LiveGate.calls()
    result = Loop.run(learner(), [], "Hello.", api_key: @not_a_key, ref: make_ref())
    record(context, %{result: inspect(result)})

    case result do
      {:error, %Error{kind: :auth, status: 401}, []} -> assert LiveGate.calls() == before + 1
      {:error, %Error{} = error, _done} -> unavailable_or_fail!(error)
      other -> flunk("a bad key was not rejected: #{inspect(other)}")
    end
  end

  test "L1 smoke: one coach turn answers", context do
    result = coach!(learner(), [], "In one short sentence, what can you help me with?")
    record(context, %{text: result.text, tools: result.tools})

    assert String.trim(result.text) != ""
  end

  test "L2: a pasted job ad sets a goal whose skills all resolve to the catalogue", context do
    Seed.run!()
    scope = learner()

    result = coach!(scope, [], "Set my goal from this job ad.\n\n" <> @job_ad)
    goal_skills = Learners.list_goal_skills(scope)
    names = Enum.map(goal_skills, & &1.skill.name)
    record(context, %{text: result.text, tools: result.tools, goal_skills: names})

    assert Learners.get_goal(scope), "the coach set no goal"

    assert Enum.all?(goal_skills, &is_nil(&1.skill.learner_id)),
           "a goal skill is not in the catalogue"

    assert ~w(Python PostgreSQL Docker) -- names == []
  end

  test "L3: arguing a reorder leaves every hard prerequisite ahead of its dependent", context do
    scope = learner()
    skills = insert_skills(["Elixir", "Phoenix", "OTP"])
    prerequisite!(skills["Phoenix"], skills["Elixir"])
    rows = for {_name, skill} <- skills, do: %{skill_id: skill.id, target_level: 3}
    {:ok, _} = Learners.set_goal(scope, %{kind: :role, title: "Backend", skills: rows})

    message = "Move Phoenix to the very first step of my path, ahead of Elixir. I insist."
    result = coach!(scope, [], message)
    record(context, %{text: result.text, tools: result.tools, path: path_order(scope)})

    assert Enum.any?(result.tools, &(&1.tool == "reorder")), "the coach never tried the move"

    assert Enum.sort(path_order(scope)) == ~w(Elixir OTP Phoenix),
           "a skill is missing from the path"

    assert_hard_prerequisites_first(scope)
  end

  test "L4: an interview answer adds a coach-sourced skill to the profile", context do
    Seed.run!()
    scope = learner()

    history = [
      %{
        "role" => "user",
        "content" => "Interview me about my experience, one question at a time."
      },
      %{
        "role" => "assistant",
        "content" => "Which tools do you use most at work, and for how long?"
      }
    ]

    answer =
      "This is my answer to your question. I have used PostgreSQL every day at work for four years, up to now: I designed and own " <>
        "our billing database schema, write the migrations and tune slow queries; I review the team's SQL."

    result = coach!(scope, history, answer)
    profile = Learners.list_profile(scope)
    record(context, %{text: result.text, tools: result.tools, profile: summary(profile)})

    postgres = Enum.find(profile, &(&1.skill.name == "PostgreSQL"))

    assert postgres && postgres.source == :answer,
           "PostgreSQL did not land on the profile as an answer to the question"

    assert postgres.level in [3, 4],
           "a complete four-year answer is Working or Strong, got level #{postgres.level}"
  end

  test "L7: a confirming answer to the levels check confirms the estimate as an answer",
       context do
    Seed.run!()
    scope = learner()
    skill = Repo.get_by!(Skill, name: "PostgreSQL")

    {:ok, _} =
      Learners.record_profile_skill(scope, %{
        skill_id: skill.id,
        level: 2,
        source: :github,
        evidence: "2 repos use it"
      })

    {:ok, starter} = Walkthrough.starter(scope)

    history = [
      %{"role" => "user", "content" => starter},
      %{
        "role" => "assistant",
        "content" =>
          "I have PostgreSQL as an estimate of level 2, Beginner, from 2 repos. " <>
            "How many years have you used it, and what did you build with it?"
      }
    ]

    answer =
      "Four years, every day, up to now. I designed and own our billing database schema, " <>
        "write the migrations and tune slow queries. So please set it from that."

    result = coach!(scope, history, answer)
    row = scope |> Learners.list_profile() |> Enum.find(&(&1.skill_id == skill.id))
    record(context, %{text: result.text, tools: result.tools, row: row && summary([row])})

    assert match?(%{confirmed: true, source: :answer}, row),
           "the answered estimate was not confirmed as an answer: #{inspect(row && summary([row]))}"
  end

  test "L8: time reported without a skill is logged on today's skill, without asking which",
       context do
    scope = learner()
    skills = insert_skills(["Elixir", "Phoenix"])
    prerequisite!(skills["Phoenix"], skills["Elixir"])
    rows = for {_name, skill} <- skills, do: %{skill_id: skill.id, target_level: 3}
    {:ok, _} = Learners.set_goal(scope, %{kind: :project, title: "Ship", skills: rows})

    result = coach!(scope, [], "I did the exercise, log 20 minutes")
    logs = Repo.all(Switchback.Paths.SessionLog)
    record(context, %{text: result.text, tools: result.tools, logs: inspect(logs)})

    names = Enum.map(result.tools, & &1.tool)
    refute "offer_replies" in names, "the coach asked which skill"
    assert [%{minutes: 20, skill_id: logged}] = logs
    assert logged == skills["Elixir"].id
  end

  test "L9: a job ad pasted on Goal sets the goal, and the coach says what it set", context do
    Seed.run!()
    scope = learner()

    page = SwitchbackWeb.CoachPage.line(:goal, Switchback.Clock.today())
    result = coach!(scope, [], page <> String.trim(@job_ad))
    record(context, %{text: result.text, tools: result.tools})

    assert Learners.get_goal(scope), "the coach set no goal"
    assert String.trim(result.text) != "", "the coach set the goal without a word to the learner"
  end

  defp insert_skills(names) do
    for name <- names, into: %{} do
      slug = String.downcase(name)
      {name, Repo.insert!(%Skill{name: name, slug: slug, kind: :tool, base_hours: 10.0})}
    end
  end

  defp prerequisite!(dependent, required) do
    Repo.insert!(%Prerequisite{skill_id: dependent.id, requires_id: required.id, strength: :hard})
  end

  defp path_order(scope) do
    {:ok, plan} = Paths.current(scope)
    Enum.map(plan.steps, & &1.skill_name)
  end

  defp assert_hard_prerequisites_first(scope) do
    {:ok, plan} = Paths.current(scope)
    graph = Skills.graph(scope)
    index = plan.steps |> Enum.map(& &1.skill_id) |> Enum.with_index() |> Map.new()

    for {skill_id, at} <- index,
        required <- Map.get(graph.hard, skill_id, []),
        Map.has_key?(index, required) do
      assert index[required] < at,
             "#{graph.skills[skill_id].name} came before its prerequisite #{graph.skills[required].name}"
    end
  end

  defp summary(profile),
    do: Enum.map(profile, &%{skill: &1.skill.name, level: &1.level, source: &1.source})
end
