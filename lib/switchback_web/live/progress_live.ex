defmodule SwitchbackWeb.ProgressLive do
  @moduledoc "Progress check: today's session, done against planned, and what comes next."
  use SwitchbackWeb, :live_view

  import SwitchbackWeb.Charts, only: [progress_chart: 1, progress_key: 1]
  import SwitchbackWeb.PlanComponents
  import SwitchbackWeb.SessionComponents

  alias Switchback.{Clock, Learners, Paths}
  alias SwitchbackWeb.{ActionError, Format, PageContext, Params, ProgressView}

  @stale "That step has already changed. Nothing changed here."

  on_mount {SwitchbackWeb.LearnerAuth, :require_scope}
  on_mount SwitchbackWeb.ActionError

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket), do: Paths.subscribe(socket.assigns.current_scope)

    socket =
      socket
      |> assign(
        page_title: "Progress check",
        dismissed: nil,
        banner_open?: false,
        since_hidden?: false,
        more_dismissed?: false,
        confirm?: false,
        early_finish: nil,
        error?: false,
        completed: nil,
        undo_step: nil,
        pinned: nil,
        missing_step: nil
      )
      |> load()

    {:ok, socket}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    numbers = Map.new(socket.assigns.rows, &{&1.id, &1.number})
    {pinned, missing} = Params.step_from_number(params["step"], numbers)
    {:noreply, assign(socket, pinned: pinned, missing_step: missing)}
  end

  @impl true
  def handle_event("pin", %{"id" => id}, socket) do
    numbers = Map.new(socket.assigns.rows, &{&1.id, &1.number})

    case Params.pin_target(id, numbers, socket.assigns.pinned) do
      {:ok, nil} -> {:noreply, push_patch(socket, to: ~p"/progress")}
      {:ok, step} -> {:noreply, push_patch(socket, to: ~p"/progress?step=#{step}")}
      :error -> {:noreply, socket}
    end
  end

  def handle_event("log_session", _params, socket) do
    scope = socket.assigns.current_scope

    case Paths.record_session(scope, Clock.today()) do
      {:ok, _log} ->
        {:noreply, socket |> assign(error?: false, completed: nil, undo_step: nil) |> load()}

      {:error, _reason} ->
        {:noreply, assign(socket, error?: true)}
    end
  end

  def handle_event("undo_session", _params, socket) do
    case Paths.undo_session(socket.assigns.current_scope, Clock.today()) do
      :ok -> {:noreply, load(socket)}
      {:error, _reason} -> {:noreply, socket |> ActionError.fail(@stale) |> load()}
    end
  end

  def handle_event("need_more", _params, socket),
    do: {:noreply, assign(socket, more_dismissed?: true)}

  def handle_event("ask_early", _params, %{assigns: %{session: %{step: step}}} = socket) do
    case Paths.preview_completion(socket.assigns.current_scope, step.skill_id) do
      {:ok, after_done} ->
        finish = {socket.assigns.plan.finish_date, after_done.finish_date}

        {:noreply,
         socket
         |> assign(confirm?: true, early_finish: finish)
         |> push_event("sb:focus", %{to: "#confirm-early-title"})}

      {:error, :not_a_step} ->
        {:noreply, socket |> assign(confirm?: false) |> ActionError.fail(@stale) |> load()}

      {:error, :no_goal} ->
        {:noreply, socket |> assign(confirm?: false) |> load()}
    end
  end

  def handle_event("ask_early", _params, socket), do: {:noreply, socket}

  def handle_event("cancel_early", _params, socket),
    do:
      {:noreply,
       socket |> assign(confirm?: false) |> push_event("sb:focus", %{to: "#done-early"})}

  def handle_event(
        "complete_step",
        _params,
        %{assigns: %{session: %{step: step} = session}} = socket
      ) do
    scope = socket.assigns.current_scope

    before =
      case Learners.fetch_profile_skill(scope, step.skill_id) do
        {:ok, row} -> row
        {:error, :not_found} -> nil
      end

    case Paths.complete_step(scope, step.skill_id) do
      {:ok, _skill} ->
        socket =
          socket |> assign(confirm?: false, more_dismissed?: false, error?: false) |> load()

        completed =
          ProgressView.completed_text(
            step.skill_name,
            session.level_after,
            socket.assigns.rows,
            socket.assigns.plan,
            socket.assigns.today
          )

        {:noreply,
         socket
         |> assign(completed: completed, undo_step: {step.skill_id, before})
         |> push_event("sb:focus", %{to: "#undo-complete"})}

      {:error, _reason} ->
        {:noreply, assign(socket, error?: true, confirm?: false)}
    end
  end

  def handle_event("complete_step", _params, socket),
    do: {:noreply, socket |> ActionError.fail(@stale) |> load()}

  def handle_event(
        "undo_complete",
        _params,
        %{assigns: %{undo_step: {skill_id, before}}} = socket
      ) do
    scope = socket.assigns.current_scope

    result =
      if before,
        do: Learners.revert_profile_skill(scope, before),
        else: Learners.remove_profile_skill(scope, skill_id)

    case result do
      {:ok, _row} ->
        {:noreply, socket |> assign(completed: nil, undo_step: nil) |> load()}

      {:error, _reason} ->
        {:noreply, socket |> ActionError.fail("Could not undo that. Nothing changed.") |> load()}
    end
  end

  def handle_event("undo_complete", _params, socket), do: {:noreply, socket}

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
    socket = PageContext.assign(socket, :progress)
    scope = socket.assigns.current_scope
    goal = Learners.get_goal(scope)
    result = goal && Paths.load(scope, socket.assigns.today)

    view =
      case result do
        {:ok, snapshot} ->
          layout = Paths.route(scope, snapshot.plan)

          ProgressView.build(
            snapshot,
            socket.assigns.today,
            scope.learner.minutes_per_day,
            layout
          )

        _ ->
          ProgressView.empty()
      end

    assign(socket, Map.merge(view, %{goal: goal, load_error?: failed?(result)}))
  end

  defp failed?({:error, :no_steps}), do: false
  defp failed?(result), do: load_failed?(result)

  defp day_name(date), do: Calendar.strftime(date, "%A")

  defp day_list([one]), do: day_name(one)

  defp day_list(dates) do
    {init, [last]} = Enum.split(dates, -1)
    Enum.map_join(init, ", ", &day_name/1) <> " and " <> day_name(last)
  end

  @impl true
  def render(assigns) do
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
          class="mt-2.5 max-w-[66ch] text-lead text-ink-2"
        >
          Your first session appears here once you have a path.
        </p>
        <p
          :if={@plan && !@finished}
          id="progress-lede"
          class="mt-2.5 max-w-[66ch] text-lead text-ink-2"
        >
          {@lede}
        </p>
        <.week_strip
          :if={@plan && !@finished}
          strip={@strip}
          label={@week_label}
          sum={@week_sum}
          sum_label={@sum_label}
          milestone={@milestone}
          key={@key}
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
            title={ProgressView.finished_title(@finished, @today)}
            meta={ProgressView.finished_line(@finished, @today)}
          />
          <.continue_field
            :if={@session && @session.prompt? && !@more_dismissed?}
            id="done-or-more"
            title="Done, or need more?"
            meta={"You have done the #{@session.planned} sessions planned for #{@session.step.skill_name}."}
          >
            <.link_button id="need-more" click="need_more">Need more time</.link_button>
            <.link_button :if={@session.logged_today?} id="undo-session" click="undo_session">
              Undo
            </.link_button>
            <.button
              id="done-with-step"
              type="button"
              variant="go"
              phx-click="complete_step"
              phx-disable-with="Saving…"
            >
              <.icon name="hero-check-circle" class="size-4" /> Done with {@session.step.skill_name}
            </.button>
          </.continue_field>
          <.session_field
            :if={@session && !(@session.prompt? && !@more_dismissed?)}
            today={@today_info}
            date={@today}
            error?={@error?}
            confirm?={@confirm? && @early_finish != nil}
            completed={@completed}
            undo_complete?={@undo_step != nil}
            note={if(@session.logged_today?, do: logged_note(@session, @plan, @today))}
          />
        </:field>
      </.chapter>

      <.action_error id="progress-action-error" message={@action_error} />

      <div
        :if={
          @plan &&
            (ProgressView.since_banner?(@since, @since_hidden?) ||
               ProgressView.show_banner?(@banner, @dismissed))
        }
        class="flex flex-col gap-2"
      >
        <section
          :if={ProgressView.since_banner?(@since, @since_hidden?)}
          id="since-banner"
          role="status"
          aria-labelledby="since-title"
          class="grid grid-cols-[auto_minmax(0,1fr)_auto] items-center gap-x-3 rounded-lg border border-line-strong bg-page py-2.5 pr-3 pl-3.5 text-small"
        >
          <.icon name="hero-calendar-days" class="size-4.5 text-ink-2" />
          <div>
            <h2 id="since-title" class="mr-1.5 inline text-base font-semibold">
              Since {Format.weekday_date(@since.since, @today)}.
            </h2>
            <span class="text-ink-2">
              You missed {day_list(@since.missed)}. Nothing is lost: the finish moved {Format.plural(
                @since.moved,
                "study day"
              )}.
            </span>
          </div>
          <.button id="since-ok" type="button" variant="small" phx-click="since_ok">OK</.button>
        </section>
        <.path_banner
          :if={ProgressView.show_banner?(@banner, @dismissed)}
          banner={@banner}
          open?={@banner_open?}
        />
      </div>

      <p :if={@missing_step} id="step-missing" role="status" class="px-1 text-small text-ink-2">
        No step {@missing_step}
      </p>

      <.session_card
        :if={@card}
        card={@card}
        next={@next_line}
        todo={todo_skill(@session, @today_info, @more_dismissed?, @error?)}
        confirm={
          if(@confirm? && @early_finish,
            do: ProgressView.confirm_facts(@session, @rows, @early_finish, @today)
          )
        }
      />

      <.card :if={@chart?} id="progress-card" aria-labelledby="progress-title">
        <.card_head id="progress-title" title="Done against planned">
          <.progress_key interchange={Enum.any?(@rows, & &1.interchange?)} />
        </.card_head>
        <.progress_chart rows={@rows} scale={@scale} pinned={@pinned} />
      </.card>
    </Layouts.app>
    """
  end

  # The card's actions show when the session field offers Done for today or holds it for the open question.
  defp todo_skill(%{logged_today?: false} = session, today, more_dismissed?, error?) do
    if (!session.prompt? or more_dismissed?) and !today.day_off? and !error?,
      do: session.step.skill_name
  end

  defp todo_skill(_session, _today, _more_dismissed?, _error?), do: nil

  defp logged_note(session, plan, today) do
    "#{Format.plural(session.remaining, "session")} of #{session.step.skill_name} left. " <>
      "The finish stays #{Format.weekday_date(plan.finish_date, today)}."
  end
end
