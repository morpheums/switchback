defmodule SwitchbackWeb.GapLive do
  @moduledoc "Gap analysis: the goal skills against the profile, with prerequisites added and custom skills."
  use SwitchbackWeb, :live_view

  alias Switchback.Learners
  alias Switchback.Paths
  alias Switchback.Skills
  alias SwitchbackWeb.Params

  @level_names ~w(Novice Beginner Working Strong Expert)
  @default_level 3
  @custom_level 2
  @unavailable "That skill is not available."
  @kind_options [
    {"Language", "language"},
    {"Framework", "framework"},
    {"Tool", "tool"},
    {"Practice", "practice"},
    {"Platform", "platform"}
  ]
  @goal_nouns %{role: "role", project: "project", stack: "stack"}
  @field_messages %{
    name: "Give the skill a name",
    kind: "Choose what kind of skill it is",
    base_hours: "Enter the hours to learn it, from 1 to 500"
  }

  on_mount {SwitchbackWeb.LearnerAuth, :require_scope}

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket), do: Paths.subscribe(socket.assigns.current_scope)

    socket =
      socket
      |> stream_configure(:rows, dom_id: &"gap-row-#{&1.skill_id}")
      |> stream_configure(:results, dom_id: &"search-result-#{&1.id}")
      |> stream(:results, [])
      |> assign(
        page_title: "Gap analysis",
        add_form: add_form(""),
        query: "",
        results?: false,
        searched?: false,
        custom_open?: false,
        custom_form: custom_form(%{}),
        custom_errors: [],
        toast: nil,
        order: []
      )
      |> load()

    {:ok, socket, layout: false}
  end

  @impl true
  def handle_event("search", %{"add" => %{"q" => q}}, socket) do
    held = MapSet.new(socket.assigns.order)
    results = q |> Skills.search() |> Enum.reject(&MapSet.member?(held, &1.id))

    {:noreply,
     socket
     |> assign(
       add_form: add_form(q),
       query: String.trim(q),
       results?: results != [],
       searched?: String.trim(q) != ""
     )
     |> stream(:results, results, reset: true)}
  end

  def handle_event("add_result", %{"id" => id}, socket) do
    scope = socket.assigns.current_scope

    with {:ok, skill_id} <- Params.parse_id(id),
         {:ok, skill} <- Skills.fetch_skill(scope, skill_id),
         false <- skill.id in socket.assigns.order,
         {:ok, _row} <-
           Learners.add_goal_skill(scope, %{skill_id: skill.id, target_level: @default_level}) do
      {:noreply, socket |> reset_search() |> load()}
    else
      true -> {:noreply, put_flash(socket, :info, "That skill is already in your goal.")}
      _ -> {:noreply, put_flash(socket, :error, @unavailable)}
    end
  end

  def handle_event("open_custom", _params, socket) do
    form = custom_form(%{"name" => socket.assigns.query, "kind" => "", "base_hours" => ""})
    {:noreply, assign(socket, custom_open?: true, custom_form: form, custom_errors: [])}
  end

  def handle_event("cancel_custom", _params, socket) do
    {:noreply, assign(socket, custom_open?: false, custom_errors: [])}
  end

  def handle_event("change_custom", %{"custom" => params}, socket) do
    {:noreply, assign(socket, custom_form: custom_form(params))}
  end

  def handle_event("add_custom", %{"custom" => params}, socket) do
    scope = socket.assigns.current_scope

    attrs = %{
      name: params |> Map.get("name", "") |> String.trim(),
      kind: Map.get(params, "kind"),
      base_hours: Map.get(params, "base_hours")
    }

    case own_custom_outside_goal(socket, attrs.name) ||
           Skills.create_custom_skill(scope, attrs) do
      %Skills.Skill{} = skill ->
        add_custom_to_goal(socket, skill)

      {:ok, skill} ->
        add_custom_to_goal(socket, skill)

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply,
         socket
         |> assign(custom_form: custom_form(params), custom_errors: custom_errors(changeset))
         |> push_event("sb:focus", %{to: "#custom-errors"})}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "That skill could not be saved.")}
    end
  end

  def handle_event("remove", %{"id" => id}, socket) do
    scope = socket.assigns.current_scope

    with {:ok, skill_id} <- Params.parse_id(id),
         %{target_level: level, skill: skill} <-
           Enum.find(Learners.list_goal_skills(scope), &(&1.skill_id == skill_id)),
         {:ok, _row} <- Learners.remove_goal_skill(scope, skill_id) do
      focus = next_focus(socket.assigns.order, skill_id)
      socket = load(socket)
      text = "Removed #{skill.name} from the goal. #{socket.assigns.total_hours} h in all now."

      {:noreply,
       socket
       |> assign(toast: %{text: text, undo: {:restore, skill_id, level}})
       |> push_event("sb:focus", %{to: focus})}
    else
      _ -> {:noreply, put_flash(socket, :error, "That skill is not in your goal.")}
    end
  end

  def handle_event("undo", _params, %{assigns: %{toast: %{undo: undo}}} = socket) do
    scope = socket.assigns.current_scope

    case undo do
      {:restore, skill_id, level} ->
        Learners.add_goal_skill(scope, %{skill_id: skill_id, target_level: level})

      {:drop, skill_id} ->
        Learners.remove_goal_skill(scope, skill_id)
    end

    {:noreply, socket |> assign(toast: nil) |> load()}
  end

  def handle_event("undo", _params, socket), do: {:noreply, socket}

  def handle_event("close_toast", _params, socket), do: {:noreply, assign(socket, toast: nil)}

  defp add_custom_to_goal(socket, skill) do
    scope = socket.assigns.current_scope

    case Learners.add_goal_skill(scope, %{skill_id: skill.id, target_level: @custom_level}) do
      {:ok, _row} ->
        socket = socket |> reset_search() |> assign(custom_open?: false) |> load()
        text = "Added #{skill.name}, a custom skill: #{round(skill.base_hours)} h."
        {:noreply, assign(socket, toast: %{text: text, undo: {:drop, skill.id}})}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "That skill could not be added to your goal.")}
    end
  end

  # Search lists only kit skills, so an undone custom skill is reachable again only by its name.
  defp own_custom_outside_goal(socket, name) do
    wanted = String.downcase(name)

    socket.assigns.current_scope
    |> Skills.list_custom_skills()
    |> Enum.find(&(String.downcase(&1.name) == wanted and &1.id not in socket.assigns.order))
  end

  defp reset_search(socket) do
    socket
    |> assign(add_form: add_form(""), query: "", results?: false, searched?: false)
    |> stream(:results, [], reset: true)
  end

  defp next_focus(order, removed) do
    index = Enum.find_index(order, &(&1 == removed)) || 0
    remaining = List.delete(order, removed)

    case Enum.at(remaining, index) || Enum.at(remaining, index - 1) do
      nil -> "#add-goal-skill-toggle"
      id -> "#remove-#{id}"
    end
  end

  defp add_form(q), do: to_form(%{"q" => q}, as: :add)
  defp custom_form(params), do: to_form(params, as: :custom)

  # One message per field, in form order; a duplicate or unusable slug is reported on the name.
  defp custom_errors(changeset) do
    failed = changeset.errors |> Keyword.keys() |> MapSet.new()
    failed = if :slug in failed, do: MapSet.put(failed, :name), else: failed

    for field <- [:name, :kind, :base_hours], field in failed do
      {field, slug_message(changeset, field) || @field_messages[field]}
    end
  end

  defp slug_message(changeset, :name) do
    case Keyword.get(changeset.errors, :slug) do
      {_msg, opts} ->
        if opts[:constraint] == :unique, do: "You already have a skill with that name"

      nil ->
        nil
    end
  end

  defp slug_message(_changeset, _field), do: nil

  @impl true
  def handle_info({:plan_changed, _version}, socket), do: {:noreply, load(socket)}

  defp load(socket) do
    scope = socket.assigns.current_scope
    goal = Learners.get_goal(scope)
    custom = scope |> Skills.list_custom_skills() |> Map.new(&{&1.id, &1})
    order = scope |> Learners.list_goal_skills() |> Enum.map(& &1.skill_id)
    profile_total = scope |> Learners.list_profile() |> length()

    {plan, items} =
      case goal && Paths.current(scope) do
        {:ok, plan} -> {plan, plan.gap_items}
        _ -> {nil, []}
      end

    {held, learn} = Enum.split_with(items, &(&1.status == :held))
    rows = Enum.map(learn, &build_row(&1, plan, custom))

    socket
    |> assign(
      goal: goal,
      plan: plan,
      order: order,
      profile_total: profile_total,
      counts: counts(items),
      saved_hours: saved_hours(plan, learn),
      total_hours: plan && plan.total_hours,
      held: Enum.map(held, &%{skill_id: &1.skill_id, name: &1.skill_name, level: &1.held_level}),
      nothing?: goal != nil and learn == []
    )
    |> stream(:rows, rows, reset: true)
  end

  defp build_row(item, plan, custom) do
    %{
      skill_id: item.skill_id,
      name: item.skill_name,
      status: item.status,
      auto?: item.auto_added,
      reason: item.reason,
      have: item.held_level,
      need: item.target_level,
      hours: plan.estimates[item.skill_id] && plan.estimates[item.skill_id].total,
      custom: custom[item.skill_id]
    }
  end

  defp counts(items) do
    by = Enum.frequencies_by(items, & &1.status)

    %{
      total: length(items),
      held: by[:held] || 0,
      partial: by[:partial] || 0,
      new: by[:missing] || 0
    }
  end

  defp saved_hours(nil, _learn), do: 0

  defp saved_hours(plan, learn) do
    for item <- learn, credit = plan.estimates[item.skill_id].credit, reduce: 0 do
      acc -> acc + credit.hours
    end
  end

  defp gap_path(path),
    do: Phoenix.VerifiedRoutes.unverified_path(SwitchbackWeb.Endpoint, SwitchbackWeb.Router, path)

  defp finish_line(plan, scope) do
    finish = plan.finish_date && Calendar.strftime(plan.finish_date, "%a %-d %b %Y")
    minutes = scope.learner.minutes_per_day
    steps = length(plan.steps)

    [
      "#{steps} #{if steps == 1, do: "step", else: "steps"}, #{plan.total_hours} h.",
      finish && "Finish #{finish} at #{minutes} minutes a day."
    ]
    |> Enum.filter(& &1)
    |> Enum.join(" ")
  end

  @impl true
  def render(assigns) do
    assigns =
      assign(assigns,
        level_names: @level_names,
        kind_options: @kind_options,
        goal_noun: assigns.goal && Map.get(@goal_nouns, assigns.goal.kind, "goal")
      )

    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      socket={@socket}
      active={:gap}
      done={[:profile]}
      ribbon={:path}
      goal={@goal}
      hero="your route"
    >
      <.focus_listener />
      <.chapter>
        <.page_head :if={@goal} goal_noun={@goal_noun} counts={@counts} saved={@saved_hours} />
        <div :if={!@goal}>
          <h1
            id="gap-heading"
            class="scroll-mt-20 text-(length:--text-page) leading-[1.1] font-heavy tracking-page"
          >
            Gap analysis
          </h1>
          <p id="gap-no-goal" class="mt-2.5 max-w-[54ch] text-lead text-ink-2">
            No goal yet. Set one to see what you need.
          </p>
        </div>
        <:field>
          <.continue_field
            :if={!@goal}
            title="Next: choose a goal"
            meta={"Gap analysis compares a goal with your #{@profile_total} skills."}
          >
            <.button id="to-goal" navigate={~p"/goal"} variant="go">
              Set a goal <.icon name="hero-arrow-right" class="size-3.5" />
            </.button>
          </.continue_field>
          <.continue_field
            :if={@goal && !@nothing?}
            title="Next: your learning path"
            meta={finish_line(@plan, @current_scope)}
          >
            <.button id="to-path" navigate={gap_path("/path")} variant="go">
              Open Learning path <.icon name="hero-arrow-right" class="size-3.5" />
            </.button>
          </.continue_field>
          <.continue_field
            :if={@goal && @nothing?}
            title="First: raise a target"
            meta="Raise a target or add a skill on Goal to get a path."
          >
            <.button id="to-goal" navigate={~p"/goal"} variant="go">
              Back to Goal <.icon name="hero-arrow-right" class="size-3.5" />
            </.button>
          </.continue_field>
        </:field>
      </.chapter>

      <div id="toast-host" role="status" class="min-h-0">
        <.toast :if={@toast} text={@toast.text} />
      </div>

      <div :if={@goal} id="route-rows-slot">
        <.card aria-labelledby="route-title">
          <.card_head id="route-title" title="Your route">
            <:tools>
              <.button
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

          <.add_panel
            add_form={@add_form}
            query={@query}
            searched?={@searched?}
            results?={@results?}
            results={@streams.results}
            custom_open?={@custom_open?}
            custom_form={@custom_form}
            custom_errors={@custom_errors}
            kind_options={@kind_options}
          />

          <p :if={@nothing?} id="gap-nothing" class="px-5 pb-4 text-ink-2">
            You already meet the goal: nothing to learn.
          </p>

          <div class="overflow-x-auto px-5 pb-4.5">
            <table
              id="gap-table"
              hidden={@nothing?}
              class="w-full min-w-190 table-fixed border-collapse text-small"
            >
              <caption class="sr-only">
                Each skill still to learn: the level you have against the level you need, why it is here, and the hours.
              </caption>
              <colgroup>
                <col style="width: 28%" />
                <col style="width: 112px" />
                <col style="width: 168px" />
                <col />
                <col style="width: 72px" />
                <col style="width: 48px" />
              </colgroup>
              <thead>
                <tr class="text-caption font-label text-muted">
                  <th scope="col" class={[th(), "text-left"]}>Skill</th>
                  <th scope="col" class={[th(), "text-left"]}>Status</th>
                  <th scope="col" class={[th(), "text-left"]}>Have → need</th>
                  <th scope="col" class={[th(), "text-left"]}>Why it is here</th>
                  <th scope="col" class={[th(), "text-right"]}>Time</th>
                  <th scope="col" class={th()}><span class="sr-only">Remove</span></th>
                </tr>
              </thead>
              <tbody id="gap-rows" phx-update="stream">
                <.gap_row :for={{dom_id, row} <- @streams.rows} id={dom_id} row={row} />
              </tbody>
            </table>
            <p
              :if={@held != []}
              id="held-skills"
              class="flex flex-wrap items-center gap-x-2 gap-y-1 pt-3 text-small text-muted"
            >
              <.icon name="hero-check-circle-micro" class="size-4 text-target-ink" />
              Already at target, skipped:
              <span :for={skill <- @held} id={"held-#{skill.skill_id}"} class="text-ink-2">
                {skill.name}
                <b class="font-semibold text-ink"><span class="sr-only">level </span>{skill.level}</b>
              </span>
            </p>
          </div>
        </.card>
      </div>
    </Layouts.app>
    """
  end

  defp th, do: "h-8.5 truncate border-b border-line-strong px-3"
  defp td, do: "h-12 truncate border-b border-line px-3 align-middle whitespace-nowrap"

  attr :goal_noun, :string, required: true
  attr :counts, :map, required: true
  attr :saved, :integer, required: true

  defp page_head(assigns) do
    ~H"""
    <h1
      id="gap-heading"
      class="scroll-mt-20 text-(length:--text-page) leading-[1.1] font-heavy tracking-page"
    >
      Gap analysis
    </h1>
    <p id="gap-lede" class="mt-2.5 max-w-[54ch] text-lead text-ink-2">
      The {@goal_noun} needs <b class="font-semibold text-ink">{@counts.total} {skills(@counts.total)}</b>.
      You already have <b class="font-semibold text-ink">{@counts.held}</b>,
      <b class="font-semibold text-ink">{@counts.partial}</b>
      {if @counts.partial == 1, do: "is", else: "are"} part-way, and <b class="font-semibold text-ink">{@counts.new} {if @counts.new == 1, do: "is", else: "are"} new</b>.
      <span :if={@saved > 0}>
        What you know trims <b class="font-semibold text-target-ink">{@saved} h</b> from the path.
      </span>
    </p>
    """
  end

  defp skills(1), do: "skill"
  defp skills(_), do: "skills"

  attr :text, :string, required: true

  defp toast(assigns) do
    ~H"""
    <div
      id="gap-toast"
      class="flex flex-wrap items-center gap-x-3 gap-y-2 rounded-lg border border-line-strong bg-page px-4 py-2.5 text-small shadow-pop"
    >
      <.icon name="hero-check-circle" class="size-5 shrink-0 text-target-ink" />
      <p class="min-w-0 flex-1">{@text}</p>
      <.button id="undo-toast" type="button" variant="small" phx-click="undo">Undo</.button>
      <.button
        id="close-toast"
        type="button"
        variant="icon"
        phx-click="close_toast"
        aria-label="Close"
      >
        <.icon name="hero-x-mark-micro" class="size-4" />
      </.button>
    </div>
    """
  end

  attr :add_form, :any, required: true
  attr :query, :string, required: true
  attr :searched?, :boolean, required: true
  attr :results?, :boolean, required: true
  attr :results, :any, required: true
  attr :custom_open?, :boolean, required: true
  attr :custom_form, :any, required: true
  attr :custom_errors, :list, required: true
  attr :kind_options, :list, required: true

  defp add_panel(assigns) do
    ~H"""
    <div id="add-goal-skill-panel" hidden class="mx-5 mb-3.5 rounded-md bg-sunken px-4 py-3.5">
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
          class={input_class()}
        />
      </.form>
      <ul
        id="search-results"
        phx-update="stream"
        aria-label="Matching skills"
        class={["mt-2 flex flex-wrap gap-2", !@results? && "hidden"]}
      >
        <li :for={{dom_id, skill} <- @results} id={dom_id}>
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
      <p :if={@searched? and not @results?} id="search-empty" class="mt-1.5 text-small text-muted">
        Nothing in the graph matches. The last option adds it as a custom skill, which only you see.
      </p>
      <.button
        :if={@searched? and !@custom_open?}
        id="add-custom-option"
        type="button"
        variant="small"
        class="mt-2"
        phx-click="open_custom"
      >
        <.icon name="hero-plus-micro" class="size-3" /> Add “{@query}” as a custom skill
      </.button>

      <.custom_skill_form
        :if={@custom_open?}
        form={@custom_form}
        errors={@custom_errors}
        kind_options={@kind_options}
      />
    </div>
    """
  end

  attr :form, :any, required: true
  attr :errors, :list, required: true
  attr :kind_options, :list, required: true

  defp custom_skill_form(assigns) do
    assigns = assign(assigns, failed: Keyword.keys(assigns.errors))

    ~H"""
    <.form
      id="custom-skill-form"
      for={@form}
      phx-change="change_custom"
      phx-submit="add_custom"
      class="mt-3 grid gap-3"
    >
      <div
        :if={@errors != []}
        id="custom-errors"
        role="alert"
        tabindex="-1"
        aria-labelledby="custom-errors-title"
        class="flex gap-2.5 rounded-md border-[1.5px] border-danger bg-page px-3.5 py-3 text-small"
      >
        <.icon name="hero-exclamation-circle" class="mt-0.5 size-4 shrink-0 text-danger" />
        <div>
          <h3 id="custom-errors-title" class="font-semibold text-danger">
            {length(@errors)} {if length(@errors) == 1, do: "thing", else: "things"} to fix
          </h3>
          <ul class="mt-1 list-none">
            <li :for={{field, message} <- @errors}>
              <a href={"##{field_id(field)}"} class="text-ink underline underline-offset-3">
                {message}
              </a>
            </li>
          </ul>
        </div>
      </div>

      <h3 class="text-base font-semibold">New custom skill</h3>
      <div class="grid grid-cols-3 gap-3 max-[760px]:grid-cols-1">
        <.custom_field id="custom-name" label="Name" field={:name} errors={@errors}>
          <input
            id="custom-name"
            type="text"
            name={@form[:name].name}
            value={@form[:name].value}
            maxlength="120"
            aria-invalid={:name in @failed && "true"}
            aria-describedby={:name in @failed && "custom-name-error"}
            class={input_class()}
          />
        </.custom_field>
        <.custom_field id="custom-kind" label="Kind" field={:kind} errors={@errors}>
          <select
            id="custom-kind"
            name={@form[:kind].name}
            aria-invalid={:kind in @failed && "true"}
            aria-describedby={:kind in @failed && "custom-kind-error"}
            class={input_class()}
          >
            <option value="" selected={@form[:kind].value in [nil, ""]}>Choose…</option>
            <option
              :for={{label, value} <- @kind_options}
              value={value}
              selected={@form[:kind].value == value}
            >
              {label}
            </option>
          </select>
        </.custom_field>
        <.custom_field
          id="custom-base-hours"
          label="Hours to learn it"
          field={:base_hours}
          errors={@errors}
          help="From zero to a working level."
        >
          <input
            id="custom-base-hours"
            type="text"
            inputmode="decimal"
            name={@form[:base_hours].name}
            value={@form[:base_hours].value}
            aria-invalid={:base_hours in @failed && "true"}
            aria-describedby={
              if(:base_hours in @failed,
                do: "custom-base-hours-error custom-base-hours-help",
                else: "custom-base-hours-help"
              )
            }
            class={[input_class(), "text-right tabular-nums"]}
          />
        </.custom_field>
      </div>
      <div class="flex flex-wrap items-center gap-2">
        <.button id="custom-submit" type="submit" variant="default">
          Add {@form[:name].value |> to_string() |> String.trim() |> name_or("skill")}
        </.button>
        <.button id="custom-cancel" type="button" variant="quiet" phx-click="cancel_custom">
          Cancel
        </.button>
      </div>
    </.form>
    """
  end

  attr :id, :string, required: true
  attr :label, :string, required: true
  attr :field, :atom, required: true
  attr :errors, :list, required: true
  attr :help, :string, default: nil
  slot :inner_block, required: true

  defp custom_field(assigns) do
    assigns = assign(assigns, message: assigns.errors[assigns.field])

    ~H"""
    <div class="flex flex-col gap-1">
      <label for={@id} class="text-caption font-label text-muted">{@label}</label>
      {render_slot(@inner_block)}
      <p :if={@message} id={"#{@id}-error"} class="flex items-start gap-1.5 text-small text-danger">
        <.icon name="hero-exclamation-circle" class="mt-0.5 size-4 shrink-0" />
        <span>{@message}.</span>
      </p>
      <p :if={@help} id={"#{@id}-help"} class="text-caption text-muted">{@help}</p>
    </div>
    """
  end

  defp field_id(:base_hours), do: "custom-base-hours"
  defp field_id(field), do: "custom-#{field}"

  defp name_or("", fallback), do: fallback
  defp name_or(name, _fallback), do: name

  defp input_class do
    "block h-9 w-full rounded-md border border-line-strong bg-page px-3 text-ink placeholder:text-muted hover:border-muted focus:border-ink-2 focus:shadow-input-focus focus:outline-none aria-[invalid=true]:border-[1.5px] aria-[invalid=true]:border-danger"
  end

  attr :id, :string, required: true
  attr :row, :map, required: true

  defp gap_row(assigns) do
    ~H"""
    <tr id={@id} data-status={@row.status} data-auto={to_string(@row.auto?)}>
      <th scope="row" class={[td(), "text-left font-normal"]}>
        <span class="flex items-center gap-2">
          <.glyph skill_id={@row.skill_id} custom={@row.custom} />
          <span class="truncate text-base font-semibold text-ink" title={@row.name}>{@row.name}</span>
          <span
            :if={@row.custom}
            id={"custom-chip-#{@row.skill_id}"}
            class="inline-flex h-5.5 shrink-0 items-center rounded-full bg-page px-2 text-caption font-label text-ink-2 shadow-[inset_0_0_0_1px_var(--color-line-strong)]"
          >
            Custom<span class="sr-only"> skill</span>
          </span>
        </span>
      </th>
      <td class={[td(), "text-ink-2"]}>
        {if @row.status == :partial, do: "Part-way", else: "New"}
      </td>
      <td class={td()}>
        <span class="inline-flex items-center gap-2.5">
          <span aria-hidden="true" class="inline-flex gap-0.5">
            <span :for={n <- 1..5} class={[cell_base(), cell_tone(n, @row.have, @row.need)]} />
          </span>
          <span aria-hidden="true" class="text-ink-2 tabular-nums">{@row.have} → {@row.need}</span>
          <span class="sr-only">level {@row.have} of target {@row.need}</span>
        </span>
      </td>
      <td id={"reason-#{@row.skill_id}"} class={[td(), "text-ink-2"]}>
        <%= if @row.reason do %>
          {@row.reason}
        <% else %>
          <span aria-hidden="true" class="text-muted">—</span><span class="sr-only">In your goal</span>
        <% end %>
      </td>
      <td class={[td(), "text-right tabular-nums"]}>
        <%= if @row.hours do %>
          {@row.hours} h
        <% else %>
          <span aria-hidden="true" class="text-muted">—</span><span class="sr-only">No time</span>
        <% end %>
      </td>
      <td class={[td(), "pr-1 pl-2 text-right"]}>
        <.button
          :if={!@row.auto?}
          id={"remove-#{@row.skill_id}"}
          type="button"
          variant="icon"
          phx-click="remove"
          phx-value-id={@row.skill_id}
          aria-label={"Remove #{@row.name} from the goal"}
        >
          <.icon name="hero-x-mark-micro" class="size-4" />
        </.button>
      </td>
    </tr>
    """
  end

  defp cell_base, do: "block h-2 w-3.5 rounded-[2px]"

  defp cell_tone(n, have, _need) when n <= have, do: "bg-ink-2"
  defp cell_tone(n, _have, need) when n <= need, do: "bg-primary-soft"
  defp cell_tone(_n, _have, _need), do: "bg-line"

  attr :skill_id, :integer, required: true
  attr :custom, :any, required: true

  # A custom skill has no brand mark, so it always takes the concept glyph.
  defp glyph(%{custom: nil} = assigns),
    do: ~H|<span aria-hidden="true" class="size-4 shrink-0" />|

  defp glyph(assigns) do
    ~H"""
    <span
      id={"glyph-#{@skill_id}"}
      data-kind={@custom.kind}
      aria-hidden="true"
      class="grid size-4 shrink-0 place-items-center text-muted"
    >
      <.icon name="hero-light-bulb" class="size-4" />
    </span>
    """
  end
end
