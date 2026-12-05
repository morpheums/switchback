defmodule SwitchbackWeb.ProgressLive do
  @moduledoc "Progress check: today's session, done against planned, and what comes next."
  use SwitchbackWeb, :live_view

  import SwitchbackWeb.PlanComponents

  alias Switchback.{Clock, Learners, Paths}

  @hatch "bg-[repeating-linear-gradient(135deg,transparent_0_3px,oklch(0.36_0.147_340/0.35)_3px_4px)]"
  @letters ~w(M T W T F S S)

  on_mount {SwitchbackWeb.LearnerAuth, :require_scope}

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket), do: Paths.subscribe(socket.assigns.current_scope)

    socket =
      socket
      |> assign(
        page_title: "Progress check",
        goal: Learners.get_goal(socket.assigns.current_scope),
        dismissed: nil,
        banner_open?: false,
        since_hidden?: false,
        more_dismissed?: false,
        confirm?: false,
        error?: false,
        completed: nil
      )
      |> load()

    {:ok, socket, layout: false}
  end

  @impl true
  def handle_event("log_session", _params, socket) do
    scope = socket.assigns.current_scope

    case Paths.record_session(scope, Clock.today()) do
      {:ok, _log} -> {:noreply, socket |> assign(error?: false, completed: nil) |> load()}
      {:error, _reason} -> {:noreply, assign(socket, error?: true)}
    end
  end

  def handle_event("undo_session", _params, socket) do
    _ = Paths.undo_session(socket.assigns.current_scope, Clock.today())
    {:noreply, load(socket)}
  end

  def handle_event("need_more", _params, socket),
    do: {:noreply, assign(socket, more_dismissed?: true)}

  def handle_event("ask_early", _params, socket), do: {:noreply, assign(socket, confirm?: true)}

  def handle_event("cancel_early", _params, socket),
    do: {:noreply, assign(socket, confirm?: false)}

  def handle_event("complete_step", _params, %{assigns: %{session: %{step: step}}} = socket) do
    case Paths.complete_step(socket.assigns.current_scope, step.skill_id) do
      {:ok, _skill} ->
        level = max(step.target_level, step.held_level)
        completed = "#{step.skill_name} is now level #{level} in your Skill profile."

        {:noreply,
         socket
         |> assign(completed: completed, confirm?: false, more_dismissed?: false, error?: false)
         |> load()}

      {:error, _reason} ->
        {:noreply, assign(socket, error?: true, confirm?: false)}
    end
  end

  def handle_event("complete_step", _params, socket), do: {:noreply, socket}

  def handle_event("since_ok", _params, socket),
    do: {:noreply, assign(socket, since_hidden?: true)}

  def handle_event("toggle_banner", _params, socket),
    do: {:noreply, assign(socket, banner_open?: !socket.assigns.banner_open?)}

  def handle_event("dismiss_banner", _params, %{assigns: %{banner: %{number: number}}} = socket),
    do: {:noreply, assign(socket, dismissed: number, banner_open?: false)}

  def handle_event("dismiss_banner", _params, socket), do: {:noreply, socket}

  @impl true
  def handle_info({:plan_changed, _version}, socket), do: {:noreply, load(socket)}

  defp load(socket) do
    scope = socket.assigns.current_scope
    goal = Learners.get_goal(scope)

    case goal && Paths.current_with_version(scope) do
      {:ok, %{plan: plan, version: version, diff: diff}} when plan.steps != [] ->
        load_plan(assign(socket, goal: goal), scope, plan, version, diff)

      _ ->
        assign(socket,
          goal: goal,
          plan: nil,
          rows: [],
          session: nil,
          banner: nil,
          days: [],
          missed: [],
          behind: 0,
          scale: 1,
          finished: nil
        )
    end
  end

  defp load_plan(socket, scope, plan, version, diff) do
    today = Clock.today()
    learner = scope.learner
    days = Paths.session_days(scope)

    session =
      case Paths.session_state(scope, today) do
        {:ok, state} -> session(state, learner.minutes_per_day)
        {:error, _} -> nil
      end

    rows = rows(plan, session, learner.minutes_per_day)
    behind = behind(days, today, learner.weekdays)

    assign(socket,
      plan: plan,
      rows: rows,
      session: session,
      banner: banner(version, diff, Map.new(rows, &{&1.id, &1.number}), plan),
      days: days,
      missed: missed(days, today, learner.weekdays),
      behind: behind,
      finished: if(rows == [], do: finished(scope, days, today)),
      scale: rows |> Enum.map(& &1.planned) |> Enum.max(fn -> 1 end) |> max(1)
    )
  end

  defp session(state, minutes) do
    done = div(state.logged_minutes, minutes)
    planned = div(state.planned_minutes, minutes)
    number = if state.logged_today?, do: done, else: done + 1

    Map.merge(state, %{
      done: done,
      planned: max(planned, number),
      number: number,
      prompt?: state.state == :done_or_more
    })
  end

  # Steps still to learn, in order; sessions come from the planned hours and the daily minutes.
  defp rows(plan, session, minutes) do
    slots = Enum.filter(plan.schedule.steps, &(&1.step.held_level < &1.step.target_level))

    for {slot, number} <- Enum.with_index(slots, 1) do
      step = slot.step
      current? = number == 1 and session != nil

      done =
        if current?,
          do: session.done,
          else: div(plan.estimates[step.skill_id].logged * 60, minutes)

      planned = if current?, do: session.planned, else: done + slot.sessions

      %{
        id: step.skill_id,
        number: number,
        name: step.skill_name,
        slot: slot,
        step: step,
        current?: current?,
        done: done,
        planned: planned
      }
    end
  end

  defp finished(scope, days, today) do
    largest =
      scope
      |> Paths.versions()
      |> Enum.map(& &1.snapshot)
      |> Enum.max_by(& &1.total_hours, fn -> nil end)

    %{
      steps: largest && length(largest.steps),
      hours: largest && largest.total_hours,
      from: List.first(days) || today,
      on: List.last(days) || today
    }
  end

  defp study_day?(date, weekdays), do: Date.day_of_week(date) in weekdays

  defp between(first, last) do
    if Date.compare(first, last) == :gt, do: [], else: Enum.to_list(Date.range(first, last))
  end

  # Study days after the last logged one and before today.
  defp missed([], _today, _weekdays), do: []

  defp missed(days, today, weekdays) do
    days
    |> List.last()
    |> Date.add(1)
    |> between(Date.add(today, -1))
    |> Enum.filter(&study_day?(&1, weekdays))
  end

  # Study days from the first session to yesterday with no session.
  defp behind([], _today, _weekdays), do: 0

  defp behind([first | _] = days, today, weekdays) do
    logged = MapSet.new(days)

    first
    |> between(Date.add(today, -1))
    |> Enum.count(&(study_day?(&1, weekdays) and not MapSet.member?(logged, &1)))
  end

  defp strip(days, today, weekdays) do
    logged = MapSet.new(days)
    first = List.first(days)

    for date <- between(Date.add(today, -6), today) do
      state =
        cond do
          MapSet.member?(logged, date) -> :done
          date == today -> :today
          not study_day?(date, weekdays) -> :off
          first && Date.compare(date, first) != :lt -> :missed
          true -> :off
        end

      %{date: date, state: state, letter: Enum.at(@letters, Date.day_of_week(date) - 1)}
    end
  end

  defp week_sum(strip, days, weekdays) do
    first = List.first(days)

    planned =
      Enum.count(strip, fn d ->
        first != nil and Date.compare(d.date, first) != :lt and study_day?(d.date, weekdays)
      end)

    {Enum.count(strip, &(&1.state == :done)), planned}
  end

  defp next_session(today, weekdays) do
    today
    |> Date.add(1)
    |> Stream.iterate(&Date.add(&1, 1))
    |> Enum.find(&study_day?(&1, weekdays))
  end

  defp short_date(date), do: Calendar.strftime(date, "%a %-d %b")
  defp day_name(date), do: Calendar.strftime(date, "%A")

  defp day_list([one]), do: day_name(one)

  defp day_list(dates) do
    {init, [last]} = Enum.split(dates, -1)
    Enum.map_join(init, ", ", &day_name/1) <> " and " <> day_name(last)
  end

  defp lede_behind(0), do: "You are on the plan"
  defp lede_behind(n), do: "You are #{count(n, "session")} behind the plan"

  defp caption(rows, behind) do
    case Enum.find(rows, & &1.current?) do
      nil ->
        "Sessions done against planned, per step."

      current ->
        late = if behind == 0, do: "none behind", else: "#{behind} behind"

        "Sessions done against planned, per step. #{current.name}: #{current.done} done of #{current.planned} planned, #{late}."
    end
  end

  defp percent(n, scale), do: "#{Float.round(n * 100 / scale, 2)}%"

  @impl true
  def render(assigns) do
    today = Clock.today()

    assigns =
      assign(assigns,
        today: today,
        strip: strip(assigns.days, today, assigns.current_scope.learner.weekdays)
      )

    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      socket={@socket}
      active={:progress}
      done={[:profile, :gap, :path]}
      ribbon={if(@plan == nil, do: :path, else: if(@finished, do: nil, else: :progress))}
      goal={@goal}
      hero="your progress"
    >
      <.focus_listener />
      <.chapter>
        <h1
          id="progress-heading"
          class="scroll-mt-20 text-(length:--text-page) leading-[1.1] font-heavy tracking-page"
        >
          Progress check
        </h1>
        <p :if={!@plan} id="progress-no-path" class="mt-2.5 max-w-[54ch] text-lead text-ink-2">
          Your first session appears here once you have a path.
        </p>
        <p
          :if={@plan && !@finished}
          id="progress-lede"
          class="mt-2.5 max-w-[54ch] text-lead text-ink-2"
        >
          {lede(assigns)}
        </p>
        <.week_strip
          :if={@plan && !@finished}
          strip={@strip}
          sum={week_sum(@strip, @days, @current_scope.learner.weekdays)}
          milestone={milestone(@rows)}
        />
        <:field>
          <.continue_field
            :if={!@plan}
            title="Next: your learning path"
            meta="Steps and hours come from your gap analysis."
          >
            <.button id="to-path" navigate={~p"/path"} variant="go">
              Open Learning path <.icon name="hero-arrow-right" class="size-3.5" />
            </.button>
          </.continue_field>
          <.continue_field
            :if={@finished}
            id="finished"
            title={"All steps done. Finished #{short_date(@finished.on)}."}
            meta={finished_line(@finished, @plan)}
          />
          <.continue_field
            :if={@session && @session.prompt? && !@more_dismissed?}
            id="done-or-more"
            title="Done, or need more?"
            meta={"You have done the #{@session.planned} sessions planned for #{@session.step.skill_name}."}
          >
            <.button id="done-with-step" type="button" variant="go" phx-click="complete_step">
              <.icon name="hero-check-circle" class="size-4" /> Done with {@session.step.skill_name}
            </.button>
            <.link_button id="need-more" click="need_more">Need more time</.link_button>
            <.link_button :if={@session.logged_today?} id="undo-session" click="undo_session">
              Undo
            </.link_button>
          </.continue_field>
          <.continue_field
            :if={@session && !(@session.prompt? && !@more_dismissed?)}
            title={"Today: #{@session.step.skill_name}, session #{@session.number} of #{@session.planned}"}
          >
            <p id="session-meta" class="-mt-3 basis-full text-small text-on-primary-muted">
              {short_date(@today)} · {@current_scope.learner.minutes_per_day} minutes · step 1 of {length(
                @rows
              )}
            </p>
            <%= cond do %>
              <% @error? -> %>
                <p
                  id="session-error"
                  role="alert"
                  class="flex items-center gap-2 text-base font-medium"
                >
                  <.icon name="hero-exclamation-circle" class="size-4 shrink-0" />
                  <span>Could not save. Nothing changed.</span>
                </p>
                <.button id="retry-session" type="button" variant="go" phx-click="log_session">
                  Try again
                </.button>
              <% @confirm? -> %>
                <p id="confirm-early" class="basis-full text-small text-white">
                  {confirm_text(@session, @rows)}
                </p>
                <.button id="confirm-done" type="button" variant="go" phx-click="complete_step">
                  Mark {@session.step.skill_name} done
                </.button>
                <.link_button id="cancel-early" click="cancel_early">Cancel</.link_button>
              <% @session.logged_today? -> %>
                <span
                  id="session-logged"
                  class="flex flex-wrap items-center gap-x-3 gap-y-1 text-small"
                >
                  <span class="inline-flex items-center gap-2 font-semibold">
                    <.icon name="hero-check-circle" class="size-4" />
                    Logged: {@session.step.skill_name}, session {@session.number} of {@session.planned}
                  </span>
                  <span class="text-on-primary-muted">
                    Next session {short_date(next_session(@today, @current_scope.learner.weekdays))}.
                  </span>
                  <.link_button id="undo-session" click="undo_session">Undo</.link_button>
                </span>
              <% true -> %>
                <p
                  :if={@completed}
                  id="step-completed"
                  class="flex items-center gap-2 text-small text-white"
                >
                  <.icon name="hero-check-circle" class="size-4 shrink-0" />
                  {@completed}
                </p>
                <.button id="done-today" type="button" variant="go" phx-click="log_session">
                  <.icon name="hero-check-circle" class="size-4" /> Done for today
                </.button>
                <.link_button id="done-early" click="ask_early">
                  Done early with {@session.step.skill_name}
                </.link_button>
            <% end %>
          </.continue_field>
        </:field>
      </.chapter>

      <div
        :if={@plan && (since_banner?(assigns) || show_banner?(assigns))}
        class="flex flex-col gap-2"
      >
        <section
          :if={since_banner?(assigns)}
          id="since-banner"
          role="status"
          aria-labelledby="since-title"
          class="grid grid-cols-[auto_minmax(0,1fr)_auto] items-center gap-x-3 rounded-lg border border-line-strong bg-page py-2.5 pr-3 pl-3.5 text-small"
        >
          <.icon name="hero-calendar-days" class="size-4.5 text-ink-2" />
          <div>
            <h2 id="since-title" class="mr-1.5 inline text-base font-semibold">
              Since {day_name(List.last(@days))}.
            </h2>
            <span class="text-ink-2">
              You missed {day_list(@missed)}. Nothing is lost: the finish moved {count(
                length(@missed),
                "study day"
              )}.
            </span>
          </div>
          <.button id="since-ok" type="button" variant="small" phx-click="since_ok">OK</.button>
        </section>
        <.path_banner :if={show_banner?(assigns)} banner={@banner} open?={@banner_open?} />
      </div>

      <.card :if={@plan && @rows != []} id="progress-card" aria-labelledby="progress-title">
        <.card_head id="progress-title" title="Done against planned">
          <.key />
        </.card_head>
        <div class="overflow-x-auto px-5 pb-3">
          <table id="progress-table" class="w-full min-w-160 table-fixed border-collapse text-small">
            <caption class="sr-only">{caption(@rows, @behind)}</caption>
            <colgroup>
              <col style="width: 170px" />
              <col />
              <col style="width: 84px" />
              <col style="width: 84px" />
              <col style="width: 84px" />
            </colgroup>
            <thead>
              <tr class="text-caption font-label text-muted">
                <th scope="col" class={[th(), "text-left"]}>Step</th>
                <th scope="col" class={[th(), "text-left"]}>Sessions, on one scale</th>
                <th scope="col" class={[th(), "text-right"]}>Done</th>
                <th scope="col" class={[th(), "text-right"]}>Planned</th>
                <th scope="col" class={[th(), "text-right"]}>Behind</th>
              </tr>
            </thead>
            <tbody>
              <tr :for={row <- @rows} id={"progress-row-#{row.id}"}>
                <th scope="row" class={[td(), "text-left font-normal"]}>
                  <span class="flex items-center gap-2.5">
                    <span
                      aria-hidden="true"
                      class="grid size-5 shrink-0 place-items-center rounded-full bg-primary-soft text-tick font-heavy text-ink-2"
                    >
                      {row.number}
                    </span>
                    <span class="truncate font-medium text-ink">{row.name}</span>
                  </span>
                </th>
                <td class={[td(), "pr-5"]}>
                  <.track row={row} scale={@scale} behind={if(row.current?, do: @behind, else: 0)} />
                </td>
                <td class={[td(), "text-right font-semibold tabular-nums"]}>{row.done}</td>
                <td class={[td(), "text-right tabular-nums"]}>{row.planned}</td>
                <td class={[td(), "text-right tabular-nums"]}>
                  <%= if row.current? and @behind > 0 do %>
                    {@behind}
                  <% else %>
                    <span aria-hidden="true" class="text-muted">—</span><span class="sr-only">none</span>
                  <% end %>
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </.card>

      <p
        :if={next_row(@rows)}
        id="next-step"
        class="flex flex-wrap items-center gap-x-4 gap-y-1 px-1 text-small text-ink-2"
      >
        <span>
          After {hd(@rows).name}: <b class="font-semibold text-ink">{next_row(@rows).name}</b>{next_dates(
            next_row(@rows)
          )}
        </span>
        <.link
          id="see-path"
          navigate={~p"/path"}
          class="ml-auto text-ink-2 underline decoration-line-strong underline-offset-3 hover:decoration-muted"
        >
          See the whole path
        </.link>
      </p>
    </Layouts.app>
    """
  end

  defp th, do: "h-8.5 border-b border-line-strong px-3"
  defp td, do: "h-12 border-b border-line px-3 align-middle whitespace-nowrap"

  defp since_banner?(%{missed: [_ | _], since_hidden?: false}), do: true
  defp since_banner?(_assigns), do: false

  defp show_banner?(%{banner: %{number: number}, dismissed: dismissed}), do: number != dismissed
  defp show_banner?(_assigns), do: false

  defp next_row([_, next | _]), do: next
  defp next_row(_rows), do: nil

  defp next_dates(%{slot: %{start_date: nil}, planned: planned}),
    do: ", #{count(planned, "session")}."

  defp next_dates(%{slot: slot, planned: planned}),
    do: ", from #{short_date(slot.start_date)}, #{count(planned, "session")}."

  defp milestone([%{current?: true, name: name, slot: %{end_date: %Date{} = on}} | _]),
    do: "#{name} done #{short_date(on)}"

  defp milestone(_rows), do: nil

  defp finished_line(%{steps: nil}, _plan), do: nil

  defp finished_line(finished, _plan) do
    "#{count(finished.steps, "step")}, #{finished.hours} h, from #{Calendar.strftime(finished.from, "%a %-d %b %Y")}."
  end

  defp confirm_text(session, rows) do
    remaining = max(session.planned - session.done, 0)
    name = session.step.skill_name
    level = max(session.step.target_level, session.step.held_level)

    after_step =
      case next_row(rows) do
        nil -> "nothing is left to learn"
        next -> "#{next.name} starts today"
      end

    "Mark #{name} done now? Its #{remaining} remaining sessions drop out and #{after_step}. Your profile gets #{name} at level #{level}."
  end

  defp lede(%{rows: [current | _], session: session, behind: behind, plan: plan} = _assigns)
       when session != nil do
    started =
      if session.done == 0,
        do: "#{current.name} is next.",
        else: "#{current.name} is #{count(session.done, "session")} in."

    "#{started} #{lede_behind(behind)}, and the finish is #{date(plan.finish_date)}."
  end

  defp lede(%{plan: plan}), do: "The finish is #{date(plan.finish_date)}."

  attr :click, :string, required: true
  attr :id, :string, required: true
  slot :inner_block, required: true

  defp link_button(assigns) do
    ~H"""
    <button
      id={@id}
      type="button"
      phx-click={@click}
      class="cursor-pointer text-small text-white underline decoration-white/60 underline-offset-3 hover:decoration-white focus-visible:outline-2 focus-visible:outline-offset-3 focus-visible:outline-white"
    >
      {render_slot(@inner_block)}
    </button>
    """
  end

  attr :strip, :list, required: true
  attr :sum, :any, required: true
  attr :milestone, :string, default: nil

  defp week_strip(assigns) do
    assigns = assign(assigns, :hatch, @hatch)

    ~H"""
    <div class="mt-4 flex flex-wrap items-center gap-x-6 gap-y-3">
      <ol id="week-strip" aria-label="Last week" class="flex gap-1">
        <li
          :for={day <- @strip}
          data-state={day.state}
          class="grid w-7.5 justify-items-center gap-0.5 text-tick text-muted"
        >
          <i
            aria-hidden="true"
            class={[
              "grid size-6.5 place-items-center rounded-full text-tick font-semibold not-italic",
              day.state == :done && "bg-target text-white",
              day.state == :today && "bg-page text-ink shadow-[inset_0_0_0_2px_var(--color-ink)]",
              day.state == :missed &&
                [@hatch, "bg-page text-ink-2 shadow-[inset_0_0_0_1.5px_var(--color-line-graph)]"],
              day.state == :off &&
                "bg-[repeating-linear-gradient(135deg,var(--color-page)_0_3px,var(--color-line)_3px_4px)] font-medium text-muted"
            ]}
          >
            <.icon :if={day.state == :done} name="hero-check-micro" class="size-3" />
            <%= if day.state != :done do %>
              {day.date.day}
            <% end %>
          </i>
          <span aria-hidden="true">{day.letter}</span>
          <span class="sr-only">{Calendar.strftime(day.date, "%-d %b")}: {day.state}</span>
        </li>
      </ol>
      <p :if={elem(@sum, 1) > 0} id="last-week" class="text-small leading-snug text-muted">
        Last week<br /><b class="font-semibold text-ink">{elem(@sum, 0)} of {elem(@sum, 1)}</b>
        sessions
      </p>
      <p :if={@milestone} id="milestone" class="text-small leading-snug text-muted">
        Next milestone<br /><b class="font-semibold text-ink">{@milestone}</b>
      </p>
    </div>
    """
  end

  defp key(assigns) do
    assigns = assign(assigns, :hatch, @hatch)

    ~H"""
    <ul id="progress-key" class="flex flex-wrap items-center gap-x-4 gap-y-1 text-caption text-muted">
      <li class="flex items-center gap-1.5">
        <i class="inline-block h-2.5 w-4 rounded-[3px] bg-primary"></i>Done
      </li>
      <li class="flex items-center gap-1.5">
        <i class="inline-block h-2.5 w-4 rounded-[4px] shadow-[inset_0_0_0_1px_var(--color-line-strong)]">
        </i>Planned
      </li>
      <li class="flex items-center gap-1.5">
        <i class={["inline-block h-2.5 w-4", @hatch]}></i>Missed
      </li>
      <li class="flex items-center gap-1.5">
        <i class="inline-block h-3 w-0.5 rounded-[1px] bg-ink"></i>Planned by today
      </li>
    </ul>
    """
  end

  attr :row, :map, required: true
  attr :scale, :integer, required: true
  attr :behind, :integer, required: true

  defp track(assigns) do
    assigns =
      assign(assigns,
        hatch: @hatch,
        late: min(assigns.behind, max(assigns.row.planned - assigns.row.done, 0))
      )

    ~H"""
    <span aria-hidden="true" class="relative block h-3.5">
      <span
        class="absolute inset-y-0 left-0 rounded-[5px] shadow-[inset_0_0_0_1px_var(--color-line-strong)]"
        style={"width: #{percent(@row.planned, @scale)}"}
      ></span>
      <span
        :if={@row.done > 0}
        class="absolute inset-y-0 left-0 rounded-l-[5px] bg-primary"
        style={"width: #{percent(@row.done, @scale)}"}
      ></span>
      <span
        :if={@late > 0}
        class={["absolute inset-y-0", @hatch]}
        style={"left: #{percent(@row.done, @scale)}; width: #{percent(@late, @scale)}"}
      ></span>
      <span
        :if={@row.current? and @row.done + @late > 0}
        class="absolute -inset-y-1 w-0.5 rounded-[1px] bg-ink"
        style={"left: #{percent(@row.done + @late, @scale)}"}
      ></span>
    </span>
    """
  end
end
