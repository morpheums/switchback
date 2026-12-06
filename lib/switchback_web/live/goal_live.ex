defmodule SwitchbackWeb.GoalLive do
  @moduledoc "Goal: the goal skills are the hero; templates and the manual form fold into Change goal (UX-52, UX-11, UX-31)."
  use SwitchbackWeb, :live_view

  alias Switchback.Learners
  alias Switchback.Skills
  alias Switchback.Tiers
  alias SwitchbackWeb.ActionError
  alias SwitchbackWeb.DistanceBadge
  alias SwitchbackWeb.Params
  alias SwitchbackWeb.Undo

  import SwitchbackWeb.SessionComponents, only: [today_for: 2, today_link: 1]

  @level_names ~w(Novice Beginner Working Strong Expert)
  @kinds %{"role" => :role, "project" => :project, "stack" => :stack}
  @default_level 3
  @unavailable "That skill is not available."
  @suggested_count 5

  on_mount {SwitchbackWeb.LearnerAuth, :require_scope}
  on_mount SwitchbackWeb.ActionError

  @impl true
  def mount(_params, _session, socket) do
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
        order: []
      )
      |> load()

    {:ok, socket, layout: false}
  end

  @impl true
  def handle_event("pick_template", %{"slug" => slug}, %{assigns: %{goal: goal}} = socket)
      when not is_nil(goal) do
    template = Enum.find(socket.assigns.roles ++ socket.assigns.stacks, &(&1.slug == slug))

    cond do
      template == nil ->
        {:noreply, ActionError.fail(socket, "That template could not be used.")}

      goal.template_key == slug ->
        {:noreply, assign(socket, pending: nil)}

      true ->
        {:noreply,
         socket
         |> assign(pending: template)
         |> push_event("sb:focus", %{to: "#template-confirm-yes"})}
    end
  end

  def handle_event("pick_template", %{"slug" => slug}, socket), do: use_template(socket, slug)

  def handle_event("confirm_template", _params, %{assigns: %{pending: %{slug: slug}}} = socket),
    do: use_template(socket, slug)

  def handle_event("confirm_template", _params, socket), do: {:noreply, socket}

  def handle_event("cancel_template", _params, socket),
    do: {:noreply, assign(socket, pending: nil)}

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

  defp use_template(socket, slug) do
    case Learners.set_goal(socket.assigns.current_scope, %{template: slug}) do
      {:ok, _goal} -> {:noreply, socket |> assign(pending: nil) |> load()}
      {:error, _} -> {:noreply, ActionError.fail(socket, "That template could not be used.")}
    end
  end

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
    assigns = assign(assigns, level_names: @level_names)

    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      socket={@socket}
      active={nil}
      done={@marks.done}
      ribbon={@marks.ribbon}
      goal={@goal}
      on_goal
      hero="your goal"
    >
      <.chapter>
        <h1
          id="goal-heading"
          class="scroll-mt-20 text-(length:--text-page) leading-[1.1] font-heavy tracking-page"
        >
          Goal
        </h1>
        <p :if={@goal} id="goal-title" class="mt-2.5 max-w-[54ch] text-lead text-ink-2">
          <b class="font-semibold text-ink">{@goal.title}</b>, {if @goal.template_key,
            do: "from a template",
            else: "described by hand"}. It needs <b class="font-semibold text-ink">{@total} skills</b>.
        </p>
        <p :if={!@goal} class="mt-2.5 max-w-[54ch] text-lead text-ink-2">
          Choose what you are aiming at, then say how well you need each skill.
        </p>
        <div id="distance-slot" class="mt-2.5">
          <DistanceBadge.badge :if={@distance} distance={@distance} />
        </div>
        <:field>
          <.today_link
            :if={@goal && @marks.ribbon == :progress}
            today={@today_info}
            date={Switchback.Clock.today()}
            minutes={@current_scope.learner.minutes_per_day}
          />
          <.continue_field
            :if={@goal && @marks.ribbon != :progress}
            title="Next: see what you can skip"
            meta={"Gap analysis compares these #{@total} skills with your profile."}
          >
            <.button id="to-gap" navigate={gap_path()} variant="go">
              See the gap <.icon name="hero-arrow-right" class="size-3.5" />
            </.button>
          </.continue_field>
          <.continue_field
            :if={!@goal}
            title="First: choose a goal"
            meta="Picking a template sets it straight away. Or describe it yourself."
          />
        </:field>
      </.chapter>

      <.change_goal
        :if={!@goal}
        goal={@goal}
        roles={@roles}
        stacks={@stacks}
        manual_form={@manual_form}
        pending={@pending}
      />

      <p :if={@total == 0} id="goal-empty" class="text-ink-2">
        No goal skills yet. Pick a template above, or describe a goal and add skills to it.
      </p>

      <.toast :if={@toast} id="goal-toast" on_undo="undo" on_close="close_toast">
        {@toast.text}
      </.toast>

      <.card :if={@total > 0 or @goal} aria-labelledby="skills-title">
        <.action_error id="goal-action-error" message={@action_error} />
        <.card_head id="skills-title" title="Goal skills" count={@total}>
          <:tools>
            <.button
              :if={@goal}
              id="add-goal-skill-toggle"
              type="button"
              aria-controls="add-goal-skill-panel"
              aria-expanded="false"
              phx-click={
                JS.toggle_attribute({"hidden", "hidden"}, to: "#add-goal-skill-panel")
                |> JS.toggle_attribute({"aria-expanded", "true", "false"})
                |> JS.focus(to: "#add-goal-skill-q")
              }
            >
              <.icon name="hero-plus-micro" class="size-3" /> Add a skill
            </.button>
          </:tools>
        </.card_head>

        <div
          :if={@goal}
          id="add-goal-skill-panel"
          hidden
          class="mx-5 mb-3.5 rounded-md bg-sunken px-4 py-3.5"
        >
          <.form
            id="add-goal-skill-form"
            for={@add_form}
            phx-change="search"
            phx-submit="search"
            autocomplete="off"
          >
            <.input
              id="add-goal-skill-q"
              field={@add_form[:q]}
              type="search"
              label="Add a skill to the goal"
              placeholder="Search skills, for example Docker"
              phx-debounce="150"
              wrapper_class="mb-0"
              class="block h-9 w-full max-w-md rounded-md border border-line-strong bg-page px-3 text-ink placeholder:text-muted hover:border-muted focus:border-ink-2 focus:shadow-input-focus focus:outline-none"
            />
          </.form>
          <p
            :if={@searched? and not @results?}
            id="search-empty"
            class="mt-1.5 text-small text-muted"
          >
            No skill matches that name, or it is already in your goal.
          </p>
          <ul
            id="search-results"
            phx-update="stream"
            aria-label="Matching skills"
            class={["mt-2 flex flex-wrap gap-2", !@results? && "hidden"]}
          >
            <li :for={{dom_id, skill} <- @streams.results} id={dom_id}>
              <.button
                id={"result-button-#{skill.id}"}
                type="button"
                variant="small"
                phx-click="add_result"
                phx-value-id={skill.id}
              >
                <.icon name="hero-plus-micro" class="size-3" /> {skill.name}
              </.button>
            </li>
          </ul>
        </div>

        <div class="relative overflow-x-auto px-5 pb-4.5">
          <.focus_listener />
          <table id="goal-table" class="w-full min-w-160 table-fixed border-collapse text-small">
            <caption class="sr-only">
              Goal skills: the level you have and the target level, which you can change.
            </caption>
            <colgroup>
              <col style="width: 30%" />
              <col style="width: 22%" />
              <col />
              <col style="width: 48px" />
            </colgroup>
            <thead>
              <tr class="text-caption font-label text-muted">
                <th scope="col" class={[th(), "text-left"]}>Skill</th>
                <th scope="col" class={[th(), "text-left"]}>You have</th>
                <th scope="col" class={[th(), "text-left"]}>Target</th>
                <th scope="col" class={th()}><span class="sr-only">Remove</span></th>
              </tr>
            </thead>
            <tbody id="goal-skills" phx-update="stream">
              <.goal_row
                :for={{dom_id, row} <- @streams.goal_skills}
                id={dom_id}
                row={row}
                level_names={@level_names}
              />
            </tbody>
          </table>
        </div>
      </.card>

      <.change_goal
        :if={@goal}
        goal={@goal}
        roles={@roles}
        stacks={@stacks}
        manual_form={@manual_form}
        pending={@pending}
      />
    </Layouts.app>
    """
  end

  defp gap_path, do: ~p"/gap"

  defp th, do: "h-8.5 truncate border-b border-line-strong px-3"

  attr :goal, :any, required: true
  attr :roles, :list, required: true
  attr :stacks, :list, required: true
  attr :manual_form, :any, required: true
  attr :pending, :any, default: nil

  defp change_goal(assigns) do
    {suggested, more_roles} = Enum.split(assigns.roles, @suggested_count)

    assigns =
      assign(assigns, suggested: suggested, more_roles: more_roles, more_stacks: assigns.stacks)

    ~H"""
    <section id="goal-chooser" aria-labelledby="change-goal-lead" class="flex flex-col gap-3.5">
      <div class="flex flex-wrap items-center gap-x-4 gap-y-2 text-small text-ink-2">
        <span id="change-goal-lead">
          <b class="font-semibold text-ink">{if @goal, do: "Change goal.", else: "Choose a goal."}</b>
          Pick a role or stack template, describe a project, or paste a job ad to the coach.
        </span>
        <.button
          id="change-goal-toggle"
          type="button"
          class="ml-auto"
          aria-controls="change-goal-panel"
          aria-expanded={to_string(is_nil(@goal))}
          phx-click={
            JS.toggle_attribute({"hidden", "hidden"}, to: "#change-goal-panel")
            |> JS.toggle_attribute({"aria-expanded", "true", "false"})
          }
        >
          Change goal <.icon name="hero-chevron-down-micro" class="size-3.5" />
        </.button>
      </div>

      <div
        id="change-goal-panel"
        hidden={!is_nil(@goal)}
        class="rounded-lg border border-line bg-page px-5 py-4.5 shadow-card"
      >
        <h2 id="templates-title" class="text-title font-semibold tracking-title">
          Start from a template
        </h2>
        <div class="mt-4">
          <.template_list
            id="suggested-templates"
            templates={@suggested}
            goal={@goal}
            pending={@pending}
          />
        </div>
        <.button
          id="more-templates-toggle"
          type="button"
          class="mt-3"
          aria-controls="more-templates"
          aria-expanded="false"
          phx-click={
            JS.toggle_attribute({"hidden", "hidden"}, to: "#more-templates")
            |> JS.toggle_attribute({"aria-expanded", "true", "false"})
          }
        >
          More templates <.icon name="hero-chevron-down-micro" class="size-3.5" />
        </.button>
        <div id="more-templates" hidden>
          <.template_group
            id="role-templates"
            title="Roles"
            templates={@more_roles}
            goal={@goal}
            pending={@pending}
          />
          <.template_group
            id="stack-templates"
            title="New stacks"
            templates={@more_stacks}
            goal={@goal}
            pending={@pending}
          />
        </div>
        <div
          :if={@pending}
          id="template-confirm"
          role="group"
          aria-labelledby="template-confirm-text"
          class="mt-4 flex flex-wrap items-center gap-x-4 gap-y-2 rounded-md bg-sunken px-4 py-3"
        >
          <p id="template-confirm-text" class="text-small">
            Replace your goal with <b class="font-semibold">{@pending.name}</b>? Its skills and levels take the place of the current ones.
          </p>
          <.button
            id="template-confirm-yes"
            type="button"
            variant="default"
            phx-click="confirm_template"
          >
            Replace goal
          </.button>
          <.button
            id="template-confirm-cancel"
            type="button"
            variant="small"
            phx-click="cancel_template"
          >
            Keep my goal
          </.button>
        </div>
        <p id="job-ad-hint" class="mt-4 text-small text-muted">
          Have a job ad? Paste it to the AI coach and it will turn it into goal skills.
        </p>

        <h2 id="manual-heading" class="mt-6 text-title font-semibold tracking-title">
          Or describe it yourself
        </h2>
        <.form
          id="manual-goal-form"
          for={@manual_form}
          phx-submit="set_manual"
          class="mt-3 grid max-w-[520px] gap-1"
        >
          <.input
            id="manual-title"
            field={@manual_form[:title]}
            type="text"
            label="Goal title"
            placeholder="Backend developer, Elixir"
            maxlength="160"
          />
          <.input
            id="manual-kind"
            field={@manual_form[:kind]}
            type="select"
            label="Kind"
            value={@manual_form[:kind].value || "role"}
            options={[{"Role", "role"}, {"Project", "project"}, {"New stack", "stack"}]}
          />
          <.input
            id="manual-stack"
            field={@manual_form[:target_stack]}
            type="text"
            label="Target stack (optional)"
            placeholder="Elixir"
            maxlength="80"
          />
          <div>
            <.button
              id="manual-submit"
              type="submit"
              variant="default"
              phx-disable-with="Saving…"
            >
              {if @goal, do: "Replace my goal", else: "Set this goal"}
            </.button>
          </div>
        </.form>
      </div>
    </section>
    """
  end

  attr :id, :string, required: true
  attr :title, :string, required: true
  attr :templates, :list, required: true
  attr :goal, :any, required: true
  attr :pending, :any, default: nil

  defp template_group(assigns) do
    ~H"""
    <div :if={@templates != []} class="mt-4">
      <h3 class="mb-2 text-caption font-semibold text-muted">{@title}</h3>
      <.template_list id={@id} templates={@templates} goal={@goal} pending={@pending} />
    </div>
    """
  end

  attr :id, :string, required: true
  attr :templates, :list, required: true
  attr :goal, :any, required: true
  attr :pending, :any, default: nil

  defp template_list(assigns) do
    ~H"""
    <ul id={@id} class="flex flex-wrap gap-2">
      <li :for={t <- @templates}>
        <.button
          id={"template-#{t.slug}"}
          type="button"
          variant="small"
          phx-click="pick_template"
          phx-value-slug={t.slug}
          aria-pressed={to_string(selected?(t, @goal, @pending))}
        >
          {t.name}
        </.button>
      </li>
    </ul>
    """
  end

  defp selected?(template, _goal, %{slug: slug}), do: template.slug == slug
  defp selected?(template, goal, nil), do: !!goal && goal.template_key == template.slug

  attr :id, :string, required: true
  attr :row, :map, required: true
  attr :level_names, :list, required: true

  defp goal_row(assigns) do
    ~H"""
    <tr id={@id}>
      <th scope="row" class={[td(), "text-left font-normal"]}>
        <span class="flex items-center gap-2">
          <.skill_icon icon={@row.icon} kind={@row.kind} custom={@row.custom?} />
          <span class="truncate text-base font-semibold text-ink" title={@row.name}>{@row.name}</span>
          <span
            :if={@row.custom?}
            id={"source-#{@row.skill_id}"}
            class="inline-flex h-5.5 shrink-0 items-center gap-1 rounded-full bg-page px-2 text-caption font-label text-ink-2 shadow-[inset_0_0_0_1px_var(--color-line-strong)]"
          >
            <.icon name="hero-sparkles" class="size-3 text-muted" /> New custom skill
          </span>
        </span>
      </th>
      <td id={"have-#{@row.skill_id}"} class={[td(), "text-ink-2"]}>
        <%= if @row.have do %>
          {@row.have} · {Enum.at(@level_names, @row.have - 1)}
        <% else %>
          <span aria-hidden="true" class="text-muted">—</span><span class="sr-only">New to you</span>
        <% end %>
      </td>
      <td class={[td(), "whitespace-normal"]}>
        <.form
          id={@row.form.id}
          for={@row.form}
          phx-change="set_level"
          class="inline-flex items-center gap-2.5"
        >
          <input type="hidden" name={@row.form[:skill_id].name} value={@row.skill_id} />
          <span id={"target-label-#{@row.skill_id}"} class="sr-only">{@row.name} target level</span>
          <div
            id={"targets-#{@row.skill_id}"}
            role="radiogroup"
            aria-labelledby={"target-label-#{@row.skill_id}"}
            aria-describedby={@row.errors != [] && "target-#{@row.skill_id}-error"}
            class="flex"
          >
            <%= for n <- 1..5 do %>
              <input
                type="radio"
                class="peer sr-only"
                id={"target-#{@row.skill_id}-#{n}"}
                name={@row.form[:level].name}
                value={n}
                checked={@row.level == n}
              />
              <label
                for={"target-#{@row.skill_id}-#{n}"}
                class="flex size-6 cursor-pointer items-center justify-center rounded-xs peer-focus-visible:outline-2 peer-focus-visible:outline-offset-1 peer-focus-visible:outline-ink"
              >
                <span class="sr-only">{n}, {Enum.at(@level_names, n - 1)}</span>
                <span aria-hidden="true" class={["w-5", meter_cell(n <= @row.level, false)]} />
              </label>
            <% end %>
          </div>
          <span class="text-small text-ink-2" aria-hidden="true">
            {@row.level} · {Enum.at(@level_names, @row.level - 1)}
          </span>
        </.form>
        <p
          :if={@row.errors != []}
          id={"target-#{@row.skill_id}-error"}
          class="flex items-center gap-1.5 text-small text-danger"
        >
          <.icon name="hero-exclamation-circle" class="size-4 shrink-0" />
          {Enum.join(@row.errors, ", ")}
        </p>
      </td>
      <td class={[td(), "pr-1 pl-2 text-right"]}>
        <.button
          id={"remove-#{@row.skill_id}"}
          type="button"
          variant="icon"
          phx-click="remove"
          phx-value-id={@row.skill_id}
          aria-label={"Remove #{@row.name}"}
        >
          <.icon name="hero-x-mark-micro" class="size-4" />
        </.button>
      </td>
    </tr>
    """
  end

  defp td, do: "h-12 truncate border-b border-line px-3 align-middle whitespace-nowrap"
end
