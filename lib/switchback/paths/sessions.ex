defmodule Switchback.Paths.Sessions do
  @moduledoc "Study sessions for `Switchback.Paths`: logging time, and the Progress page's view of it."

  import Ecto.Query

  alias Switchback.{Learners, Paths, Repo, Skills}
  alias Switchback.Learners.Scope
  alias Switchback.Paths.{SessionLog, StudyDays, Versions}
  alias Switchback.Planning.{Plan, Step}

  @plain_icon %{icon: nil, kind: :practice, custom?: false}

  def record_session(%Scope{learner: learner} = scope, %Date{} = today, opts \\ []) do
    with {:ok, plan} <- Paths.current(scope),
         %{skill_id: skill_id} <- current_step(plan) do
      key = [learner_id: learner.id, skill_id: skill_id, on: today]
      minutes = Learners.refresh_learner(scope).minutes_per_day

      with {:ok, _row} <-
             %SessionLog{learner_id: learner.id, skill_id: skill_id, source: source(opts)}
             |> SessionLog.changeset(%{on: today, minutes: minutes, evidence: opts[:evidence]})
             |> Repo.insert(on_conflict: :nothing, conflict_target: Keyword.keys(key)) do
        {:ok, Repo.get_by!(SessionLog, key)}
      end
    else
      nil -> {:error, :no_step}
      {:error, _} = error -> error
    end
  end

  def today_skill_id(%Scope{} = scope) do
    with {:ok, plan} <- Paths.current(scope),
         %{skill_id: skill_id} <- current_step(plan) do
      {:ok, skill_id}
    else
      nil -> {:error, :no_step}
      {:error, _} = error -> error
    end
  end

  def record_minutes(
        %Scope{learner: learner} = scope,
        skill_id,
        minutes,
        %Date{} = day,
        opts \\ []
      ) do
    source = source(opts)
    evidence = opts[:evidence]

    with {:ok, skill} <- visible_skill(scope, skill_id),
         {:ok, _row} <-
           %SessionLog{learner_id: learner.id, skill_id: skill.id, source: source}
           |> SessionLog.changeset(%{on: day, minutes: minutes, evidence: evidence})
           |> Repo.insert(
             on_conflict: [set: [minutes: minutes, source: source, evidence: evidence]],
             conflict_target: [:learner_id, :skill_id, :on]
           ) do
      row = Repo.get_by!(SessionLog, learner_id: learner.id, skill_id: skill.id, on: day)
      Phoenix.PubSub.broadcast(Switchback.PubSub, sessions_topic(scope), {:session_logged, row})
      {:ok, row}
    end
  end

  def subscribe_sessions(%Scope{} = scope),
    do: Phoenix.PubSub.subscribe(Switchback.PubSub, sessions_topic(scope))

  defp sessions_topic(%Scope{learner: %{id: id}}), do: "learner:#{id}:sessions"

  defp source(opts), do: Keyword.get(opts, :source, :you)

  defp visible_skill(scope, skill_id) do
    case Skills.fetch_skill(scope, skill_id) do
      {:ok, skill} -> {:ok, skill}
      {:error, :not_found} -> {:error, :unknown_skill}
    end
  end

  def undo_session(%Scope{learner: %{id: id}} = scope, %Date{} = day) do
    with {:ok, plan} <- Paths.current(scope),
         %{skill_id: skill_id} <- current_step(plan) do
      Repo.delete_all(
        from s in SessionLog,
          where: s.learner_id == ^id and s.skill_id == ^skill_id and s.on == ^day
      )

      :ok
    else
      nil -> {:error, :no_step}
      {:error, _} = error -> error
    end
  end

  def session_days(%Scope{learner: %{id: id}}) do
    Repo.all(
      from s in SessionLog,
        where: s.learner_id == ^id,
        distinct: true,
        order_by: s.on,
        select: s.on
    )
  end

  def load(%Scope{} = scope, %Date{} = today) do
    case Versions.current_with_version(scope) do
      {:ok, %{plan: %Plan{steps: [_ | _]} = plan} = current} ->
        {:ok,
         Map.merge(current, %{
           progress: progress(scope, today, plan),
           since: since_last_visit(scope, today)
         })}

      {:ok, _empty} ->
        {:error, :no_steps}

      {:error, _reason} = error ->
        error
    end
  end

  def progress(%Scope{} = scope, %Date{} = today, %Plan{} = plan) do
    learner = Learners.refresh_learner(scope)
    minutes = learner.minutes_per_day
    weekdays = learner.weekdays
    days = session_days(scope)

    %{session: session, day_off?: day_off?} = today_info = today(scope, today, plan)

    ids = Enum.map(Paths.path_steps(plan), & &1.step.skill_id)
    rows = progress_rows(plan, session, minutes, Skills.icon_refs(scope, ids))
    strip = StudyDays.strip(days, today, weekdays, strip_start(plan, days))

    %{
      session: session,
      day_off?: day_off?,
      today_info: today_info,
      rows: rows,
      scale: rows |> Enum.map(& &1.planned) |> Enum.max(fn -> 1 end) |> max(1),
      days: days,
      strip: strip,
      week_sum: StudyDays.week_sum(strip, weekdays),
      behind: StudyDays.behind(days, today, weekdays),
      next_session: StudyDays.next_session(today, weekdays),
      finished: if(rows == [], do: finished_summary(scope, days, today))
    }
  end

  # The earlier of the first scheduled session and the first logged one, so a re-planned path is not a new first week.
  defp strip_start(plan, days) do
    scheduled =
      case Paths.path_steps(plan) do
        [%{start_date: %Date{} = first} | _] -> first
        _ -> nil
      end

    [scheduled, List.first(days)] |> Enum.reject(&is_nil/1) |> Enum.min(Date, fn -> nil end)
  end

  def today(%Scope{} = scope, %Date{} = date) do
    case Paths.current(scope) do
      {:ok, plan} -> today(scope, date, plan)
      {:error, _} -> nil
    end
  end

  def today(%Scope{} = scope, %Date{} = date, %Plan{} = plan) do
    learner = Learners.refresh_learner(scope)

    session =
      case plan_state(scope, date, plan) do
        {:ok, state} -> progress_session(state, learner.minutes_per_day)
        {:error, _} -> nil
      end

    started? =
      case Paths.path_steps(plan) do
        [%{start_date: %Date{} = first} | _] -> Date.compare(first, date) != :gt
        _ -> true
      end

    %{
      session: session,
      steps: length(plan.schedule.steps),
      step_number: step_number(plan, session),
      day_off?:
        session != nil and not (started? and StudyDays.study_day?(date, learner.weekdays)),
      next_session: StudyDays.next_session(date, learner.weekdays)
    }
  end

  defp step_number(_plan, nil), do: nil

  defp step_number(plan, %{step: %{skill_id: id}}) do
    case Enum.find_index(plan.schedule.steps, &(&1.step.skill_id == id)) do
      nil -> nil
      index -> index + 1
    end
  end

  defp progress_session(state, minutes) do
    done = div(state.logged_minutes, minutes)
    planned = div(state.planned_minutes, minutes)
    number = if state.logged_today?, do: done, else: done + 1

    planned = max(planned, number)

    Map.merge(state, %{
      done: done,
      planned: planned,
      remaining: max(planned - done, 0),
      level_after: Paths.completion_level(state.step),
      number: number,
      prompt?: state.state == :done_or_more
    })
  end

  defp progress_rows(plan, session, minutes, icons) do
    slots = Paths.path_steps(plan)

    for {slot, number} <- Enum.with_index(slots, 1) do
      step = slot.step
      current? = number == 1 and session != nil

      done =
        if current?,
          do: session.done,
          else: div(plan.estimates[step.skill_id].logged * 60, minutes)

      %{
        id: step.skill_id,
        number: number,
        name: step.skill_name,
        skill: Map.get(icons, step.skill_id, @plain_icon),
        slot: slot,
        step: step,
        current?: current?,
        done: done,
        planned: if(current?, do: session.planned, else: done + slot.sessions)
      }
    end
  end

  defp finished_summary(scope, days, today) do
    largest =
      scope
      |> Versions.versions()
      |> Enum.map(& &1.snapshot)
      |> Enum.max_by(& &1.total_hours, fn -> nil end)

    %{
      steps: largest && length(largest.steps),
      hours: largest && largest.total_hours,
      from: List.first(days) || today,
      on: List.last(days) || today
    }
  end

  def since_last_visit(%Scope{learner: %{last_seen_at: seen}} = scope, %Date{} = today) do
    weekdays = Learners.refresh_learner(scope).weekdays
    days = session_days(scope)
    visit = visit_date(seen, today)
    missed = missed_days(days, visit, today, weekdays)
    diff = Versions.path_change_since(scope, seen)

    if missed == [] and is_nil(diff) do
      nil
    else
      %{
        since:
          [visit, List.last(days)] |> Enum.reject(&is_nil/1) |> Enum.max(Date, fn -> nil end),
        missed: missed,
        moved: length(missed),
        finish: finish_date(scope),
        diff: diff
      }
    end
  end

  defp visit_date(nil, _today), do: nil

  defp visit_date(seen, today) do
    date = DateTime.to_date(seen)
    if Date.compare(date, today) == :lt, do: date
  end

  defp missed_days([], _visit, _today, _weekdays), do: []

  defp missed_days(days, visit, today, weekdays) do
    first = Date.add(List.last(days), 1)
    first = if visit, do: Enum.max([first, Date.add(visit, 1)], Date), else: first

    StudyDays.study_days_between(first, Date.add(today, -1), weekdays)
  end

  defp finish_date(scope) do
    case Paths.current(scope) do
      {:ok, plan} -> plan.finish_date
      {:error, _} -> nil
    end
  end

  def session_state(%Scope{} = scope, %Date{} = today) do
    with {:ok, plan} <- Paths.current(scope), do: plan_state(scope, today, plan)
  end

  defp plan_state(scope, today, plan) do
    case current_step(plan) do
      nil ->
        {:error, :no_step}

      %{skill_id: skill_id} = step ->
        estimate = plan.estimates[skill_id]
        logged = Map.get(logged_minutes(scope), skill_id, 0)
        log = logged_on(scope, skill_id, today)

        {:ok,
         %{
           step: step,
           state: if(estimate.total == 0, do: :done_or_more, else: :in_progress),
           planned_minutes: (estimate.total + estimate.logged) * 60,
           logged_minutes: logged,
           remaining_hours: estimate.total,
           logged_today?: log != nil,
           log: log
         }}
    end
  end

  defp current_step(plan), do: Enum.find(plan.steps, &Step.open?/1)

  @doc false
  def logged_minutes(%Scope{learner: %{id: id}}) do
    from(s in SessionLog,
      where: s.learner_id == ^id,
      group_by: s.skill_id,
      select: {s.skill_id, sum(s.minutes)}
    )
    |> Repo.all()
    |> Map.new()
  end

  defp logged_on(%Scope{learner: %{id: id}}, skill_id, day) do
    Repo.one(
      from s in SessionLog,
        where: s.learner_id == ^id and s.skill_id == ^skill_id and s.on == ^day
    )
  end
end
