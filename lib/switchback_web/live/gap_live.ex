defmodule SwitchbackWeb.GapLive do
  @moduledoc "Gap analysis: the goal skills against the profile, with prerequisites added and custom skills."
  use SwitchbackWeb, :live_view

  alias Switchback.Coach
  alias Switchback.Coach.{SkipCheck, Walkthrough}
  alias Switchback.Learners
  alias Switchback.Paths
  alias Switchback.Planning.{Gap, Layout}
  alias Switchback.Skills
  alias SwitchbackWeb.{ActionError, Format, LevelLine, Params, SkillSearch, Undo}

  import SwitchbackWeb.GapComponents,
    only: [add_panel: 1, check_skips: 1, first_invalid: 1, page_head: 1, summary: 1]

  import SwitchbackWeb.PlanComponents, only: [load_error: 1, load_failed?: 1]
  import SwitchbackWeb.RouteRows
  import SwitchbackWeb.SessionComponents, only: [today_for: 2, today_link: 1]

  @default_level 3
  @custom_level 2
  @unavailable "That skill is not available."
  @not_saved "Could not save that. Nothing changed."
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
  on_mount SwitchbackWeb.ActionError

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket) do
      Paths.subscribe(socket.assigns.current_scope)
      Walkthrough.subscribe(transport_pid(socket))
    end

    socket =
      socket
      |> SkillSearch.init()
      |> assign(
        page_title: "Gap analysis",
        query: "",
        custom_open?: false,
        custom_form: custom_form(%{}),
        custom_errors: [],
        toast: nil,
        order: [],
        pinned: nil,
        missing_step: nil,
        show_unused?: false
      )
      |> load()

    {:ok, socket, layout: false}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    {pinned, missing} = Params.step_from_number(params["step"], numbers(socket.assigns.route))
    {:noreply, assign(socket, pinned: pinned, missing_step: missing)}
  end

  @impl true
  def handle_event("search", %{"add" => %{"q" => q}}, socket) do
    socket = SkillSearch.search(socket, q, socket.assigns.order)
    {:noreply, assign(socket, query: String.trim(q))}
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
      {:error, %Ecto.Changeset{}} -> {:noreply, ActionError.fail(socket, @not_saved)}
      _ -> {:noreply, ActionError.fail(socket, @unavailable)}
    end
  end

  def handle_event("pin", %{"id" => id}, socket) do
    pinned = socket.assigns.pinned

    with {:ok, id} <- Params.parse_id(id),
         number when is_integer(number) <- numbers(socket.assigns.route)[id] do
      to = if id == pinned, do: ~p"/gap", else: ~p"/gap?step=#{number}"
      {:noreply, push_patch(socket, to: to)}
    else
      _ -> {:noreply, socket}
    end
  end

  def handle_event("clear_pin", _params, socket), do: {:noreply, push_patch(socket, to: ~p"/gap")}

  def handle_event("toggle_unused", _params, socket),
    do: {:noreply, update(socket, :show_unused?, &(!&1))}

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
         |> push_event("sb:focus", %{to: first_invalid(custom_errors(changeset))})}

      {:error, _} ->
        {:noreply, ActionError.fail(socket, "That skill could not be saved.")}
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
       |> Undo.toast(text, {:restore_goal, skill_id, level})
       |> push_event("sb:focus", %{to: focus})}
    else
      {:error, %Ecto.Changeset{}} -> {:noreply, ActionError.fail(socket, @not_saved)}
      _ -> {:noreply, ActionError.fail(socket, "That skill is not in your goal.")}
    end
  end

  def handle_event("check_skips", _params, socket) do
    if socket.assigns.coach? and connected?(socket), do: SkipCheck.request(transport_pid(socket))
    {:noreply, socket}
  end

  def handle_event("clear_check", %{"id" => id}, socket) do
    scope = socket.assigns.current_scope

    with {:ok, skill_id} <- Params.parse_id(id),
         {:ok, check} <- Paths.clear_skip_check(scope, skill_id) do
      rows = socket.assigns.route.rows

      row = Enum.find(rows, &(&1.skill.skill_id == skill_id))
      name = if row, do: row.skill.name, else: "that skill"

      text =
        if row && row.helper,
          do: "Cleared the check on #{name}. Its skip is the generic estimate again.",
          else: "Cleared the check on #{name}."

      {:noreply, socket |> load() |> Undo.toast(text, {:restore_skip_check, check})}
    else
      _ -> {:noreply, ActionError.fail(socket, "Could not clear that check. Nothing changed.")}
    end
  end

  def handle_event("clear_check", _params, socket),
    do: {:noreply, ActionError.fail(socket, "Could not clear that check. Nothing changed.")}

  def handle_event("undo", _params, socket), do: Undo.undo(socket, &load/1)

  def handle_event("close_toast", _params, socket), do: {:noreply, assign(socket, toast: nil)}

  defp numbers(route), do: Map.new(route.rows, &{&1.skill.skill_id, &1.number})

  defp add_custom_to_goal(socket, skill) do
    scope = socket.assigns.current_scope

    case Learners.add_goal_skill(scope, %{skill_id: skill.id, target_level: @custom_level}) do
      {:ok, _row} ->
        socket = socket |> reset_search() |> assign(custom_open?: false) |> load()
        text = "Added #{skill.name}, a custom skill: #{round(skill.base_hours)} h."
        {:noreply, Undo.toast(socket, text, {:drop_goal, skill.id})}

      {:error, _} ->
        {:noreply, ActionError.fail(socket, "That skill could not be added to your goal.")}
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
    socket |> SkillSearch.clear() |> assign(query: "")
  end

  defp next_focus(order, removed) do
    index = Enum.find_index(order, &(&1 == removed)) || 0
    remaining = List.delete(order, removed)

    case Enum.at(remaining, index) || Enum.at(remaining, index - 1) do
      nil -> "#add-goal-skill-toggle"
      id -> "#remove-#{id}"
    end
  end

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
  def handle_info(:coach_run_ended, socket), do: {:noreply, load(socket)}
  def handle_info(:check_levels, socket), do: {:noreply, socket}

  defp load(socket) do
    scope = socket.assigns.current_scope
    goal = Learners.get_goal(scope)
    order = scope |> Learners.list_goal_skills() |> Enum.map(& &1.skill_id)
    profile = Learners.list_profile(scope)

    result = goal && Paths.current(scope)

    {plan, items} =
      case result do
        {:ok, plan} -> {plan, plan.gap_items}
        _ -> {nil, []}
      end

    layout =
      if plan,
        do: Paths.route(scope, plan),
        else: %Layout{rows: [], skipped: [], unused: [], saves: 0, hours: 0}

    marks = Layouts.stage_marks(Layouts.stage_facts(scope), :gap)

    assign(socket,
      goal: goal,
      marks: marks,
      today_info: today_for(scope, marks),
      plan: plan,
      route: layout,
      checks: Map.new(Learners.list_skip_checks(scope), &{&1.skill_id, &1}),
      coach?: Coach.status() == :ready,
      order: order,
      profile_total: length(profile),
      estimates: Enum.count(profile, &(not &1.confirmed)),
      counts: Gap.counts(items),
      split: Layout.known_split(layout),
      was: was(socket.assigns, plan),
      today: Switchback.Clock.today(),
      saved_hours: layout.saves,
      total_hours: plan && plan.total_hours,
      load_error?: load_failed?(result),
      nothing?: goal != nil and not load_failed?(result) and layout.rows == []
    )
  end

  # What the page showed before the last change that moved the hours; kept until the page is left.
  defp was(%{plan: %{total_hours: before} = prev, split: split}, %{total_hours: now})
       when before != now,
       do: %{hours: before, finish: prev.finish_date, known: known(split)}

  defp was(assigns, _plan), do: assigns[:was]

  defp known(split), do: split.at + split.part + split.carry

  defp finish_line(plan, scope, today) do
    finish = plan.finish_date && Format.weekday_date(plan.finish_date, today)
    minutes = scope.learner.minutes_per_day
    steps = length(plan.steps)

    [
      "#{Format.plural(steps, "step")}, #{plan.total_hours} h.",
      finish && "Finish #{finish} at #{minutes} minutes a day."
    ]
    |> Enum.filter(& &1)
    |> Enum.join(" ")
  end

  @impl true
  def render(assigns) do
    assigns =
      assign(assigns,
        kind_options: @kind_options,
        goal_noun: assigns.goal && Map.get(@goal_nouns, assigns.goal.kind, "goal")
      )

    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      socket={@socket}
      active={:gap}
      done={@marks.done}
      ribbon={@marks.ribbon}
      goal={@goal}
      hero="your route"
    >
      <.focus_listener />
      <.load_error :if={@load_error?} />
      <.chapter>
        <.page_head
          :if={@goal}
          goal_noun={@goal_noun}
          counts={@counts}
          saved={@saved_hours}
          estimates={@estimates}
        />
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
          <.today_link
            :if={@goal && @plan && !@nothing? && @marks.ribbon == :progress}
            today={@today_info}
            date={@today}
            minutes={@current_scope.learner.minutes_per_day}
          />
          <.continue_field
            :if={@goal && @plan && !@nothing? && @marks.ribbon != :progress}
            title="Next: your learning path"
            meta={finish_line(@plan, @current_scope, @today)}
          >
            <.button id="to-path" navigate={~p"/path"} variant="go">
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

      <.toast :if={@toast} id="gap-toast" on_undo="undo" on_close="close_toast">
        {@toast.text}
      </.toast>

      <.summary
        :if={@goal && @plan && !@nothing?}
        split={@split}
        hours={@plan.total_hours}
        sessions={@plan.total_sessions}
        finish={@plan.finish_date}
        today={@today}
        was={@was}
      />

      <div :if={@goal} id="route-rows-slot" class="mt-5">
        <.card aria-labelledby="route-title">
          <.action_error id="gap-action-error" message={@action_error} />
          <.card_head id="route-title" title="Your route">
            <LevelLine.family_key id="gap-key" learn />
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
              <.check_skips :if={@plan && !@nothing?} coach?={@coach?} />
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

          <p
            :if={@missing_step}
            id="step-missing"
            role="status"
            class="px-5 pb-3 text-small text-ink-2"
          >
            No step {@missing_step}
          </p>

          <.route_rows
            layout={@route}
            pinned={@pinned}
            show_unused?={@show_unused?}
            checks={@checks}
            today={@today}
          />
        </.card>
      </div>
    </Layouts.app>
    """
  end
end
