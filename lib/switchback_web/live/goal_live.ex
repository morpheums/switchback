defmodule SwitchbackWeb.GoalLive do
  @moduledoc "Goal: the goal skills are the hero; templates and the manual form fold into Change goal (UX-52, UX-11, UX-31)."
  use SwitchbackWeb, :live_view

  alias Switchback.Learners
  alias Switchback.Paths
  alias Switchback.Skills
  alias Switchback.Skills.TemplateRank
  alias Switchback.Tiers
  alias SwitchbackWeb.ActionError
  alias SwitchbackWeb.Params
  alias SwitchbackWeb.SkillSearch
  alias SwitchbackWeb.Undo

  import SwitchbackWeb.GoalComponents
  import SwitchbackWeb.SessionComponents, only: [today_for: 2]

  @default_level 3
  @unavailable "That skill is not available."

  on_mount {SwitchbackWeb.LearnerAuth, :require_scope}
  on_mount SwitchbackWeb.ActionError

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket), do: Paths.subscribe(socket.assigns.current_scope)

    templates = Skills.list_templates()

    {languages, frameworks} =
      templates |> Enum.filter(&(&1.kind == :stack)) |> Skills.stack_groups()

    socket =
      socket
      |> stream_configure(:goal_skills, dom_id: & &1.dom_id)
      |> SkillSearch.init()
      |> assign(
        page_title: "Goal",
        roles: Enum.filter(templates, &(&1.kind == :role)),
        languages: languages,
        frameworks: frameworks,
        manual_form: blank_manual_form(socket.assigns.current_scope),
        row_errors: %{},
        drafts: %{},
        toast: nil,
        pending: nil,
        role: nil,
        role_stacks: [],
        stack: nil,
        stack_roles: [],
        stack_role: nil,
        refs: %{},
        ways_q: "",
        order: []
      )
      |> load()

    {:ok, socket, layout: false}
  end

  @impl true
  def handle_event("pick_template", %{"slug" => slug}, socket) do
    stacks = socket.assigns.languages ++ socket.assigns.frameworks

    case Enum.find(socket.assigns.roles ++ stacks, &(&1.slug == slug)) do
      nil ->
        {:noreply, ActionError.fail(socket, "That template could not be used.")}

      %{kind: :role} = role ->
        pick_role_stack(socket, role)

      template ->
        choose(assign(socket, role: nil), template)
    end
  end

  def handle_event("choose_stack", %{"slug" => slug}, socket) do
    case Enum.find(socket.assigns.languages, &(&1.slug == slug)) do
      nil ->
        {:noreply, ActionError.fail(socket, "That stack could not be used.")}

      stack ->
        roles = socket.assigns.roles |> Enum.filter(&(slug in &1.stacks)) |> rank(socket)
        focus = if roles == [], do: "#stack-own", else: "#set-stack-role"

        {:noreply,
         socket
         |> assign(stack: stack, stack_roles: roles, stack_role: List.first(roles), role: nil)
         |> assign(pending: nil, refs: Skills.by_names(skill_names([stack | roles])))
         |> push_event("sb:focus", %{to: focus})}
    end
  end

  def handle_event("change_stack", _params, %{assigns: %{stack: %{slug: slug}}} = socket) do
    {:noreply,
     socket
     |> assign(stack: nil, stack_roles: [], stack_role: nil, pending: nil)
     |> push_event("sb:focus", %{to: "#stack-tile-#{slug}"})}
  end

  def handle_event("pick_stack_role", %{"role" => slug}, socket) do
    case Enum.find(socket.assigns.stack_roles, &(&1.slug == slug)) do
      nil -> {:noreply, ActionError.fail(socket, "That role does not fit this stack.")}
      role -> {:noreply, assign(socket, stack_role: role)}
    end
  end

  def handle_event(
        "set_stack_role",
        %{"role" => slug},
        %{assigns: %{stack: %{} = stack}} = socket
      ) do
    case Skills.get_template(slug, stack.slug) do
      nil -> {:noreply, ActionError.fail(socket, "That role does not fit this stack.")}
      template -> choose(assign(socket, role: nil), template)
    end
  end

  def handle_event("pick_stack", %{"slug" => slug}, %{assigns: %{role: %{} = role}} = socket) do
    template = if slug == "any", do: role, else: Skills.get_template(role.slug, slug)

    if template,
      do: choose(assign(socket, role: nil), template),
      else: {:noreply, ActionError.fail(socket, "That stack could not be used.")}
  end

  def handle_event("pick_stack", _params, socket), do: {:noreply, socket}

  def handle_event("ways_search", %{"ways" => %{"q" => q}}, socket),
    do: {:noreply, assign(socket, ways_q: String.slice(q, 0, 80))}

  def handle_event("confirm_template", _params, %{assigns: %{pending: %{} = template}} = socket),
    do: use_template(socket, template)

  def handle_event("confirm_template", _params, socket), do: {:noreply, socket}

  def handle_event("cancel_template", _params, socket),
    do: {:noreply, assign(socket, pending: nil, role: nil, stack: nil, stack_role: nil)}

  def handle_event("set_manual", %{"manual" => params}, socket) do
    scope = socket.assigns.current_scope
    fields = params |> Map.take(~w(kind title target_stack)) |> Map.new(&trim_value/1)
    changeset = Learners.change_goal(scope, fields)

    with true <- changeset.valid?,
         {:ok, _goal} <- Learners.set_goal(scope, manual_attrs(changeset)) do
      {:noreply, socket |> assign(manual_form: blank_manual_form(scope)) |> load()}
    else
      false ->
        {:noreply,
         socket
         |> assign(manual_form: manual_form(changeset))
         |> push_event("sb:focus", %{to: "#manual-title"})}

      {:error, _} ->
        failed = Ecto.Changeset.add_error(changeset, :title, "could not be saved")
        {:noreply, assign(socket, manual_form: manual_form(failed))}
    end
  end

  def handle_event("search", %{"add" => %{"q" => q}}, socket),
    do: {:noreply, SkillSearch.search(socket, q, socket.assigns.order)}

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
    with {:ok, skill_id} <- Params.parse_id(params["skill_id"]),
         %{valid?: true, changes: %{target_level: level}} <-
           Learners.change_goal_skill(%{skill_id: skill_id, target_level: params["level"]}) do
      drafts = Map.put(socket.assigns.drafts, skill_id, level)
      {:noreply, socket |> assign(drafts: drafts) |> load()}
    else
      %Ecto.Changeset{errors: errors, changes: %{skill_id: skill_id}} ->
        {:noreply,
         socket
         |> assign(row_errors: Map.put(socket.assigns.row_errors, skill_id, errors))
         |> load()}

      _ ->
        {:noreply, ActionError.fail(socket, "That level was not valid.")}
    end
  end

  def handle_event("apply_level", %{"row" => params}, socket) do
    scope = socket.assigns.current_scope

    with {:ok, skill_id} <- Params.parse_id(params["skill_id"]),
         %{skill: skill, target_level: was} <-
           Enum.find(Learners.list_goal_skills(scope), &(&1.skill_id == skill_id)),
         {:ok, row} <-
           Learners.add_goal_skill(scope, %{skill_id: skill_id, target_level: params["level"]}) do
      drafts = Map.delete(socket.assigns.drafts, skill_id)
      text = "#{skill.name} target is now #{row.target_level}, was #{was}."

      {:noreply,
       socket
       |> assign(drafts: drafts, row_errors: Map.delete(socket.assigns.row_errors, skill_id))
       |> load()
       |> Undo.toast(text, {:restore_goal, skill_id, was})}
    else
      _ -> {:noreply, ActionError.fail(socket, "That level was not valid.")}
    end
  end

  def handle_event("cancel_level", %{"id" => id}, socket) do
    with {:ok, skill_id} <- Params.parse_id(id),
         level when is_integer(level) <- socket.assigns.saved_levels[skill_id] do
      {:noreply,
       socket
       |> assign(drafts: Map.delete(socket.assigns.drafts, skill_id))
       |> load()
       |> push_event("sb:focus", %{to: "#target-#{skill_id}-#{level}"})}
    else
      _ -> {:noreply, socket}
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
       |> assign(drafts: Map.delete(socket.assigns.drafts, skill_id))
       |> load()
       |> Undo.toast("Removed #{skill.name} from the goal.", {:restore_goal, skill_id, level})
       |> push_event("sb:focus", %{to: target})}
    else
      _ -> {:noreply, ActionError.fail(socket, "That skill is not in your goal.")}
    end
  end

  def handle_event("undo", _params, socket), do: Undo.undo(socket, &load/1)

  def handle_event("close_toast", _params, socket), do: {:noreply, assign(socket, toast: nil)}

  defp pick_role_stack(socket, role) do
    case Skills.role_stacks(role.slug) do
      [] ->
        {:noreply,
         ActionError.fail(
           socket,
           "#{role.name} has no stacks listed. That is a gap in the templates, not something you did."
         )}

      [recommended | _] = stacks ->
        {:noreply,
         socket
         |> assign(role: role, role_stacks: stacks, pending: nil)
         |> push_event("sb:focus", %{to: "#stack-choice-#{recommended.slug}"})}
    end
  end

  defp rank(roles, socket), do: TemplateRank.rank(roles, socket.assigns.held)

  defp skill_names(templates), do: templates |> Enum.flat_map(& &1.skills) |> Enum.map(& &1.skill)

  defp trim_value({key, value}), do: {key, String.trim(to_string(value))}

  defp manual_attrs(changeset) do
    changeset.changes |> Map.take([:kind, :title, :target_stack]) |> Map.put(:skills, [])
  end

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
        socket = socket |> assign(pending: nil, role: nil, stack: nil, stack_role: nil) |> load()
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
           |> SkillSearch.clear()
           |> load()}

        _ ->
          {:noreply, ActionError.fail(socket, @unavailable)}
      end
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

  defp blank_manual_form(scope), do: manual_form(Learners.change_goal(scope, %{}), nil)

  defp manual_form(changeset, action \\ :validate),
    do: to_form(changeset, as: :manual, action: action)

  @impl true
  def handle_info({:plan_changed, _version}, socket), do: {:noreply, load(socket)}

  defp load(socket) do
    scope = socket.assigns.current_scope
    goal = Learners.get_goal(scope)
    profile = Learners.list_profile(scope)
    held = Map.new(profile, &{&1.skill_id, &1.level})
    goal_skills = Learners.list_goal_skills(scope)
    %{row_errors: errors, drafts: drafts} = socket.assigns
    parts = Skills.goal_parts(goal && goal.template_key)
    impacts = impacts(scope, drafts, goal_skills)

    rows =
      goal_skills
      |> Enum.map(&build_row(&1, held, errors, drafts, parts))
      |> Enum.sort_by(&{&1.group.index, &1.position})

    marks = Layouts.stage_marks(Layouts.stage_facts(scope))

    socket
    |> assign(
      goal: goal,
      held: Map.new(profile, &{&1.skill.name, &1.level}),
      saved_levels: Map.new(goal_skills, &{&1.skill_id, &1.target_level}),
      marks: marks,
      today_info: today_for(scope, marks),
      distance: goal && Tiers.distance_to_stack(scope.learner.home_stack, goal.target_stack),
      total: length(rows),
      order: Enum.map(rows, & &1.skill_id)
    )
    |> stream(:goal_skills, items(rows, impacts), reset: true)
  end

  # Group headers and draft impact lines are stream items too, so the table body stays one stream.
  defp items(rows, impacts) do
    rows
    |> Enum.chunk_by(& &1.group.key)
    |> Enum.flat_map(fn [%{group: group} | _] = chunk ->
      header =
        if group.title, do: [%{dom_id: "goal-group-#{group.key}", header: group.title}], else: []

      header ++ Enum.flat_map(chunk, &[&1 | List.wrap(draft_item(&1, impacts))])
    end)
  end

  defp draft_item(%{draft?: true, skill_id: id} = row, impacts),
    do: %{dom_id: "goal-draft-#{id}", draft: row, impact: impacts[id]}

  defp draft_item(_row, _impacts), do: nil

  defp impacts(scope, drafts, goal_skills) do
    for %{skill_id: id, target_level: saved} <- goal_skills,
        level = drafts[id],
        level != saved,
        {:ok, impact} <- [Paths.target_impact(scope, id, level)],
        into: %{},
        do: {id, Map.merge(impact, %{from: saved, to: level})}
  end

  defp build_row(%{skill: skill} = goal_skill, held, errors, drafts, parts) do
    row_errors = Map.get(errors, skill.id, [])
    level = Map.get(drafts, skill.id, goal_skill.target_level)

    %{
      dom_id: "goal-skill-#{skill.id}",
      skill_id: skill.id,
      name: skill.name,
      kind: skill.kind,
      icon: skill.icon,
      custom?: not is_nil(skill.learner_id),
      have: Map.get(held, skill.id),
      saved: goal_skill.target_level,
      level: level,
      draft?: level != goal_skill.target_level,
      errors: translate_errors(row_errors, :target_level),
      form:
        to_form(%{"skill_id" => skill.id, "level" => level},
          as: :row,
          id: "level-form-#{skill.id}"
        )
    }
    |> Map.merge(placement(parts, skill.name))
  end

  defp placement(parts, name) do
    case Enum.find_index(parts, &(name in &1.names)) do
      nil ->
        own = if parts == [], do: nil, else: "Added by you"
        %{group: %{key: :own, index: length(parts), title: own}, position: 0}

      index ->
        part = Enum.at(parts, index)

        %{
          group: %{key: part.key, index: index, title: part.title},
          position: Enum.find_index(part.names, &(&1 == name))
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
        picking={@stack != nil}
        today_info={@today_info}
        current_scope={@current_scope}
      />
      <.focus_listener />

      <.toast :if={@toast} id="goal-toast" on_undo="undo" on_close="close_toast">
        {@toast.text}
      </.toast>

      <.change_goal
        goal={@goal}
        roles={@roles}
        languages={@languages}
        frameworks={@frameworks}
        held={@held}
        home_stack={@current_scope.learner.home_stack}
        manual_form={@manual_form}
        pending={@pending}
        role={@role}
        role_stacks={@role_stacks}
        stack={@stack}
        stack_roles={@stack_roles}
        stack_role={@stack_role}
        refs={@refs}
        ways_q={@ways_q}
      />

      <p :if={@goal && @total == 0} id="goal-empty" class="text-ink-2">
        This goal has no skills yet. Use Add a skill below.
      </p>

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
    </Layouts.app>
    """
  end
end
