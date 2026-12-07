defmodule SwitchbackWeb.PathLive do
  @moduledoc "Learning path: the steps in order with hours, sessions and dates, the finish date and the time budget."
  use SwitchbackWeb, :live_view

  alias Switchback.{Clock, Learners, Paths}
  alias Switchback.Learners.Scope
  alias Switchback.Planning.Layout
  alias SwitchbackWeb.ActionError
  alias SwitchbackWeb.Params
  alias SwitchbackWeb.PathBudget

  import SwitchbackWeb.PathComponents,
    only: [path_chapter: 1, path_views: 1, schedule_card: 1, steps_section: 1]

  import SwitchbackWeb.PlanComponents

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
    case PathBudget.change(params) do
      {:preview, form, error} ->
        {:noreply, assign(socket, budget_form: form, minutes_error: error)}

      {:save, attrs} ->
        save_budget(socket, attrs, params)

      :ignore ->
        {:noreply, socket}
    end
  end

  def handle_event("toggle_day", %{"day" => day}, socket) do
    days = socket.assigns.current_scope.learner.weekdays

    case Params.parse_id(day) do
      {:ok, day} when day in 1..7 ->
        case PathBudget.toggle_day(day, days) do
          {:message, message} -> {:noreply, assign(socket, days_message: message)}
          {:save, attrs} -> save_budget(socket, attrs, nil)
        end

      _ ->
        {:noreply, socket}
    end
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
        {:noreply, assign(socket, minutes_error: PathBudget.minutes_error())}
    end
  end

  defp assign_budget_form(socket, params) do
    minutes = socket.assigns.current_scope.learner.minutes_per_day
    assign(socket, budget_form: PathBudget.seed_form(minutes, params), budget_seed: minutes)
  end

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
    today = Clock.today()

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
          today: today,
          today_info: Paths.today(scope, today, plan),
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
          today: today,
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
        helper: routed.helper,
        saves: routed.saves
      }
    end
  end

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
      <.path_chapter
        goal={@goal}
        plan={@plan}
        rows={@rows}
        nothing?={@nothing?}
        saved_hours={@saved_hours}
        today={@today}
        today_info={@today_info}
        error?={@error?}
        current_scope={@current_scope}
      />

      <.path_banner
        :if={@banner && @banner.number != @dismissed}
        banner={@banner}
        open?={@banner_open?}
      />

      <.path_views pinned={@pinned}>
        <.schedule_card
          :if={@plan && !@nothing?}
          plan={@plan}
          rows={@rows}
          version={@version}
          history={@history}
          history_open?={@history_open?}
          budget_open?={@budget_open?}
          budget_form={@budget_form}
          minutes_error={@minutes_error}
          days_message={@days_message}
          alternative={@alternative}
          pinned={@pinned}
          today={@today}
          current_scope={@current_scope}
        />
        <.steps_section
          :if={@plan && !@nothing?}
          plan={@plan}
          rows={@rows}
          pinned={@pinned}
          missing_step={@missing_step}
          status={@status}
          action_error={@action_error}
          rule={@rule}
          numbers={@numbers}
          today={@today}
        />
      </.path_views>
    </Layouts.app>
    """
  end
end
