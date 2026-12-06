defmodule SwitchbackWeb.ProgressLive do
  @moduledoc "Progress check: today's session, done against planned, and what comes next."
  use SwitchbackWeb, :live_view

  import SwitchbackWeb.Charts, only: [progress_chart: 1, progress_key: 1]
  import SwitchbackWeb.PlanComponents

  alias Switchback.{Clock, Learners, Paths}

  @hatch "bg-[repeating-linear-gradient(135deg,transparent_0_3px,oklch(0.36_0.147_340/0.35)_3px_4px)]"

  @stale "That step has already changed. Nothing changed here."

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
    case Paths.undo_session(socket.assigns.current_scope, Clock.today()) do
      :ok -> {:noreply, load(socket)}
      {:error, _reason} -> {:noreply, socket |> put_flash(:error, @stale) |> load()}
    end
  end

  def handle_event("need_more", _params, socket),
    do: {:noreply, assign(socket, more_dismissed?: true)}

  def handle_event("ask_early", _params, socket), do: {:noreply, assign(socket, confirm?: true)}

  def handle_event("cancel_early", _params, socket),
    do: {:noreply, assign(socket, confirm?: false)}

  def handle_event(
        "complete_step",
        _params,
        %{assigns: %{session: %{step: step} = session}} = socket
      ) do
    case Paths.complete_step(socket.assigns.current_scope, step.skill_id) do
      {:ok, _skill} ->
        completed =
          "#{step.skill_name} is now level #{session.level_after} in your Skill profile."

        {:noreply,
         socket
         |> assign(completed: completed, confirm?: false, more_dismissed?: false, error?: false)
         |> load()}

      {:error, _reason} ->
        {:noreply, assign(socket, error?: true, confirm?: false)}
    end
  end

  def handle_event("complete_step", _params, socket),
    do: {:noreply, socket |> put_flash(:error, @stale) |> load()}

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
    socket = load_plan(socket)
    marks = Layouts.stage_marks(Layouts.stage_facts(socket.assigns.current_scope), :progress)
    assign(socket, marks: marks)
  end

  defp load_plan(socket) do
    scope = socket.assigns.current_scope
    goal = Learners.get_goal(scope)

    result = goal && Paths.current_with_version(scope)

    case result do
      {:ok, %{plan: plan, version: version, diff: diff}} when plan.steps != [] ->
        load_plan(assign(socket, goal: goal, load_error?: false), scope, plan, version, diff)

      _ ->
        assign(socket,
          load_error?: load_failed?(result),
          goal: goal,
          plan: nil,
          rows: [],
          session: nil,
          banner: nil,
          days: [],
          since: nil,
          behind: 0,
          scale: 1,
          strip: [],
          week_sum: {0, 0},
          next_session: nil,
          finished: nil
        )
    end
  end

  defp load_plan(socket, scope, plan, version, diff) do
    today = Clock.today()
    progress = Paths.progress(scope, today, plan)

    assign(socket,
      plan: plan,
      rows: progress.rows,
      session: progress.session,
      banner: banner(version, diff, Map.new(progress.rows, &{&1.id, &1.number}), plan),
      days: progress.days,
      strip: progress.strip,
      week_sum: progress.week_sum,
      next_session: progress.next_session,
      since: Paths.since_last_visit(scope, today),
      behind: progress.behind,
      finished: progress.finished,
      scale: progress.scale
    )
  end

  defp current_number(rows), do: Enum.find_value(rows, 1, &(&1.current? && &1.number))

  defp short_date(date), do: Calendar.strftime(date, "%a %-d %b")
  defp day_name(date), do: Calendar.strftime(date, "%A")

  defp day_list([one]), do: day_name(one)

  defp day_list(dates) do
    {init, [last]} = Enum.split(dates, -1)
    Enum.map_join(init, ", ", &day_name/1) <> " and " <> day_name(last)
  end

  defp lede_behind(0), do: "You are on the plan"
  defp lede_behind(n), do: "You are #{count(n, "session")} behind the plan"

  @impl true
  def render(assigns) do
    assigns = assign(assigns, today: Clock.today())

    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      socket={@socket}
      active={:progress}
      done={@marks.done}
      ribbon={if(@plan == nil, do: :path, else: if(@finished, do: nil, else: @marks.ribbon))}
      goal={@goal}
      hero="your progress"
    >
      <.focus_listener />
      <.load_error :if={@load_error?} />
      <.chapter>
        <h1
          id="progress-heading"
          class="scroll-mt-20 text-(length:--text-page) leading-[1.1] font-heavy tracking-page"
        >
          Progress check
        </h1>
        <p
          :if={!@plan && !@load_error?}
          id="progress-no-path"
          class="mt-2.5 max-w-[54ch] text-lead text-ink-2"
        >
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
          sum={@week_sum}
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
              {short_date(@today)} · {@current_scope.learner.minutes_per_day} minutes · step {current_number(
                @rows
              )} of {length(@rows)}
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
                <.button
                  id="retry-session"
                  type="button"
                  variant="go"
                  phx-click="log_session"
                  phx-disable-with="Saving…"
                >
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
                    Next session {short_date(@next_session)}.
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
                <.button
                  id="done-today"
                  type="button"
                  variant="go"
                  phx-click="log_session"
                  phx-disable-with="Saving…"
                >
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
              Since {day_name(@since.since)}.
            </h2>
            <span class="text-ink-2">
              You missed {day_list(@since.missed)}. Nothing is lost: the finish moved {count(
                @since.moved,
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
          <.progress_key />
        </.card_head>
        <.progress_chart rows={@rows} scale={@scale} behind={@behind} />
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

  defp since_banner?(%{since: %{missed: [_ | _]}, since_hidden?: false}), do: true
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
    remaining = session.remaining
    name = session.step.skill_name
    level = session.level_after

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
      <ol id="week-strip" aria-label="Last 7 days" class="flex gap-1">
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
              day.state == :off && "font-medium text-muted"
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
        Last 7 days<br /><b class="font-semibold text-ink">{elem(@sum, 0)} of {elem(@sum, 1)}</b>
        sessions
      </p>
      <p :if={@milestone} id="milestone" class="text-small leading-snug text-muted">
        Next milestone<br /><b class="font-semibold text-ink">{@milestone}</b>
      </p>
      <ul
        id="week-key"
        class="flex basis-full flex-wrap items-center gap-x-4 gap-y-1 text-caption text-muted"
      >
        <li class="flex items-center gap-1.5">
          <i class="inline-block size-2.5 rounded-full bg-target"></i>Session done
        </li>
        <li class="flex items-center gap-1.5">
          <i class={[
            "inline-block size-2.5 rounded-full shadow-[inset_0_0_0_1px_var(--color-line-graph)]",
            @hatch
          ]}>
          </i>Missed
        </li>
      </ul>
    </div>
    """
  end
end
