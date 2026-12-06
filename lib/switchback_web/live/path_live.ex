defmodule SwitchbackWeb.PathLive do
  @moduledoc "Learning path: the steps in order with hours, sessions and dates, the finish date and the time budget."
  use SwitchbackWeb, :live_view

  alias Switchback.{Clock, Learners, Paths}
  alias Switchback.Learners.Scope
  alias Switchback.Planning.Layout
  alias SwitchbackWeb.ActionError
  alias SwitchbackWeb.Params

  import SwitchbackWeb.PlanComponents
  import SwitchbackWeb.SessionComponents
  import SwitchbackWeb.ScheduleChart

  @weekday_names ~w(Mon Tue Wed Thu Fri Sat Sun)
  @weekday_full ~w(Monday Tuesday Wednesday Thursday Friday Saturday Sunday)
  @presets [20, 30, 40]
  @minutes_error "Enter 10 to 240 minutes."
  @last_day_message "Keep at least one study day."

  on_mount {SwitchbackWeb.LearnerAuth, :require_scope}
  on_mount SwitchbackWeb.ActionError

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket), do: Paths.subscribe(socket.assigns.current_scope)

    socket =
      socket
      |> assign(
        page_title: "Learning path",
        goal: Learners.get_goal(socket.assigns.current_scope),
        pinned: nil,
        missing_step: nil,
        rule: nil,
        status: nil,
        dismissed: nil,
        banner_open?: false,
        history_open?: false,
        budget_open?: false,
        minutes_error: nil,
        days_message: nil,
        error?: false
      )
      |> assign_budget_form(%{})
      |> load()

    {:ok, socket, layout: false}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    {pinned, missing} = Params.step_from_number(params["step"], socket.assigns.numbers)

    rule = if pinned == socket.assigns.pinned, do: socket.assigns.rule
    {:noreply, assign(socket, pinned: pinned, missing_step: missing, rule: rule)}
  end

  @impl true
  def handle_event("log_session", _params, socket) do
    case Paths.record_session(socket.assigns.current_scope, Clock.today()) do
      {:ok, _log} -> {:noreply, socket |> assign(error?: false) |> load()}
      {:error, _reason} -> {:noreply, assign(socket, error?: true)}
    end
  end

  def handle_event("undo_session", _params, socket) do
    case Paths.undo_session(socket.assigns.current_scope, Clock.today()) do
      :ok ->
        {:noreply, load(socket)}

      {:error, _reason} ->
        {:noreply,
         socket
         |> ActionError.fail("That step has already changed. Nothing changed here.")
         |> load()}
    end
  end

  def handle_event(event, %{"id" => id}, socket) when event in ~w(toggle pin) do
    pinned = socket.assigns.pinned

    with {:ok, id} <- Params.parse_id(id),
         number when is_integer(number) <- socket.assigns.numbers[id] do
      to = if id == pinned, do: ~p"/path", else: ~p"/path?step=#{number}"
      {:noreply, push_patch(socket, to: to)}
    else
      _ -> {:noreply, socket}
    end
  end

  def handle_event("clear_pin", _params, socket),
    do: {:noreply, push_patch(socket, to: ~p"/path")}

  def handle_event("move", %{"id" => id, "dir" => dir}, socket) when dir in ~w(up down) do
    with {:ok, id} <- Params.parse_id(id),
         {:ok, position} <- target_position(socket.assigns.rows, id, dir) do
      {:noreply, request_move(socket, id, position, dir, false)}
    else
      _ -> {:noreply, socket}
    end
  end

  def handle_event(
        "move_anyway",
        _params,
        %{assigns: %{rule: %{kind: :pushback} = rule}} = socket
      ) do
    {:noreply, request_move(socket, rule.id, rule.position, rule.dir, true)}
  end

  def handle_event("move_anyway", _params, socket), do: {:noreply, socket}

  def handle_event(
        "take_route",
        %{"index" => index},
        %{assigns: %{rule: %{kind: :refused, routes: routes}}} = socket
      ) do
    with {index, ""} <- Integer.parse(index),
         true <- index >= 0,
         %{} = route <- Enum.at(routes, index),
         :ok <- Paths.take_route(socket.assigns.current_scope, route) do
      {:noreply, socket |> assign(rule: nil, status: nil) |> load()}
    else
      _ -> {:noreply, ActionError.fail(socket, "Could not do that. Nothing changed.")}
    end
  end

  def handle_event("take_route", _params, socket), do: {:noreply, socket}

  def handle_event("dismiss_rule", _params, %{assigns: %{rule: %{id: id, dir: dir}}} = socket) do
    {:noreply, socket |> assign(rule: nil) |> push_event("sb:focus", %{to: "#move-#{dir}-#{id}"})}
  end

  def handle_event("dismiss_rule", _params, socket), do: {:noreply, socket}

  def handle_event(
        "undo_move",
        _params,
        %{assigns: %{status: %{undo: {order, waivers}}}} = socket
      ) do
    case Learners.set_order(socket.assigns.current_scope, order, waivers) do
      {:ok, _learner} ->
        {:noreply, socket |> assign(status: nil) |> load()}

      {:error, _} ->
        {:noreply, ActionError.fail(socket, "Could not undo that move. Nothing changed.")}
    end
  end

  def handle_event("undo_move", _params, socket), do: {:noreply, socket}

  def handle_event("toggle_banner", _params, socket) do
    {:noreply, assign(socket, banner_open?: !socket.assigns.banner_open?)}
  end

  def handle_event("dismiss_banner", _params, %{assigns: %{banner: %{number: number}}} = socket) do
    {:noreply, assign(socket, dismissed: number, banner_open?: false)}
  end

  def handle_event("dismiss_banner", _params, socket), do: {:noreply, socket}

  def handle_event("toggle_history", _params, socket) do
    {:noreply, assign(socket, history_open?: !socket.assigns.history_open?)}
  end

  def handle_event("restore_version", %{"number" => number}, socket) do
    with {number, ""} <- Integer.parse(number),
         {:ok, _version} <- Paths.restore_version(socket.assigns.current_scope, number) do
      {:noreply, load(socket)}
    else
      {:error, :no_change} ->
        {:noreply, put_flash(socket, :info, "That is already your path. Nothing changed.")}

      _ ->
        {:noreply, ActionError.fail(socket, "Could not restore that version. Nothing changed.")}
    end
  end

  def handle_event("restore_version", _params, socket),
    do: {:noreply, ActionError.fail(socket, "Could not restore that version. Nothing changed.")}

  def handle_event("toggle_budget", _params, socket) do
    {:noreply, assign(socket, budget_open?: !socket.assigns.budget_open?)}
  end

  def handle_event("budget_change", %{"budget" => params}, socket) do
    other = params |> Map.get("other", "") |> String.trim()

    case {Map.get(params, "minutes"), parse_minutes(other)} do
      {"other", _} when other == "" ->
        {:noreply, assign(socket, budget_form: budget_form(params), minutes_error: nil)}

      {"other", {:ok, minutes}} ->
        save_budget(socket, %{minutes_per_day: minutes}, params)

      {"other", :error} ->
        {:noreply,
         assign(socket, budget_form: budget_form(params), minutes_error: @minutes_error)}

      {preset, _} ->
        case parse_minutes(preset) do
          {:ok, minutes} -> save_budget(socket, %{minutes_per_day: minutes}, params)
          :error -> {:noreply, socket}
        end
    end
  end

  def handle_event("toggle_day", %{"day" => day}, socket) do
    days = socket.assigns.current_scope.learner.weekdays

    case Params.parse_id(day) do
      {:ok, day} when day in 1..7 ->
        toggle_day(socket, day, days)

      _ ->
        {:noreply, socket}
    end
  end

  defp toggle_day(socket, day, [day]),
    do: {:noreply, assign(socket, days_message: @last_day_message)}

  defp toggle_day(socket, day, days) do
    weekdays = if day in days, do: List.delete(days, day), else: [day | days]
    save_budget(socket, %{weekdays: weekdays}, nil)
  end

  # A row's neighbour decides the path position, because held steps without hours are not listed.
  defp target_position(rows, id, dir) do
    index = Enum.find_index(rows, &(&1.id == id))
    neighbour = index && Enum.at(rows, if(dir == "up", do: index - 1, else: index + 1))

    if neighbour && (dir == "down" or index > 0),
      do: {:ok, neighbour.step.position},
      else: :error
  end

  defp request_move(socket, id, position, dir, insist?) do
    scope = socket.assigns.current_scope
    learner = Learners.refresh_learner(scope)
    previous = {learner.order_preferences, learner.order_waivers}

    case Paths.reorder(scope, id, position, insist?) do
      {:ok, _plan} ->
        socket = socket |> assign(rule: nil) |> load()
        name = Enum.find_value(socket.assigns.rows, &(&1.id == id && &1.step.skill_name))
        number = Enum.find_value(socket.assigns.rows, &(&1.id == id && &1.number))

        socket
        |> assign(status: %{text: "Moved #{name} to step #{number}.", undo: previous})
        |> push_event("sb:focus", %{to: "#open-#{id}"})

      {:refused, chain, routes} ->
        rule = %{kind: :refused, id: id, dir: dir, chain: chain, routes: routes}
        socket |> assign(rule: rule, status: nil) |> push_event("sb:focus", %{to: "#rule-ok"})

      {:pushback, reason, _alternative} ->
        rule = %{kind: :pushback, id: id, dir: dir, position: position, reason: reason}
        socket |> assign(rule: rule, status: nil) |> push_event("sb:focus", %{to: "#move-anyway"})

      {:error, reason} when reason in [:not_in_path, :unknown_skill, :no_goal] ->
        ActionError.fail(socket, "That step is not in your path.")

      {:error, _} ->
        ActionError.fail(socket, "Could not save that move. Nothing changed.")
    end
  end

  defp parse_minutes(text) when is_binary(text) do
    case Integer.parse(text) do
      {minutes, ""} when minutes in 10..240 -> {:ok, minutes}
      _ -> :error
    end
  end

  defp parse_minutes(_text), do: :error

  defp save_budget(socket, attrs, params) do
    scope = socket.assigns.current_scope

    case Learners.set_time_budget(scope, attrs) do
      {:ok, learner} ->
        {:noreply,
         socket
         |> assign(
           current_scope: Scope.for_learner(learner),
           minutes_error: nil,
           days_message: nil
         )
         |> assign_budget_form(params || %{})
         |> load()}

      {:error, _changeset} ->
        {:noreply, assign(socket, minutes_error: @minutes_error)}
    end
  end

  defp assign_budget_form(socket, params) do
    learner = socket.assigns.current_scope.learner
    minutes = learner.minutes_per_day

    params =
      cond do
        params["minutes"] == "other" -> params
        minutes in @presets -> %{"minutes" => to_string(minutes), "other" => ""}
        true -> %{"minutes" => "other", "other" => to_string(minutes)}
      end

    assign(socket, budget_form: budget_form(params), budget_seed: minutes)
  end

  defp budget_form(params), do: to_form(params, as: :budget)

  @impl true
  def handle_info({:plan_changed, _version}, socket) do
    learner = Learners.refresh_learner(socket.assigns.current_scope)

    {:noreply,
     socket
     |> assign(rule: nil, current_scope: Scope.for_learner(learner))
     |> reseed_budget_form(learner.minutes_per_day)
     |> load()}
  end

  defp reseed_budget_form(%{assigns: %{budget_seed: minutes}} = socket, minutes), do: socket

  defp reseed_budget_form(socket, _minutes),
    do: socket |> assign(minutes_error: nil) |> assign_budget_form(%{})

  defp load(socket) do
    socket = load_plan(socket)
    marks = Layouts.stage_marks(Layouts.stage_facts(socket.assigns.current_scope), :path)
    assign(socket, marks: marks)
  end

  defp load_plan(socket) do
    scope = socket.assigns.current_scope

    result = socket.assigns.goal && Paths.current_with_version(scope)

    case result do
      {:ok, %{plan: plan, version: version, diff: diff}} ->
        route = Paths.route(scope, plan)
        rows = rows(plan, route)

        assign(socket,
          plan: plan,
          rows: rows,
          numbers: Map.new(rows, &{&1.id, &1.number}),
          saved_hours: route.saves,
          nothing?: rows == [],
          alternative: Paths.alternative_budget(scope),
          version: version,
          banner: banner(version, diff, Map.new(rows, &{&1.id, &1.number}), plan),
          history: Paths.history(scope),
          today_info: Paths.today(scope, Clock.today(), plan),
          load_error?: false
        )

      _ ->
        assign(socket,
          load_error?: load_failed?(result),
          plan: nil,
          rows: [],
          numbers: %{},
          saved_hours: 0,
          nothing?: false,
          alternative: nil,
          version: nil,
          banner: nil,
          today_info: nil,
          history: []
        )
    end
  end

  # Steps already at target stay in the plan with no hours; the table lists only what is left to learn.
  defp rows(plan, route) do
    rows = build_rows(plan, route)
    entries = Enum.map(rows, &%{number: &1.number, name: &1.step.skill_name, needs: &1.needs})

    for {row, hint} <- Enum.zip(rows, Layout.move_hints(entries)) do
      Map.merge(row, %{up_hint: hint.up, down_hint: hint.down})
    end
  end

  defp build_rows(plan, route) do
    slots = Paths.path_steps(plan)
    routed = Map.new(route.rows, &{&1.skill.skill_id, &1})

    for {slot, number} <- Enum.with_index(slots, 1) do
      step = slot.step
      routed = Map.fetch!(routed, step.skill_id)

      %{
        id: step.skill_id,
        number: number,
        step: step,
        skill: routed.skill,
        status: routed.status,
        slot: slot,
        estimate: plan.estimates[step.skill_id],
        current?: number == 1,
        last?: number == length(slots),
        needs: routed.needs_first,
        helper: routed.helper
      }
    end
  end

  defp short(date, true), do: Calendar.strftime(date, "%-d %b %Y")
  defp short(date, false), do: Calendar.strftime(date, "%-d %b")

  defp days_label(days) do
    names = Enum.map(days, &Enum.at(@weekday_names, &1 - 1))
    run? = days |> Enum.chunk_every(2, 1, :discard) |> Enum.all?(fn [a, b] -> b == a + 1 end)

    cond do
      length(days) == 7 -> "every day"
      run? and length(days) > 2 -> "#{hd(names)} to #{List.last(names)}"
      true -> Enum.join(names, ", ")
    end
  end

  defp today_session?(%{session: %{prompt?: false}}), do: true
  defp today_session?(_today), do: false

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      socket={@socket}
      active={:path}
      done={@marks.done}
      ribbon={@marks.ribbon}
      goal={@goal}
      hero="your steps"
    >
      <.focus_listener />
      <.load_error :if={@load_error?} />
      <.chapter>
        <h1
          id="path-heading"
          class="scroll-mt-20 text-(length:--text-page) leading-[1.1] font-heavy tracking-page"
        >
          Learning path
        </h1>
        <p :if={!@goal} id="path-no-goal" class="mt-2.5 max-w-[54ch] text-lead text-ink-2">
          No goal yet. Set one to see what you need.
        </p>
        <p :if={@nothing?} id="path-nothing" class="mt-2.5 max-w-[54ch] text-lead text-ink-2">
          Nothing to learn yet: you already meet the goal.
        </p>
        <p :if={@plan && !@nothing?} id="path-lede" class="mt-2.5 max-w-[54ch] text-lead text-ink-2">
          {count(length(@rows), "step")} to the goal. You finish on <b
            id="finish-date"
            class="font-semibold text-ink"
          >{date(@plan.finish_date)}</b>: {count(@plan.weeks, "week")} at {@current_scope.learner.minutes_per_day} minutes a day, {days_label(
            @current_scope.learner.weekdays
          )}.
          <span :if={@saved_hours > 0}>
            What you already know saves <b class="font-semibold text-target-ink">{@saved_hours} h</b>.
          </span>
        </p>
        <:field>
          <.continue_field
            :if={!@goal}
            title="Next: choose a goal"
            meta="A learning path starts from a goal."
          >
            <.button id="to-goal" navigate={~p"/goal"} variant="go">
              Set a goal <.icon name="hero-arrow-right" class="size-3.5" />
            </.button>
          </.continue_field>
          <.continue_field
            :if={@nothing?}
            title="First: raise a target"
            meta="Raise a target or add a skill on Goal to get a path."
          >
            <.button id="to-goal" navigate={~p"/goal"} variant="go">
              Back to Goal <.icon name="hero-arrow-right" class="size-3.5" />
            </.button>
          </.continue_field>
          <.session_field
            :if={today_session?(@today_info)}
            today={@today_info}
            date={Clock.today()}
            minutes={@current_scope.learner.minutes_per_day}
            error?={@error?}
            early?={false}
          />
          <.today_link
            :if={@plan && !@nothing? && !today_session?(@today_info)}
            today={@today_info}
            date={Clock.today()}
            minutes={@current_scope.learner.minutes_per_day}
          />
        </:field>
      </.chapter>

      <.path_banner
        :if={@banner && @banner.number != @dismissed}
        banner={@banner}
        open?={@banner_open?}
      />

      <div id="path-views" class="contents" phx-hook=".ConnectedViews" data-pinned={@pinned}>
        <script :type={Phoenix.LiveView.ColocatedHook} name=".ConnectedViews">
          export default {
            mounted() {
              const step = (e) => e.target.closest?.("[data-step]")
              const set = (key, show) => (e) => {
                const el = step(e)
                if (!el || el.contains(e.relatedTarget)) return
                this[key] = show ? el.dataset.step : null
                this.paint()
              }
              this.el.addEventListener("pointerover", set("hover", true))
              this.el.addEventListener("pointerout", set("hover", false))
              this.el.addEventListener("focusin", set("focus", true))
              this.el.addEventListener("focusout", set("focus", false))
              this.el.addEventListener("keydown", (e) => {
                if (e.key === "Escape" && this.el.dataset.pinned) {
                  this.focus = null
                  return this.pushEvent("clear_pin", {})
                }
                this.roam(e)
              })
              // Server patches strip the attributes painted here, so repaint after each one.
              this.watch = new MutationObserver(() => this.paint())
              this.watch.observe(this.el, {subtree: true, childList: true, attributes: true, attributeFilter: ["data-lit", "data-pinned"]})
              this.paint()
            },
            destroyed() { this.watch.disconnect() },
            paint() {
              const id = this.hover || this.focus || this.el.dataset.pinned || null
              const steps = [...this.el.querySelectorAll("[data-step]")]
              const card = steps.find((el) => el.tagName === "TBODY" && el.dataset.step === id)
              const needs = (card?.dataset.needs || "").split(" ")
              for (const el of steps) {
                const lit = !id ? null : el.dataset.step === id ? "on" : needs.includes(el.dataset.step) ? "need" : "off"
                if (el.getAttribute("data-lit") !== lit) lit ? el.setAttribute("data-lit", lit) : el.removeAttribute("data-lit")
              }
            },
            updated() { this.settle() },
            settle() {
              if (!this.rest) return
              const bars = [...this.el.querySelectorAll(this.rest.q)]
              const next = bars[Math.min(this.rest.at, bars.length - 1)]
              if (next) bars.forEach((bar) => { const t = bar === next ? 0 : -1; if (bar.tabIndex !== t) bar.tabIndex = t })
            },
            roam(e) {
              const sets = ["#schedule-plot button[data-step]", "#steps-table [data-step-button]"]
              const q = sets.find((q) => [...this.el.querySelectorAll(q)].includes(document.activeElement))
              const bars = q ? [...this.el.querySelectorAll(q)] : []
              const at = bars.indexOf(document.activeElement)
              const vertical = bars.length > 0 && bars[0].matches("[data-step-button]")
              const keys = vertical ? {ArrowDown: at + 1, ArrowUp: at - 1} : {ArrowRight: at + 1, ArrowDown: at + 1, ArrowLeft: at - 1, ArrowUp: at - 1}
              const to = {...keys, Home: 0, End: bars.length - 1}[e.key]
              if (at < 0 || to === undefined) return
              e.preventDefault()
              const next = bars[Math.max(0, Math.min(to, bars.length - 1))]
              this.rest = {q, at: bars.indexOf(next)}
              this.settle()
              next.focus()
            }
          }
        </script>
        <.card :if={@plan && !@nothing?} id="schedule-card" aria-labelledby="schedule-title">
          <.card_head id="schedule-title" title="Schedule">
            <:tools>
              <.button
                id="budget-toggle"
                type="button"
                phx-click="toggle_budget"
                aria-expanded={to_string(@budget_open?)}
                aria-controls="budget-drawer"
              >
                {@current_scope.learner.minutes_per_day} min a day · {days_label(
                  @current_scope.learner.weekdays
                )}
                <.icon
                  name="hero-chevron-down-micro"
                  class={["size-3 transition-transform duration-200", @budget_open? && "rotate-180"]}
                />
              </.button>
              <.button
                id="history-toggle"
                type="button"
                phx-click="toggle_history"
                aria-expanded={to_string(@history_open?)}
                aria-controls="history-list"
                aria-label={"Path version #{@version.number}. #{if @history_open?, do: "Close", else: "Open"} history"}
              >
                <b class="font-semibold">v{@version.number}</b> History
              </.button>
            </:tools>
          </.card_head>
          <ol
            :if={@history_open?}
            id="history-list"
            aria-label="Path history"
            class="mx-5 mb-4 rounded-md bg-sunken px-4 py-1.5 text-small"
          >
            <li
              :for={entry <- @history}
              id={"version-#{entry.number}"}
              class="flex flex-wrap items-baseline gap-x-3 py-2"
            >
              <b class="font-semibold">v{entry.number}<span :if={entry.current?}> · current</span></b>
              <span class="min-w-0 flex-1 text-ink-2">{entry.note}</span>
              <.button
                :if={!entry.current?}
                id={"restore-#{entry.number}"}
                type="button"
                variant="small"
                phx-click="restore_version"
                phx-value-number={entry.number}
                aria-label={"Restore version #{entry.number}"}
              >
                Restore
              </.button>
            </li>
          </ol>
          <.budget_drawer
            :if={@budget_open?}
            form={@budget_form}
            learner={@current_scope.learner}
            error={@minutes_error}
            message={@days_message}
            alternative={@alternative}
          />
          <div id="schedule-chart-slot" class="px-5 pb-4.5">
            <.schedule_chart
              rows={@rows}
              today={Clock.today()}
              finish={@plan.finish_date}
              minutes={@current_scope.learner.minutes_per_day}
              weekdays={@current_scope.learner.weekdays}
              ghost={if(@budget_open?, do: @alternative)}
              pinned={@pinned}
            />
          </div>
        </.card>

        <section :if={@plan && !@nothing?} id="steps-section" aria-labelledby="steps-heading">
          <div class="flex flex-wrap items-baseline gap-x-3 px-1 pb-3">
            <h2 id="steps-heading" class="text-title font-semibold tracking-title">
              Steps<span class="ml-1.5 font-normal text-muted">{length(@rows)}</span>
            </h2>
            <p :if={@pinned} id="pin-line" class="text-small text-ink-2">
              Pinned: <b class="font-semibold text-ink">{pinned_name(@rows, @pinned)}</b>
              ·
              <button
                id="clear-pin"
                type="button"
                phx-click="clear_pin"
                class="cursor-pointer underline underline-offset-2 hover:text-ink"
              >Clear</button>
            </p>
          </div>
          <p
            :if={@missing_step}
            id="step-missing"
            role="status"
            class="px-1 pb-2 text-small text-ink-2"
          >
            No step {@missing_step}
          </p>
          <div
            id="steps-status"
            role="status"
            class="mb-2 flex min-h-0 flex-wrap items-center gap-x-3 text-small text-ink-2 empty:hidden"
          >
            <%= if @status do %>
              <span>{@status.text}</span>
              <.button id="undo-move" type="button" variant="small" phx-click="undo_move">Undo</.button>
            <% end %>
          </div>
          <.action_error id="path-action-error" message={@action_error} />
          <div class="relative overflow-x-auto">
            <table id="steps-table" class="w-full min-w-170 table-fixed border-collapse text-small">
              <caption class="sr-only">
                The steps in the order you learn them: level, dates and hours. Open a step for what it needs first, the math and the why.
              </caption>
              <colgroup>
                <col />
                <col style="width: 88px" />
                <col style="width: 176px" />
                <col style="width: 72px" />
                <col style="width: 48px" />
              </colgroup>
              <thead>
                <tr class="text-caption font-label text-muted">
                  <th scope="col" class={[th(), "text-left"]}>Step</th>
                  <th scope="col" class={[th(), "text-left"]}>Level</th>
                  <th scope="col" class={[th(), "text-left"]}>Dates</th>
                  <th scope="col" class={[th(), "text-right"]}>Time</th>
                  <th scope="col" class={th()}><span class="sr-only">Details</span></th>
                </tr>
              </thead>
              <.step_group
                :for={row <- @rows}
                row={row}
                open?={row.id == @pinned}
                tab_stop?={row.id == (@pinned || @rows |> List.first() |> Map.fetch!(:id))}
                rule={@rule}
                numbers={@numbers}
              />
              <tfoot>
                <tr>
                  <th scope="row" colspan="3" class="px-3 pt-3 text-left font-semibold">In all</th>
                  <td id="steps-total" class="px-3 pt-3 text-right font-semibold tabular-nums">
                    <span class="sr-only">In all </span>{@plan.total_hours} h
                  </td>
                  <td></td>
                </tr>
              </tfoot>
            </table>
          </div>
        </section>
      </div>
    </Layouts.app>
    """
  end

  defp pinned_name(rows, id), do: Enum.find_value(rows, &(&1.id == id && &1.step.skill_name))

  defp th, do: "h-8.5 truncate border-b border-line-strong px-3"
  defp td, do: "h-12 border-b border-line px-3 align-middle whitespace-nowrap"

  attr :form, :any, required: true
  attr :learner, :map, required: true
  attr :error, :string, default: nil
  attr :message, :string, default: nil
  attr :alternative, :map, default: nil

  defp budget_drawer(assigns) do
    assigns =
      assign(assigns,
        presets: @presets,
        other?: assigns.form[:minutes].value == "other",
        days: Enum.zip([1..7, @weekday_names, @weekday_full])
      )

    ~H"""
    <div
      id="budget-drawer"
      class="mx-5 mb-4 grid gap-x-8 gap-y-3 rounded-md bg-sunken px-4 py-3.5 min-[900px]:grid-cols-[auto_auto_minmax(0,1fr)] min-[900px]:items-end"
    >
      <.form id="budget-form" for={@form} phx-change="budget_change" phx-submit="budget_change">
        <fieldset class="m-0 min-w-0 border-0 p-0">
          <legend class="mb-1.5 text-caption font-label text-muted">Minutes a day</legend>
          <div class="flex flex-wrap items-end gap-3">
            <div class="inline-flex gap-0.5 rounded-lg border border-line bg-page p-0.75">
              <label :for={minutes <- @presets} class="relative">
                <input
                  type="radio"
                  id={"minutes-#{minutes}"}
                  name={@form[:minutes].name}
                  value={minutes}
                  checked={@form[:minutes].value == to_string(minutes)}
                  class="peer absolute inset-0 m-0 cursor-pointer opacity-0"
                />
                <span class={segment()}>{minutes}<span class="sr-only"> minutes</span></span>
              </label>
              <label class="relative">
                <input
                  type="radio"
                  id="minutes-other"
                  name={@form[:minutes].name}
                  value="other"
                  checked={@other?}
                  class="peer absolute inset-0 m-0 cursor-pointer opacity-0"
                />
                <span class={segment()}>Other</span>
              </label>
            </div>
            <div :if={@other?} class="flex flex-col gap-1">
              <label for="budget-other" class="text-caption font-label text-muted">Minutes</label>
              <input
                id="budget-other"
                type="text"
                inputmode="numeric"
                name={@form[:other].name}
                value={@form[:other].value}
                phx-debounce="400"
                aria-invalid={@error && "true"}
                aria-describedby={@error && "budget-minutes-error"}
                class="block h-9 w-24 rounded-md border border-line-strong bg-page px-3 text-right text-ink tabular-nums hover:border-muted focus:border-ink-2 focus:shadow-input-focus focus:outline-none aria-[invalid=true]:border-2 aria-[invalid=true]:border-danger"
              />
            </div>
          </div>
          <p
            :if={@error}
            id="budget-minutes-error"
            role="alert"
            class="mt-1.5 flex items-start gap-1.5 text-base font-medium text-danger"
          >
            <.icon name="hero-exclamation-circle" class="mt-0.5 size-4 shrink-0" />
            <span>{@error}</span>
          </p>
        </fieldset>
      </.form>
      <div>
        <span id="days-label" class="mb-1.5 block text-caption font-label text-muted">
          Study days
        </span>
        <div
          id="days-toolbar"
          role="toolbar"
          aria-labelledby="days-label"
          phx-hook=".DaysToolbar"
          class="inline-flex gap-0.75 rounded-lg border border-line bg-page p-0.75"
        >
          <script :type={Phoenix.LiveView.ColocatedHook} name=".DaysToolbar">
            export default {
              mounted() {
                this.el.addEventListener("keydown", (event) => {
                  const step = {ArrowRight: 1, ArrowLeft: -1}[event.key]
                  if (!step) return
                  const days = [...this.el.querySelectorAll("button")]
                  const next = days[(days.indexOf(document.activeElement) + step + days.length) % days.length]
                  event.preventDefault()
                  days.forEach((day) => day.tabIndex = day === next ? 0 : -1)
                  next.focus()
                })
              }
            }
          </script>
          <button
            :for={{day, letter, name} <- @days}
            id={"day-#{day}"}
            type="button"
            phx-click="toggle_day"
            phx-value-day={day}
            aria-pressed={to_string(day in @learner.weekdays)}
            aria-label={name}
            tabindex={if(day == (List.first(@learner.weekdays) || 1), do: "0", else: "-1")}
            class={[
              "h-7 w-8 cursor-pointer rounded-sm text-caption transition-colors duration-150 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ink",
              if(day in @learner.weekdays,
                do: "bg-ink font-semibold text-white",
                else: "font-medium text-muted line-through decoration-line-graph hover:text-ink"
              )
            ]}
          >
            {String.first(letter)}
          </button>
        </div>
      </div>
      <p :if={@alternative} id="budget-note" class="self-center text-small text-ink-2">
        At {@alternative.minutes} minutes a day you would finish on <b class="font-semibold text-ink">{date(@alternative.finish)}</b>.
      </p>
      <.link
        id="calendar-export"
        href={~p"/path.ics"}
        class="col-span-full w-fit text-small font-medium text-ink-2 underline underline-offset-2 transition-colors duration-150 hover:text-ink"
      >
        Add the sessions to your calendar (.ics)
      </.link>
      <p
        id="days-message"
        role="status"
        class="col-span-full flex items-center gap-1.5 text-caption text-ink-2 empty:hidden"
      >
        <.icon :if={@message} name="hero-information-circle-micro" class="size-4 shrink-0" />{@message}
      </p>
    </div>
    """
  end

  defp segment do
    "block min-w-13.5 cursor-pointer rounded-sm px-3 py-1 text-center font-medium text-muted transition-colors duration-150 hover:text-ink peer-checked:bg-ink peer-checked:font-semibold peer-checked:text-white peer-focus-visible:outline-2 peer-focus-visible:outline-offset-2 peer-focus-visible:outline-ink"
  end

  attr :row, :map, required: true
  attr :open?, :boolean, required: true
  attr :tab_stop?, :boolean, required: true
  attr :rule, :map, default: nil
  attr :numbers, :map, required: true

  defp step_group(assigns) do
    ~H"""
    <tbody
      id={"step-#{@row.id}"}
      data-current={@row.current?}
      data-step={@row.id}
      data-needs={Enum.map_join(@row.needs, " ", & &1.skill_id)}
    >
      <tr
        phx-click="toggle"
        phx-value-id={@row.id}
        data-open={@open? && ""}
        class={["cursor-pointer", @open? && "bg-page shadow-card"]}
      >
        <th scope="row" class={[td(), "relative text-left font-normal"]}>
          <.ribbon :if={@row.current?} class="absolute top-0 -left-0.5" />
          <span class="flex items-center gap-2.5">
            <span
              aria-hidden="true"
              data-part="badge"
              class={[
                "grid size-5.5 shrink-0 place-items-center rounded-full text-tick font-heavy",
                if(@row.status == :partial,
                  do: "bg-partial text-ink shadow-[inset_0_0_0_1px_var(--color-partial-edge)]",
                  else: "bg-primary text-white"
                )
              ]}
            >
              {@row.number}
            </span>
            <.skill_icon
              icon={@row.skill.icon}
              kind={@row.skill.kind}
              custom={@row.skill.custom?}
              size={16}
            />
            <span data-part="name" class="truncate text-title font-semibold tracking-title text-ink">
              <span class="sr-only">Step {@row.number}: </span>{@row.step.skill_name}
            </span>
            <span
              :if={@row.current?}
              id="today-tag"
              class="shrink-0 rounded-full bg-primary-soft px-2 py-0.5 text-caption font-label text-primary"
            >
              Today<span class="sr-only">, continue here</span>
            </span>
          </span>
        </th>
        <td data-level class={[td(), "text-ink-2 tabular-nums"]}>
          {@row.step.held_level}<span aria-hidden="true"> → </span><span class="sr-only"> to </span>{@row.step.target_level}
        </td>
        <td data-dates class={[td(), "text-ink-2"]}>
          <.dates slot={@row.slot} />
        </td>
        <td data-hours class={[td(), "text-right font-semibold tabular-nums"]}>
          {@row.estimate.total} h
        </td>
        <td class={[td(), "pr-1 pl-2 text-right"]}>
          <.button
            id={"open-#{@row.id}"}
            type="button"
            data-step-button
            tabindex={if @tab_stop?, do: "0", else: "-1"}
            variant="icon"
            phx-click="toggle"
            phx-value-id={@row.id}
            aria-expanded={to_string(@open?)}
            aria-controls={"step-detail-#{@row.id}"}
            aria-label={"#{if @open?, do: "Close", else: "Open"} #{@row.step.skill_name}"}
          >
            <.icon
              name="hero-chevron-down-micro"
              class={["size-4 transition-transform duration-200", @open? && "rotate-180"]}
            />
          </.button>
        </td>
      </tr>
      <tr :if={@open?} id={"step-detail-#{@row.id}"} class="bg-page shadow-card">
        <td colspan="5" class="px-3 pt-1 pb-4 pl-11">
          <.detail row={@row} rule={@rule} numbers={@numbers} />
        </td>
      </tr>
    </tbody>
    """
  end

  attr :slot, :any, required: true

  defp dates(%{slot: %{start_date: nil}} = assigns) do
    ~H|<span aria-hidden="true" class="text-muted">—</span><span class="sr-only">No time</span>|
  end

  defp dates(assigns) do
    assigns =
      assign(assigns,
        today?: assigns.slot.start_date == Clock.today(),
        years?: assigns.slot.start_date.year != assigns.slot.end_date.year
      )

    ~H"""
    <span class="tabular-nums">
      <b :if={@today?} class="font-semibold text-primary">Today</b>
      <span :if={!@today?}>{short(@slot.start_date, @years?)}</span>
      <span aria-hidden="true" class="px-1 text-muted">→</span><span class="sr-only"> to </span>
      {short(@slot.end_date, @years?)}
    </span>
    """
  end

  attr :row, :map, required: true
  attr :rule, :map, default: nil
  attr :numbers, :map, required: true

  defp detail(assigns) do
    ~H"""
    <div class="grid gap-3">
      <dl class="grid grid-cols-[auto_1fr] gap-x-6 gap-y-1.5 text-small">
        <dt class="text-caption font-label text-muted">Needs first</dt>
        <dd id={"needs-first-#{@row.id}"} class="flex flex-wrap gap-x-4 text-ink-2">
          <span :if={@row.needs == []}>Nothing</span>
          <span :for={dep <- @row.needs} class="inline-flex items-center gap-1.5">
            <span
              aria-hidden="true"
              class="grid size-4.5 place-items-center rounded-full bg-primary text-tick font-heavy text-white"
            >
              {dep.number}
            </span>
            <span class="sr-only">Step {dep.number}, </span>{dep.name}
          </span>
        </dd>
        <dt class="text-caption font-label text-muted">Helped by</dt>
        <dd id={"helped-by-#{@row.id}"} class="text-ink-2">
          <%= if @row.helper do %>
            {@row.helper.name}
            <b class="font-semibold text-ink"><span class="sr-only">level </span>{@row.helper.level}</b>
            · {@row.helper.percent}% of the step skipped
          <% else %>
            Nothing you know
          <% end %>
        </dd>
      </dl>
      <p class="text-small text-muted">{@row.estimate.reason}</p>
      <p class="max-w-[62ch] text-small leading-relaxed text-ink-2">{@row.step.reason}</p>
      <div class="flex flex-wrap gap-2">
        <.button
          id={"move-up-#{@row.id}"}
          type="button"
          phx-click="move"
          phx-value-id={@row.id}
          phx-value-dir="up"
          disabled={@row.number == 1}
          title={@row.up_hint && "Needs #{@row.up_hint} first"}
        >
          <.icon name="hero-arrow-up-micro" class="size-3.5" /> Move up
          <span :if={@row.up_hint} id={"up-hint-#{@row.id}"} class="font-normal text-muted">
            · Needs {@row.up_hint} first
          </span>
        </.button>
        <.button
          id={"move-down-#{@row.id}"}
          type="button"
          phx-click="move"
          phx-value-id={@row.id}
          phx-value-dir="down"
          disabled={@row.last?}
          title={@row.down_hint && "#{@row.down_hint} needs #{@row.step.skill_name} first"}
        >
          <.icon name="hero-arrow-down-micro" class="size-3.5" /> Move down
          <span :if={@row.down_hint} id={"down-hint-#{@row.id}"} class="font-normal text-muted">
            · {@row.down_hint} needs it first
          </span>
        </.button>
      </div>
      <.rule_check :if={@rule && @rule.id == @row.id} rule={@rule} row={@row} numbers={@numbers} />
    </div>
    """
  end

  attr :rule, :map, required: true
  attr :row, :map, required: true
  attr :numbers, :map, required: true

  defp rule_check(assigns) do
    ~H"""
    <div
      id="rule-check"
      phx-window-keydown="dismiss_rule"
      phx-key="Escape"
      class="max-w-[62ch] rounded-md border border-coach-line bg-coach px-3.5 py-3 text-small"
    >
      <h4 class="text-caption font-label text-muted">Same rule as the AI coach</h4>
      <p id="rule-text" class="mt-1 text-ink">{rule_text(@rule, @row)}</p>
      <p :if={@rule.kind == :refused} id="rule-chain" class="mt-2 flex flex-wrap items-center gap-2">
        <span class="text-caption font-label text-muted">Chain</span>
        <span
          :for={{link, index} <- Enum.with_index(@rule.chain)}
          class="inline-flex items-center gap-2"
        >
          <span :if={index > 0} class="text-muted">needs</span>
          <span class="inline-flex items-center gap-1.5 font-semibold text-ink">
            <span
              :if={@numbers[link.skill_id]}
              aria-hidden="true"
              class="grid size-4.5 place-items-center rounded-full bg-page text-tick font-heavy"
            >
              {@numbers[link.skill_id]}
            </span>
            {link.name}
          </span>
        </span>
      </p>
      <div class="mt-3 flex flex-wrap gap-2">
        <.button
          :for={{route, index} <- Enum.with_index(Map.get(@rule, :routes, []))}
          id={"route-#{index}"}
          type="button"
          variant="small"
          phx-click="take_route"
          phx-value-index={index}
        >
          {Paths.route_label(route)}
        </.button>
        <.button
          :if={@rule.kind == :refused}
          id="rule-ok"
          type="button"
          variant="small"
          phx-click="dismiss_rule"
        >
          OK
        </.button>
        <.button
          :if={@rule.kind == :pushback}
          id="move-anyway"
          type="button"
          variant="small"
          phx-click="move_anyway"
        >
          Move anyway
        </.button>
        <.button
          :if={@rule.kind == :pushback}
          id="keep-order"
          type="button"
          variant="quiet"
          phx-click="dismiss_rule"
        >
          Keep the order
        </.button>
      </div>
    </div>
    """
  end

  defp rule_text(%{kind: :pushback, reason: reason}, _row), do: "#{reason}. Move it anyway?"

  defp rule_text(%{kind: :refused, chain: chain}, row),
    do: Paths.refusal_text(chain, row.id)
end
