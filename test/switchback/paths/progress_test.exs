defmodule Switchback.Paths.ProgressTest do
  use Switchback.DataCase, async: false

  alias Switchback.{Learners, Paths}
  alias Switchback.Learners.Scope
  alias Switchback.Paths.{SessionLog, StudyDays}
  alias Switchback.Skills.Skill

  @today ~D[2026-12-07]

  setup do
    {:ok, learner} = Learners.create_learner()
    {:ok, other} = Learners.create_learner()
    scope = Scope.for_learner(learner)
    {:ok, _} = Learners.set_time_budget(scope, %{minutes_per_day: 60, weekdays: [1, 2, 3, 4, 5]})

    big = Repo.insert!(%Skill{name: "Big", slug: "big", kind: :tool, base_hours: 30.0})
    small = Repo.insert!(%Skill{name: "Small", slug: "small", kind: :tool, base_hours: 2.0})
    %{scope: scope, other: Scope.for_learner(other), big: big, small: small}
  end

  defp set_goal(scope, skills) do
    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :project,
        title: "Ship",
        skills: Enum.map(skills, &%{skill_id: &1.id, target_level: 3})
      })
  end

  test "recording a session moves the remaining hours", %{scope: scope, big: big} do
    set_goal(scope, [big])
    {:ok, before} = Paths.current(scope)
    assert {:ok, _} = Paths.record_session(scope, @today)
    {:ok, after_plan} = Paths.current(scope)

    assert after_plan.estimates[big.id].total == before.estimates[big.id].total - 1
    assert {:ok, %{state: :in_progress}} = Paths.session_state(scope, @today)
  end

  test "once the planned time is used, session_state asks done or more", %{
    scope: scope,
    small: small
  } do
    set_goal(scope, [small])

    assert {:ok, %{state: :in_progress, step: %{skill_id: id}}} =
             Paths.session_state(scope, @today)

    assert id == small.id

    {:ok, _} = Paths.record_session(scope, @today)

    assert {:ok, %{state: :done_or_more, logged_minutes: 60, logged_today?: true}} =
             Paths.session_state(scope, @today)
  end

  test "completing a step raises the profile level and marks the step done", %{
    scope: scope,
    small: small
  } do
    set_goal(scope, [small])

    assert {:ok, _} = Paths.complete_step(scope, small.id)

    assert [%{skill_id: id, level: 3}] = Learners.list_profile(scope)
    assert id == small.id
    assert [%{level_at_add: 0}] = Learners.list_goal_skills(scope)

    small_id = small.id
    {:ok, plan} = Paths.current(scope)
    assert [%{skill_id: ^small_id}] = plan.steps
    assert {:error, :no_step} = Paths.session_state(scope, @today)
    assert [%{status: :held}] = plan.gap_items
  end

  test "completing a step never lowers a level held above its target", %{
    scope: scope,
    small: small
  } do
    {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: small.id, level: 4}, confirm: true)
    set_goal(scope, [small])

    assert {:ok, _} = Paths.complete_step(scope, small.id)
    assert [%{level: 4}] = Learners.list_profile(scope)
  end

  test "complete_step refuses a skill that is not a step", %{scope: scope, big: big} do
    assert {:error, :no_goal} = Paths.complete_step(scope, big.id)
    set_goal(scope, [big])
    assert {:error, :not_a_step} = Paths.complete_step(scope, -1)
  end

  test "progress survives a reorder: logged minutes stay on the same skill", %{
    scope: scope,
    big: big,
    small: small
  } do
    set_goal(scope, [big, small])
    {:ok, plan} = Paths.current(scope)
    first = hd(plan.steps).skill_id
    {:ok, _} = Paths.record_session(scope, @today)

    other = if first == big.id, do: small.id, else: big.id
    {:ok, _} = Learners.set_order_preferences(scope, [other, first])

    {:ok, replanned} = Paths.current(scope)
    assert hd(replanned.steps).skill_id == other
    assert replanned.estimates[first].logged == 1
    assert replanned.estimates[other].logged == 0
  end

  test "sessions are per learner", %{scope: scope, other: other, big: big} do
    set_goal(scope, [big])
    set_goal(other, [big])
    {:ok, _} = Paths.record_session(scope, @today)

    assert {:ok, %{logged_minutes: 0}} = Paths.session_state(other, @today)
    assert {:ok, %{logged_minutes: 60}} = Paths.session_state(scope, @today)
  end

  test "undo_session takes back the session logged for that day and no other", %{
    scope: scope,
    big: big
  } do
    set_goal(scope, [big])
    {:ok, _} = Paths.record_session(scope, Date.add(@today, -1))
    {:ok, _} = Paths.record_session(scope, @today)

    assert :ok = Paths.undo_session(scope, @today)

    assert {:ok, %{logged_minutes: 60, logged_today?: false}} =
             Paths.session_state(scope, @today)

    assert Paths.session_days(scope) == [Date.add(@today, -1)]
  end

  test "undo_session with nothing logged that day changes nothing", %{scope: scope, big: big} do
    set_goal(scope, [big])
    {:ok, _} = Paths.record_session(scope, Date.add(@today, -1))

    assert :ok = Paths.undo_session(scope, @today)
    assert Paths.session_days(scope) == [Date.add(@today, -1)]
  end

  test "undo_session never touches another learner's sessions", %{
    scope: scope,
    other: other,
    big: big
  } do
    set_goal(scope, [big])
    set_goal(other, [big])
    {:ok, _} = Paths.record_session(other, @today)

    assert :ok = Paths.undo_session(scope, @today)
    assert Paths.session_days(other) == [@today]
  end

  test "undo_session needs a goal and a step", %{scope: scope, small: small} do
    assert {:error, :no_goal} = Paths.undo_session(scope, @today)

    set_goal(scope, [small])
    {:ok, _} = Paths.complete_step(scope, small.id)
    assert {:error, :no_step} = Paths.undo_session(scope, @today)
  end

  test "recording twice on one day logs one session, as a double click would", %{
    scope: scope,
    big: big
  } do
    set_goal(scope, [big])
    {:ok, first} = Paths.record_session(scope, @today)
    {:ok, second} = Paths.record_session(scope, @today)

    assert second.id == first.id
    assert {:ok, %{logged_minutes: 60}} = Paths.session_state(scope, @today)
  end

  test "a session log needs a day and positive minutes" do
    assert SessionLog.changeset(%SessionLog{}, %{on: @today, minutes: 20}).valid?
    refute SessionLog.changeset(%SessionLog{}, %{on: @today, minutes: 0}).valid?
    refute SessionLog.changeset(%SessionLog{}, %{minutes: 20}).valid?
  end

  test "session_days lists each logged day once, oldest first, for this learner only", %{
    scope: scope,
    other: other,
    big: big
  } do
    set_goal(scope, [big])
    set_goal(other, [big])
    {:ok, _} = Paths.record_session(scope, @today)
    {:ok, _} = Paths.record_session(scope, Date.add(@today, -3))
    {:ok, _} = Paths.record_session(other, Date.add(@today, -1))

    assert Paths.session_days(scope) == [Date.add(@today, -3), @today]
    assert Paths.session_days(other) == [Date.add(@today, -1)]
  end

  describe "since_last_visit" do
    defp visited(scope, at),
      do: Scope.for_learner(%{scope.learner | last_seen_at: at})

    test "counts the study days missed since the last session or the previous visit", %{
      scope: scope,
      big: big
    } do
      set_goal(scope, [big])
      {:ok, _} = Paths.record_session(scope, ~D[2026-12-01])

      assert %{since: ~D[2026-12-01], missed: missed, moved: 3, finish: %Date{}, diff: nil} =
               Paths.since_last_visit(scope, @today)

      assert missed == [~D[2026-12-02], ~D[2026-12-03], ~D[2026-12-04]]

      seen = visited(scope, ~U[2026-12-03 09:00:00Z])

      assert %{since: ~D[2026-12-03], missed: [~D[2026-12-04]], moved: 1} =
               Paths.since_last_visit(seen, @today)
    end

    test "is nil when no study day was missed and the path did not change", %{
      scope: scope,
      big: big
    } do
      set_goal(scope, [big])
      {:ok, _} = Paths.record_session(scope, Date.add(@today, -1))

      assert Paths.since_last_visit(scope, @today) == nil
      assert Paths.since_last_visit(visited(scope, ~U[2026-12-04 09:00:00Z]), @today) == nil
    end

    test "carries the diff when the path changed after the last visit", %{
      scope: scope,
      big: big,
      small: small
    } do
      set_goal(scope, [big])
      {:ok, _} = Paths.current_with_version(scope)

      Repo.update_all(Switchback.Paths.PlanVersion,
        set: [
          inserted_at: DateTime.add(DateTime.utc_now(), -5 * 86_400) |> DateTime.truncate(:second)
        ]
      )

      set_goal(scope, [big, small])
      {:ok, _} = Paths.current_with_version(scope)
      before_change = visited(scope, DateTime.add(DateTime.utc_now(), -2 * 86_400))

      assert %{diff: %Switchback.Planning.Diff{added: [_ | _]}} =
               Paths.since_last_visit(before_change, Switchback.Clock.today())
    end
  end

  describe "study-day rules" do
    test "behind counts study days with no session from the first session to yesterday" do
      days = [~D[2026-12-01], ~D[2026-12-02]]
      assert StudyDays.behind(days, @today, [1, 2, 3, 4, 5]) == 2
      assert StudyDays.behind([], @today, [1, 2, 3, 4, 5]) == 0
    end

    test "next_session is the first study day after today" do
      assert StudyDays.next_session(~D[2026-12-04], [1, 2, 3, 4, 5]) == ~D[2026-12-07]
      assert StudyDays.next_session(~D[2026-12-07], [1, 2, 3, 4, 5]) == ~D[2026-12-08]
    end

    @tag timeout: 2_000
    test "next_session refuses an empty weekdays list instead of looping" do
      none = List.delete([1], 1)
      assert_raise FunctionClauseError, fn -> StudyDays.next_session(@today, none) end
    end

    test "the strip marks logged, today, missed and off days over the last week" do
      strip = StudyDays.strip([~D[2026-12-03]], @today, [1, 2, 3, 4, 5])
      states = Map.new(strip, &{&1.date, &1.state})

      assert length(strip) == 7
      assert states[~D[2026-12-03]] == :done
      assert states[~D[2026-12-02]] == :off
      assert states[~D[2026-12-04]] == :missed
      assert states[~D[2026-12-05]] == :off
      assert states[@today] == :today
    end

    test "the week sum pairs done days with the study days the strip counts" do
      days = [~D[2026-12-03]]
      strip = StudyDays.strip(days, @today, [1, 2, 3, 4, 5])
      assert StudyDays.week_sum(strip, [1, 2, 3, 4, 5]) == {1, 3}
    end
  end

  describe "progress" do
    test "feeds the page rows, the behind count and the next session", %{scope: scope, big: big} do
      set_goal(scope, [big])
      {:ok, _} = Paths.record_session(scope, ~D[2026-12-03])
      {:ok, plan} = Paths.current(scope)
      fresh = Scope.for_learner(Learners.get_learner(scope.learner.id))

      progress = Paths.progress(fresh, @today, plan)

      assert [%{current?: true, done: 1}] = progress.rows
      assert progress.behind == 1
      assert progress.next_session == ~D[2026-12-08]
      assert progress.session.number == 2
      assert progress.session.remaining == 11
      assert progress.session.level_after == 3
    end

    test "load reads the plan and its progress in one snapshot, with the strip from the path's start",
         %{scope: scope, big: big} do
      set_goal(scope, [big])

      assert {:ok, %{plan: plan, version: %{number: 1}, progress: progress, since: nil}} =
               Paths.load(scope, @today)

      assert plan.steps != []
      assert progress.today_info.session == progress.session
      assert hd(progress.strip).date == hd(Paths.path_steps(plan)).start_date
      refute Enum.any?(progress.strip, &(&1.state == :missed))
    end

    test "load says there are no steps when the goal needs nothing", %{scope: scope} do
      {:ok, _} = Learners.set_goal(scope, %{kind: :project, title: "Ship it", skills: []})

      assert {:error, :no_steps} = Paths.load(scope, @today)
    end

    test "reads a budget changed after the scope was built", %{scope: scope, big: big} do
      set_goal(scope, [big])
      {:ok, _} = Learners.set_time_budget(scope, %{minutes_per_day: 40, weekdays: [3]})
      {:ok, plan} = Paths.current(scope)

      assert %{session: %{planned: 18}, next_session: ~D[2026-12-09]} =
               Paths.today(scope, @today, plan)

      assert %{session: %{planned: 18}, next_session: ~D[2026-12-09]} =
               Paths.progress(scope, @today, plan)

      assert %{minutes: 20} = Paths.alternative_budget(scope)
    end
  end

  describe "today" do
    test "numbers the current step among all the path's steps, finished ones included", %{
      scope: scope,
      big: big,
      small: small
    } do
      set_goal(scope, [big, small])
      {:ok, plan} = Paths.current(scope)
      [first | _] = Paths.path_steps(plan)
      {:ok, _} = Paths.complete_step(scope, first.step.skill_id)
      {:ok, plan} = Paths.current(scope)

      assert %{step_number: 2, steps: 2} = Paths.today(scope, @today, plan)

      [second] = Paths.path_steps(plan)
      {:ok, _} = Paths.complete_step(scope, second.step.skill_id)
      {:ok, plan} = Paths.current(scope)

      assert %{session: nil, step_number: nil} = Paths.today(scope, @today, plan)
    end
  end

  describe "who logged a session" do
    test "the coach's note and source are stored, and a repeat the same day replaces them", %{
      scope: scope,
      big: big
    } do
      assert {:ok, %{source: :coach, evidence: "4 of 4 tests pass", minutes: 20}} =
               Paths.record_minutes(scope, big.id, 20, @today,
                 source: :coach,
                 evidence: "4 of 4 tests pass"
               )

      assert {:ok, %{source: :editor, evidence: nil, minutes: 35}} =
               Paths.record_minutes(scope, big.id, 35, @today, source: :editor)

      assert [%{minutes: 35, source: :editor}] = Repo.all(SessionLog)
    end

    test "a page-logged session reads as yours", %{scope: scope, big: big} do
      set_goal(scope, [big])
      assert {:ok, %{source: :you, evidence: nil}} = Paths.record_session(scope, @today)
    end

    test "a page session the same day leaves the agent's row as it is", %{scope: scope, big: big} do
      set_goal(scope, [big])

      {:ok, _} =
        Paths.record_minutes(scope, big.id, 20, @today, source: :editor, evidence: "4 of 4 pass")

      assert {:ok, %{source: :editor, minutes: 20, evidence: "4 of 4 pass"}} =
               Paths.record_session(scope, @today)

      assert [%{minutes: 20, source: :editor}] = Repo.all(SessionLog)
    end

    test "a note over 300 characters is refused and nothing is logged", %{scope: scope, big: big} do
      long = String.duplicate("x", 301)

      assert {:error, %Ecto.Changeset{errors: [evidence: _]}} =
               Paths.record_minutes(scope, big.id, 20, @today, evidence: long)

      assert Repo.all(SessionLog) == []
    end
  end

  test "without a goal there is nothing to log", %{scope: scope} do
    assert {:error, :no_goal} = Paths.record_session(scope, @today)
    assert {:error, :no_goal} = Paths.session_state(scope, @today)
  end
end
