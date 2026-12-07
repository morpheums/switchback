defmodule SwitchbackWeb.GoalLive do
  @moduledoc "Goal: the goal skills are the hero; templates and the manual form fold into Change goal (UX-52, UX-11, UX-31)."
  use SwitchbackWeb, :live_view

  alias Switchback.Learners
  alias Switchback.Paths
  alias Switchback.Skills
  alias Switchback.Tiers
  alias SwitchbackWeb.ActionError
  alias SwitchbackWeb.Params
  alias SwitchbackWeb.Undo

  import SwitchbackWeb.GoalComponents
  import SwitchbackWeb.SessionComponents, only: [today_for: 2]

  @kinds %{"role" => :role, "project" => :project, "stack" => :stack}
  @default_level 3
  @unavailable "That skill is not available."

  on_mount {SwitchbackWeb.LearnerAuth, :require_scope}
  on_mount SwitchbackWeb.ActionError

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket), do: Paths.subscribe(socket.assigns.current_scope)

    templates = Skills.list_templates()

    socket =
      socket
      |> stream_configure(:goal_skills, dom_id: &"goal-skill-#{&1.skill_id}")
      |> stream_configure(:results, dom_id: &"search-result-#{&1.id}")
      |> stream(:results, [])
      |> assign(
        page_title: "Goal",
        roles: Enum.filter(templates, &(&1.kind == :role)),
        stacks: Enum.filter(templates, &(&1.kind == :stack)),
        manual_form: manual_form(%{}, []),
        add_form: add_form(""),
        results?: false,
        searched?: false,
        row_errors: %{},
        toast: nil,
        pending: nil,
        role: nil,
        role_stacks: [],
        order: []
      )
      |> load()

    {:ok, socket, layout: false}
  end

  @impl true
  def handle_event("pick_template", %{"slug" => slug}, socket) do
    case Enum.find(socket.assigns.roles ++ socket.assigns.stacks, &(&1.slug == slug)) do
      nil ->
        {:noreply, ActionError.fail(socket, "That template could not be used.")}

      %{kind: :role} = role ->
        [recommended | _] = stacks = Skills.role_stacks(role.slug)

        {:noreply,
         socket
         |> assign(role: role, role_stacks: stacks, pending: nil)
         |> push_event("sb:focus", %{to: "#stack-choice-#{recommended.slug}"})}

      template ->
        choose(assign(socket, role: nil), template)
    end
  end

  def handle_event("pick_stack", %{"slug" => slug}, %{assigns: %{role: %{} = role}} = socket) do
    template = if slug == "any", do: role, else: Skills.get_template(role.slug, slug)

    if template,
      do: choose(assign(socket, role: nil), template),
      else: {:noreply, ActionError.fail(socket, "That stack could not be used.")}
  end

  def handle_event("pick_stack", _params, socket), do: {:noreply, socket}

  def handle_event("confirm_template", _params, %{assigns: %{pending: %{} = template}} = socket),
    do: use_template(socket, template)

  def handle_event("confirm_template", _params, socket), do: {:noreply, socket}

  def handle_event("cancel_template", _params, socket),
    do: {:noreply, assign(socket, pending: nil, role: nil)}

  def handle_event("set_manual", %{"manual" => params}, socket) do
    title = params |> Map.get("title", "") |> String.trim()
    stack = params |> Map.get("target_stack", "") |> String.trim()

    attrs = %{kind: Map.get(@kinds, params["kind"], :project), title: title, skills: []}
    attrs = if stack == "", do: attrs, else: Map.put(attrs, :target_stack, stack)

    if title == "" do
      errors = [title: {"Give the goal a title", []}]

      {:noreply,
       socket
       |> assign(manual_form: manual_form(params, errors))
       |> push_event("sb:focus", %{to: "#manual-title"})}
    else
      case Learners.set_goal(socket.assigns.current_scope, attrs) do
        {:ok, _goal} ->
          {:noreply, socket |> assign(manual_form: manual_form(%{}, [])) |> load()}

        {:error, _} ->
          errors = [title: {"That goal could not be saved", []}]
          {:noreply, assign(socket, manual_form: manual_form(params, errors))}
      end
    end
  end

  def handle_event("search", %{"add" => %{"q" => q}}, socket) do
    results = search(socket, q)

    {:noreply,
     socket
     |> assign(
       add_form: add_form(q),
       results?: results != [],
       searched?: String.trim(q) != ""
     )
     |> stream(:results, results, reset: true)}
  end

  def handle_event("add_result", %{"id" => id}, socket) do
    scope = socket.assigns.current_scope

    with {:ok, skill_id} <- Params.parse_id(id),
         {:ok, skill} <- Skills.fetch_skill(scope, skill_id) do
      add_goal_skill(socket, skill)
    else
      _ -> {:noreply, ActionError.fail(socket, @unavailable)}
    end
  end

  def handle_event("set_level", %{"row" => params}, socket) do
    scope = socket.assigns.current_scope

    with {:ok, skill_id} <- Params.parse_id(params["skill_id"]),
         attrs = %{skill_id: skill_id, target_level: params["level"]},
         {:ok, _row} <- write_level(scope, skill_id, attrs) do
      {:noreply,
       socket |> assign(row_errors: Map.delete(socket.assigns.row_errors, skill_id)) |> load()}
    else
      {:invalid, skill_id, errors} ->
        {:noreply,
         socket
         |> assign(row_errors: Map.put(socket.assigns.row_errors, skill_id, errors))
         |> load()}

      _ ->
        {:noreply, ActionError.fail(socket, "That level was not valid.")}
    end
  end

  def handle_event("remove", %{"id" => id}, socket) do
    scope = socket.assigns.current_scope

    with {:ok, skill_id} <- Params.parse_id(id),
         %{target_level: level, skill: skill} <-
           Enum.find(Learners.list_goal_skills(scope), &(&1.skill_id == skill_id)),
         {:ok, _row} <- Learners.remove_goal_skill(scope, skill_id) do
      target = next_focus(socket.assigns.order, skill_id)

      {:noreply,
       socket
       |> load()
       |> Undo.toast("Removed #{skill.name} from the goal.", {:restore_goal, skill_id, level})
       |> push_event("sb:focus", %{to: target})}
    else
      _ -> {:noreply, ActionError.fail(socket, "That skill is not in your goal.")}
    end
  end

  def handle_event("undo", _params, socket), do: Undo.undo(socket, &load/1)

  def handle_event("close_toast", _params, socket), do: {:noreply, assign(socket, toast: nil)}

  # Behind a saved goal a pick only selects, so one stray click cannot replace it.
  defp choose(%{assigns: %{goal: nil}} = socket, template), do: use_template(socket, template)

  defp choose(%{assigns: %{goal: %{template_key: key}}} = socket, %{slug: key}),
    do: {:noreply, assign(socket, pending: nil)}

  defp choose(socket, template) do
    {:noreply,
     socket
     |> assign(pending: template)
     |> push_event("sb:focus", %{to: "#template-confirm-yes"})}
  end

  defp use_template(socket, template) do
    case Learners.set_goal(socket.assigns.current_scope, template_attrs(template)) do
      {:ok, _goal} ->
        socket = socket |> assign(pending: nil, role: nil) |> load()
        {:noreply, push_event(socket, "sb:focus", %{to: next_step(socket.assigns.marks)})}

      {:error, _} ->
        {:noreply, ActionError.fail(socket, "That template could not be used.")}
    end
  end

  # The picker that held focus leaves the page once the goal is set.
  defp next_step(%{ribbon: :progress}), do: "#to-progress"
  defp next_step(_marks), do: "#to-gap"

  defp template_attrs(%{role: role, stack: stack}), do: %{template: role, stack: stack}
  defp template_attrs(%{slug: slug}), do: %{template: slug}

  # A skill already in the goal is refused, so a stale or crafted event cannot reset its target.
  defp add_goal_skill(socket, skill) do
    scope = socket.assigns.current_scope

    if skill.id in socket.assigns.order do
      {:noreply, put_flash(socket, :info, "#{skill.name} is already in your goal.")}
    else
      case Learners.add_goal_skill(scope, %{skill_id: skill.id, target_level: @default_level}) do
        {:ok, _row} ->
          {:noreply,
           socket
           |> assign(add_form: add_form(""), results?: false, searched?: false)
           |> stream(:results, [], reset: true)
           |> load()}

        _ ->
          {:noreply, ActionError.fail(socket, @unavailable)}
      end
    end
  end

  defp write_level(scope, skill_id, attrs) do
    case Learners.add_goal_skill(scope, attrs) do
      {:error, %Ecto.Changeset{errors: errors}} -> {:invalid, skill_id, errors}
      other -> other
    end
  end

  defp next_focus(order, removed) do
    index = Enum.find_index(order, &(&1 == removed)) || 0
    remaining = List.delete(order, removed)

    case Enum.at(remaining, index) || Enum.at(remaining, index - 1) do
      nil -> "#add-goal-skill-toggle"
      id -> "#remove-#{id}"
    end
  end

  defp search(socket, q) do
    held = MapSet.new(socket.assigns.order)
    socket.assigns.current_scope |> Skills.search(q) |> Enum.reject(&MapSet.member?(held, &1.id))
  end

  defp manual_form(params, errors), do: to_form(params, as: :manual, errors: errors)
  defp add_form(q), do: to_form(%{"q" => q}, as: :add)

  @impl true
  def handle_info({:plan_changed, _version}, socket), do: {:noreply, load(socket)}

  defp load(socket) do
    scope = socket.assigns.current_scope
    goal = Learners.get_goal(scope)
    held = scope |> Learners.list_profile() |> Map.new(&{&1.skill_id, &1.level})
    goal_skills = Learners.list_goal_skills(scope)
    errors = socket.assigns.row_errors
    rows = Enum.map(goal_skills, &build_row(&1, held, errors))

    marks = Layouts.stage_marks(Layouts.stage_facts(scope))

    socket
    |> assign(
      goal: goal,
      marks: marks,
      today_info: today_for(scope, marks),
      distance: goal && Tiers.distance_to_stack(scope.learner.home_stack, goal.target_stack),
      total: length(rows),
      order: Enum.map(rows, & &1.skill_id)
    )
    |> stream(:goal_skills, rows, reset: true)
  end

  defp build_row(%{skill: skill} = goal_skill, held, errors) do
    row_errors = Map.get(errors, skill.id, [])

    %{
      skill_id: skill.id,
      name: skill.name,
      kind: skill.kind,
      icon: skill.icon,
      custom?: not is_nil(skill.learner_id),
      have: Map.get(held, skill.id),
      level: goal_skill.target_level,
      errors: translate_errors(row_errors, :target_level),
      form:
        to_form(%{"skill_id" => skill.id, "level" => goal_skill.target_level},
          as: :row,
          id: "level-form-#{skill.id}"
        )
    }
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      socket={@socket}
      active={:gap}
      done={@marks.done}
      ribbon={@marks.ribbon}
      goal={@goal}
      goal_link={false}
      hero="your goal"
    >
      <.goal_chapter
        goal={@goal}
        total={@total}
        distance={@distance}
        marks={@marks}
        today_info={@today_info}
        current_scope={@current_scope}
      />
      <.focus_listener />

      <.change_goal
        :if={!@goal}
        goal={@goal}
        roles={@roles}
        stacks={@stacks}
        manual_form={@manual_form}
        pending={@pending}
        role={@role}
        role_stacks={@role_stacks}
      />

      <p :if={@total == 0} id="goal-empty" class="text-ink-2">
        No goal skills yet. Pick a template above, or describe a goal and add skills to it.
      </p>

      <.toast :if={@toast} id="goal-toast" on_undo="undo" on_close="close_toast">
        {@toast.text}
      </.toast>

      <.skills_card
        goal={@goal}
        total={@total}
        action_error={@action_error}
        add_form={@add_form}
        results?={@results?}
        searched?={@searched?}
        results={@streams.results}
        goal_skills={@streams.goal_skills}
      />

      <.change_goal
        :if={@goal}
        goal={@goal}
        roles={@roles}
        stacks={@stacks}
        manual_form={@manual_form}
        pending={@pending}
        role={@role}
        role_stacks={@role_stacks}
      />
    </Layouts.app>
    """
  end
end
