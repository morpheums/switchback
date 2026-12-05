defmodule SwitchbackWeb.GoalLive do
  @moduledoc "Goal: pick a role or stack template or build one by hand, then set a target level per skill (UX-3, UX-11, UX-31)."
  use SwitchbackWeb, :live_view

  alias Switchback.Learners
  alias Switchback.Skills
  alias SwitchbackWeb.Params

  @level_names ~w(Novice Beginner Competent Proficient Expert)
  @kinds %{"role" => :role, "project" => :project, "stack" => :stack}
  @default_level 3
  @unavailable "That skill is not available."

  on_mount {SwitchbackWeb.LearnerAuth, :require_scope}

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
        searched?: false
      )
      |> load()

    {:ok, socket, layout: false}
  end

  @impl true
  def handle_event("pick_template", %{"slug" => slug}, socket) do
    case Learners.set_goal(socket.assigns.current_scope, %{template: slug}) do
      {:ok, _goal} -> {:noreply, load(socket)}
      {:error, _} -> {:noreply, put_flash(socket, :error, "That template could not be used.")}
    end
  end

  def handle_event("set_manual", %{"manual" => params}, socket) do
    title = params |> Map.get("title", "") |> String.trim()
    stack = params |> Map.get("target_stack", "") |> String.trim()

    attrs = %{kind: Map.get(@kinds, params["kind"], :project), title: title, skills: []}
    attrs = if stack == "", do: attrs, else: Map.put(attrs, :target_stack, stack)

    if title == "" do
      errors = [title: {"Give the goal a title", []}]
      {:noreply, assign(socket, manual_form: manual_form(params, errors))}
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
         {:ok, skill} <- Skills.fetch_skill(scope, skill_id),
         {:ok, _row} <-
           Learners.add_goal_skill(scope, %{skill_id: skill.id, target_level: @default_level}) do
      {:noreply,
       socket
       |> assign(add_form: add_form(""), results?: false, searched?: false)
       |> stream(:results, [], reset: true)
       |> load()}
    else
      _ -> {:noreply, put_flash(socket, :error, @unavailable)}
    end
  end

  def handle_event("set_level", %{"row" => params}, socket) do
    scope = socket.assigns.current_scope

    with {:ok, skill_id} <- Params.parse_id(params["skill_id"]),
         attrs = %{skill_id: skill_id, target_level: params["level"]},
         {:ok, _row} <- Learners.add_goal_skill(scope, attrs) do
      {:noreply, load(socket)}
    else
      _ -> {:noreply, put_flash(socket, :error, "That level was not valid.")}
    end
  end

  def handle_event("remove", %{"id" => id}, socket) do
    scope = socket.assigns.current_scope

    with {:ok, skill_id} <- Params.parse_id(id),
         {:ok, _row} <- Learners.remove_goal_skill(scope, skill_id) do
      {:noreply, load(socket)}
    else
      _ -> {:noreply, put_flash(socket, :error, "That skill is not in your goal.")}
    end
  end

  defp search(socket, q) do
    held =
      socket.assigns.current_scope |> Learners.list_goal_skills() |> MapSet.new(& &1.skill_id)

    q |> Skills.search() |> Enum.reject(&MapSet.member?(held, &1.id))
  end

  defp manual_form(params, errors), do: to_form(params, as: :manual, errors: errors)
  defp add_form(q), do: to_form(%{"q" => q}, as: :add)

  defp load(socket) do
    scope = socket.assigns.current_scope
    goal = Learners.get_goal(scope)
    rows = scope |> Learners.list_goal_skills() |> Enum.map(&build_row/1)

    socket
    |> assign(
      goal: goal,
      distance:
        Switchback.Tiers.distance_to_stack(scope.learner.home_stack, goal && goal.target_stack),
      total: length(rows)
    )
    |> stream(:goal_skills, rows, reset: true)
  end

  defp build_row(%{skill: skill} = goal_skill) do
    %{
      skill_id: skill.id,
      name: skill.name,
      custom?: not is_nil(skill.learner_id),
      level: goal_skill.target_level,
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
      hero="your goal"
    >
      <div class="mx-auto max-w-[760px] pt-6">
        <h1
          id="goal-heading"
          class="scroll-mt-20 text-page font-heavy tracking-page text-ink"
        >
          Goal
        </h1>
        <p class="mt-2 text-lead text-ink-2">
          Choose what you are aiming at, then say how well you need each skill.
        </p>

        <section aria-labelledby="templates-title" class="mt-8">
          <h2 id="templates-title" class="text-title font-semibold text-ink">
            Start from a template
          </h2>
          <.template_group id="role-templates" title="Roles" templates={@roles} goal={@goal} />
          <.template_group id="stack-templates" title="New stacks" templates={@stacks} goal={@goal} />
          <p id="job-ad-hint" class="mt-4 text-small text-muted">
            Have a job ad? Paste it to the AI coach and it will turn it into goal skills.
          </p>
        </section>

        <section aria-labelledby="manual-heading" class="mt-10">
          <h2 id="manual-heading" class="text-title font-semibold text-ink">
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
              <.button id="manual-submit" type="submit" variant="default">
                {if @goal, do: "Replace my goal", else: "Set this goal"}
              </.button>
            </div>
          </.form>
        </section>

        <section aria-labelledby="skills-title" class="mt-10 mb-16">
          <h2 id="skills-title" class="text-title font-semibold text-ink">
            Goal skills <span class="font-normal text-muted">({@total})</span>
          </h2>
          <p :if={@goal} id="goal-title" class="mt-1 text-lead text-ink">{@goal.title}</p>
          <div id="distance-slot" class="mt-2">
            <.distance_meter :if={@distance} distance={@distance} />
          </div>

          <p
            :if={@total == 0}
            id="goal-empty"
            class="mt-4 rounded-lg border border-dashed border-line-strong p-5 text-ink-2"
          >
            No goal skills yet. Pick a template above, or describe a goal and add skills to it.
          </p>

          <ul id="goal-skills" phx-update="stream" class="mt-3 divide-y divide-line">
            <li
              :for={{dom_id, row} <- @streams.goal_skills}
              id={dom_id}
              class="scroll-mt-20 py-4"
            >
              <.goal_row row={row} level_names={@level_names} />
            </li>
          </ul>

          <.form
            :if={@goal}
            id="add-goal-skill-form"
            for={@add_form}
            phx-change="search"
            phx-submit="search"
            class="mt-6"
            autocomplete="off"
          >
            <.input
              id="add-goal-skill-q"
              field={@add_form[:q]}
              type="search"
              label="Add a skill to the goal"
              placeholder="Search skills, for example Docker"
              phx-debounce="150"
            />
          </.form>
          <p
            :if={@searched? and not @results?}
            id="search-empty"
            class="mt-1 text-small text-muted"
          >
            No skill matches that name, or it is already in your goal.
          </p>
          <ul
            id="search-results"
            phx-update="stream"
            aria-label="Matching skills"
            class={["mt-1 flex flex-wrap gap-2", !@results? && "hidden"]}
          >
            <li :for={{dom_id, skill} <- @streams.results} id={dom_id}>
              <.button
                id={"result-button-#{skill.id}"}
                type="button"
                variant="small"
                phx-click="add_result"
                phx-value-id={skill.id}
              >
                <.icon name="hero-plus" class="size-3.5" /> {skill.name}
              </.button>
            </li>
          </ul>
        </section>
      </div>
    </Layouts.app>
    """
  end

  attr :id, :string, required: true
  attr :title, :string, required: true
  attr :templates, :list, required: true
  attr :goal, :any, required: true

  defp template_group(assigns) do
    ~H"""
    <div class="mt-4">
      <h3 class="mb-2 text-caption font-semibold tracking-wide text-muted uppercase">{@title}</h3>
      <ul id={@id} class="flex flex-wrap gap-2">
        <li :for={t <- @templates}>
          <.button
            id={"template-#{t.slug}"}
            type="button"
            variant="small"
            phx-click="pick_template"
            phx-value-slug={t.slug}
            aria-pressed={to_string(!!@goal && @goal.template_key == t.slug)}
          >
            {t.name}
          </.button>
        </li>
      </ul>
    </div>
    """
  end

  attr :row, :map, required: true
  attr :level_names, :list, required: true

  defp goal_row(assigns) do
    ~H"""
    <div class="flex flex-wrap items-start justify-between gap-x-6 gap-y-2">
      <p class="flex flex-wrap items-center gap-2">
        <span class="text-title font-semibold text-ink">{@row.name}</span>
        <span
          id={"source-#{@row.skill_id}"}
          class="inline-flex h-[22px] items-center gap-1 rounded-full bg-page px-2 text-caption font-medium text-ink-2 ring-1 ring-line-strong ring-inset"
        >
          <.icon
            name={if(@row.custom?, do: "hero-sparkles", else: "hero-share")}
            class="size-3 text-muted"
          />
          {if @row.custom?, do: "New custom skill", else: "In the graph"}
        </span>
      </p>

      <.form id={@row.form.id} for={@row.form} phx-change="set_level">
        <input type="hidden" name={@row.form[:skill_id].name} value={@row.skill_id} />
        <span id={"target-label-#{@row.skill_id}"} class="sr-only">{@row.name} target level</span>
        <div
          id={"targets-#{@row.skill_id}"}
          role="radiogroup"
          aria-labelledby={"target-label-#{@row.skill_id}"}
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
              class="flex h-6 w-5 cursor-pointer items-center justify-center rounded-xs peer-focus-visible:outline-2 peer-focus-visible:outline-offset-1 peer-focus-visible:outline-ink"
            >
              <span class="sr-only">{n}, {Enum.at(@level_names, n - 1)}</span>
              <span
                aria-hidden="true"
                class={[
                  "block h-2 w-4 rounded-xs transition-colors duration-(--dur-fast)",
                  if(n <= @row.level, do: "bg-ink-2", else: "bg-line")
                ]}
              />
            </label>
          <% end %>
        </div>
        <p class="mt-0.5 text-caption text-muted">
          Target {@row.level} of 5, {Enum.at(@level_names, @row.level - 1)}
        </p>
      </.form>
    </div>
    <div class="mt-2">
      <.button
        id={"remove-#{@row.skill_id}"}
        type="button"
        variant="quiet"
        phx-click="remove"
        phx-value-id={@row.skill_id}
        aria-label={"Remove #{@row.name}"}
      >
        Remove
      </.button>
    </div>
    """
  end
end
