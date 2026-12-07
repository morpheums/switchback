defmodule SwitchbackWeb.ProfileLive do
  @moduledoc "Skill profile: one table of what you know, by family, with evidence and Confirm on request (UX-51, UX-16, UX-17, UX-31)."
  use SwitchbackWeb, :live_view

  alias Switchback.{Coach, Intake, Learners}
  alias Switchback.Coach.Walkthrough
  alias Switchback.Learners.Scope
  alias Switchback.Skills
  alias Switchback.Skills.Skill
  alias SwitchbackWeb.ActionError
  alias SwitchbackWeb.Params
  alias SwitchbackWeb.Undo

  import SwitchbackWeb.SessionComponents, only: [today_for: 2, today_link: 1]

  @kinds Skill.kinds()
  @family_names %{
    language: "Languages",
    framework: "Frameworks",
    tool: "Tools",
    practice: "Practices",
    platform: "Platforms"
  }
  @rubric Skills.level_rubric()
  @rubric_note Skills.level_rubric_note()
  @level_names Skills.level_names()
  @sources %{
    manual: {"By hand", "hero-hand-raised"},
    github: {"GitHub", nil},
    cv: {"CV", "hero-document-text"},
    answer: {"Your answer", "hero-chat-bubble-left"},
    coach: {"AI coach", "hero-sparkles"}
  }

  on_mount {SwitchbackWeb.LearnerAuth, :require_scope}
  on_mount SwitchbackWeb.ActionError

  @unavailable "That skill is not available."
  @not_held "That skill is not in your profile."

  @impl true
  def mount(params, _session, socket) do
    if connected?(socket), do: Walkthrough.subscribe(transport_pid(socket))

    socket =
      Enum.reduce(@kinds, socket, fn kind, acc ->
        stream_configure(acc, kind, dom_id: & &1.dom)
      end)

    socket =
      socket
      |> stream_configure(:results, dom_id: &"search-result-#{&1.id}")
      |> stream(:results, [])
      |> stream_configure(:import_repos, dom_id: &"import-repo-#{&1.name}")
      |> stream(:import_repos, [])
      |> assign(
        import: nil,
        import_error: nil,
        import_done: nil,
        import_problem: nil,
        import_name: ""
      )
      |> assign(
        page_title: "Skill profile",
        coach?: Coach.status() == :ready,
        blank_form: to_form(%{}),
        add_form: add_form("", []),
        add_open?: params["add"] == "1",
        results?: false,
        searched?: false,
        goal: Learners.get_goal(socket.assigns.current_scope),
        open_id: nil,
        row_errors: %{},
        toast: nil,
        order: []
      )
      |> load(reset: true)

    {:ok, socket, layout: false}
  end

  @impl true
  def handle_event("import_change", %{"username" => name}, socket),
    do: {:noreply, socket |> assign(import_name: name, import_error: nil) |> put_github_open()}

  def handle_event("import_submit", _params, %{assigns: %{import: %{}}} = socket),
    do: {:noreply, socket}

  def handle_event("import_submit", %{"username" => name}, socket) do
    case String.trim(name) do
      "" ->
        {:noreply,
         socket
         |> assign(import_error: %{message: "Type a GitHub username first.", field?: true})
         |> put_github_open()}

      name ->
        {:noreply, start_import(socket, name)}
    end
  end

  def handle_event("search", %{"add" => %{"q" => q}}, socket) do
    results = search(socket, q)

    {:noreply,
     socket
     |> assign(
       add_form: add_form(q, []),
       results?: results != [],
       searched?: String.trim(q) != ""
     )
     |> stream(:results, results, reset: true)}
  end

  def handle_event("add", %{"add" => %{"q" => q}}, socket) do
    case search(socket, q) do
      [skill | _] ->
        {:noreply, add_skill(socket, skill)}

      [] ->
        {:noreply, assign(socket, add_form: add_form(q, q: {"No skill matches that name", []}))}
    end
  end

  def handle_event("add_result", %{"id" => id}, socket) do
    case fetch_skill(socket, id) do
      {:ok, skill} -> {:noreply, add_skill(socket, skill)}
      _ -> {:noreply, ActionError.fail(socket, @unavailable)}
    end
  end

  def handle_event("toggle", %{"id" => id}, socket) do
    case Params.parse_id(id) do
      {:ok, skill_id} ->
        previous = socket.assigns.open_id
        open_id = if previous == skill_id, do: nil, else: skill_id

        {:noreply,
         socket
         |> assign(open_id: open_id)
         |> load(only: Enum.reject([previous, skill_id], &is_nil/1))}

      :error ->
        {:noreply, ActionError.fail(socket, @not_held)}
    end
  end

  def handle_event("edit_levels", _params, %{assigns: %{first_inferred: id}} = socket)
      when is_integer(id) do
    previous = socket.assigns.open_id

    {:noreply,
     socket
     |> assign(open_id: id)
     |> load(only: Enum.reject([previous, id], &is_nil/1))
     |> push_event("sb:focus", %{to: "#levels-#{id}"})}
  end

  def handle_event("edit_levels", _params, socket), do: {:noreply, socket}

  def handle_event("update_row", %{"row" => params}, socket) do
    scope = socket.assigns.current_scope

    with {:ok, skill_id} <- Params.parse_id(params["skill_id"]),
         attrs = %{skill_id: skill_id, level: params["level"], years: params["years"]},
         {:ok, _row} <- write_row(scope, skill_id, attrs) do
      {:noreply,
       socket
       |> assign(row_errors: Map.delete(socket.assigns.row_errors, skill_id))
       |> load(only: [skill_id])}
    else
      {:invalid, skill_id, errors} ->
        {:noreply,
         socket
         |> assign(
           open_id: skill_id,
           row_errors: Map.put(socket.assigns.row_errors, skill_id, errors)
         )
         |> load(only: [skill_id])
         |> push_event("sb:focus", %{to: first_invalid(skill_id, errors)})}

      _ ->
        {:noreply, ActionError.fail(socket, "That level or number of years was not valid.")}
    end
  end

  def handle_event("confirm", %{"id" => id}, socket) do
    scope = socket.assigns.current_scope

    with {:ok, skill_id} <- Params.parse_id(id),
         {:ok, _row} <- Learners.confirm_profile_skill(scope, skill_id) do
      {:noreply,
       socket |> load(only: [skill_id]) |> push_event("sb:focus", %{to: "#toggle-#{skill_id}"})}
    else
      _ -> {:noreply, ActionError.fail(socket, @not_held)}
    end
  end

  def handle_event("check_levels", _params, socket) do
    if socket.assigns.coach? and socket.assigns.unconfirmed > 0 and connected?(socket),
      do: Walkthrough.request(transport_pid(socket))

    {:noreply, socket}
  end

  def handle_event("confirm_all", _params, socket) do
    Learners.confirm_all(socket.assigns.current_scope)
    {:noreply, load(socket, reset: true)}
  end

  def handle_event("remove", %{"id" => id}, socket) do
    scope = socket.assigns.current_scope

    with {:ok, skill_id} <- Params.parse_id(id),
         %{skill: skill} <- Enum.find(Learners.list_profile(scope), &(&1.skill_id == skill_id)),
         {:ok, row} <- Learners.remove_profile_skill(scope, skill_id) do
      target = next_focus(socket.assigns.order, skill_id)

      {:noreply,
       socket
       |> assign(
         open_id: if(socket.assigns.open_id == skill_id, do: nil, else: socket.assigns.open_id)
       )
       |> load(reset: true)
       |> Undo.toast("Removed #{skill.name} from your profile.", {:restore_profile, row})
       |> push_event("sb:focus", %{to: target})}
    else
      _ -> {:noreply, ActionError.fail(socket, @not_held)}
    end
  end

  def handle_event("undo", _params, socket), do: Undo.undo(socket, &load(&1, reset: true))

  def handle_event("close_toast", _params, socket), do: {:noreply, assign(socket, toast: nil)}

  @impl true
  def handle_info({:import_repo, ref, report}, %{assigns: %{import: %{ref: ref} = run}} = socket) do
    run = %{run | read: run.read + if(report.status == :ok, do: 1, else: 0)}
    run = %{run | skipped: run.skipped + if(report.status == :ok, do: 0, else: 1)}
    {:noreply, socket |> assign(import: run) |> stream_insert(:import_repos, report)}
  end

  def handle_info({:import_total, ref, total}, %{assigns: %{import: %{ref: ref} = run}} = socket),
    do: {:noreply, assign(socket, import: %{run | total: total})}

  def handle_info({:import_total, _ref, _total}, socket), do: {:noreply, socket}

  def handle_info(:coach_run_ended, socket), do: {:noreply, load(socket, reset: true)}

  def handle_info(:check_levels, socket), do: {:noreply, socket}

  def handle_info({:import_repo, _ref, _report}, socket), do: {:noreply, socket}

  @impl true
  def handle_async(:import, {:ok, {:ok, summary}}, socket) do
    {:noreply,
     socket
     |> assign(
       import: nil,
       import_done: Map.put(summary, :skipped_reasons, skipped_reasons(summary.repos)),
       import_problem: Intake.problem_text(summary),
       current_scope: Scope.for_learner(summary.learner)
     )
     |> load(reset: true)}
  end

  def handle_async(:import, {:ok, {:error, reason}}, socket) do
    name = socket.assigns.import.name

    {:noreply,
     socket
     |> assign(
       import: nil,
       import_error: %{
         message: Intake.failure_message(reason, name),
         field?: Intake.username_error?(reason)
       }
     )
     |> put_github_open()}
  end

  def handle_async(:import, {:exit, _reason}, socket) do
    {:noreply,
     socket
     |> assign(
       import: nil,
       import_error: %{
         message: "The import stopped before it finished. Try again, or add skills by hand.",
         field?: false
       }
     )
     |> put_github_open()}
  end

  defp start_import(socket, name) do
    scope = socket.assigns.current_scope
    ref = make_ref()
    lv = self()

    socket
    |> assign(
      import: %{ref: ref, name: name, read: 0, skipped: 0, total: nil},
      import_error: nil,
      import_done: nil,
      import_problem: nil,
      import_name: name
    )
    |> put_github_open()
    |> stream(:import_repos, [], reset: true)
    |> start_async(
      :import,
      fn ->
        Intake.import(scope, name, fn
          {:repo, report} -> send(lv, {:import_repo, ref, report})
          {:total, total} -> send(lv, {:import_total, ref, total})
        end)
      end,
      supervisor: Switchback.TaskSupervisor
    )
  end

  defp skipped_reasons(repos) do
    repos
    |> Enum.flat_map(fn
      %{status: {:skipped, reason}} -> [reason]
      _ok -> []
    end)
    |> Enum.uniq()
  end

  @skip_text %{
    timeout: "timed out",
    crashed: "could not be read",
    not_found: "not found",
    rate_limited: "rate limited",
    too_large: "too large",
    unreachable: "unreachable"
  }

  defp skip_text(reason), do: Map.fetch!(@skip_text, reason)

  attr :run, :map, default: nil, doc: "the import under way"
  attr :done, :map, default: nil, doc: "the finished import's summary"

  defp import_line(%{run: %{read: read, skipped: skipped, total: total}} = assigns) do
    assigns = assign(assigns, line: "#{read + skipped}#{if total, do: " of #{total}"}")

    ~H"""
    Reading repos… {@line} done
    """
  end

  defp import_line(%{done: %{repos: repos} = done} = assigns) do
    read = Enum.count(repos, &(&1.status == :ok))
    skipped = length(repos) - read

    line =
      [
        "Read #{read} of #{length(repos)} repos",
        if(skipped > 0,
          do: "#{skipped} skipped: #{Enum.map_join(done.skipped_reasons, ", ", &skip_text/1)}"
        ),
        added_text(done)
      ]
      |> Enum.reject(&is_nil/1)
      |> Enum.join(" · ")

    assigns = assign(assigns, :line, line)

    ~H"""
    {@line}
    """
  end

  defp import_line(assigns), do: ~H""

  defp put_github_open(socket) do
    a = socket.assigns

    assign(socket,
      github_open?:
        a.total == 0 or a.import != nil or a.import_done != nil or a.import_error != nil
    )
  end

  defp import_bar(%{import: %{read: read, skipped: skipped, total: total}}),
    do: Intake.percent(read + skipped, total)

  defp import_bar(%{import_done: %{}}), do: 100

  defp added_text(%{added: 0, kept: 0, failed: failed}) when failed > 0, do: "no skills saved"
  defp added_text(%{added: 0, kept: 0}), do: "no skills found"
  defp added_text(%{added: 0}), do: "nothing new to add"
  defp added_text(%{added: 1}), do: "1 skill added"
  defp added_text(%{added: added}), do: "#{added} skills added"

  defp first_invalid(skill_id, errors) do
    case row_problems(skill_id, errors) do
      [{field, _message}] -> "#" <> field
      _several -> "#row-errors-#{skill_id}"
    end
  end

  defp row_problems(skill_id, errors) do
    for {field, dom} <- [years: "years-#{skill_id}", level: "levels-#{skill_id}"],
        message <- Enum.take(translate_errors(errors, field), 1),
        do: {dom, message}
  end

  defp write_row(scope, skill_id, attrs) do
    case Learners.put_profile_skill(scope, attrs) do
      {:ok, row} -> {:ok, row}
      {:error, %Ecto.Changeset{errors: errors}} -> {:invalid, skill_id, errors}
      other -> other
    end
  end

  # After a removal focus goes to the next row, else the previous one, else Add a skill.
  defp next_focus(order, removed) do
    index = Enum.find_index(order, &(&1 == removed)) || 0
    remaining = List.delete(order, removed)

    case Enum.at(remaining, index) || Enum.at(remaining, index - 1) do
      nil -> "#add-skill-toggle"
      id -> "#toggle-#{id}"
    end
  end

  defp fetch_skill(socket, id) do
    with {:ok, skill_id} <- Params.parse_id(id),
         do: Skills.fetch_skill(socket.assigns.current_scope, skill_id)
  end

  defp add_skill(socket, skill) do
    scope = socket.assigns.current_scope

    if held?(scope, skill.id) do
      put_flash(socket, :info, "#{skill.name} is already in your profile.")
    else
      case Learners.put_profile_skill(scope, %{skill_id: skill.id, level: 1}) do
        {:ok, _row} ->
          socket
          |> assign(add_form: add_form("", []), results?: false, searched?: false)
          |> stream(:results, [], reset: true)
          |> load(reset: true)

        {:error, _} ->
          ActionError.fail(socket, "That skill could not be added.")
      end
    end
  end

  defp held?(scope, skill_id), do: skill_id in held_ids(scope)

  defp held_ids(scope), do: scope |> Learners.list_profile() |> Enum.map(& &1.skill_id)

  defp search(socket, q) do
    held = socket.assigns.current_scope |> held_ids() |> MapSet.new()
    socket.assigns.current_scope |> Skills.search(q) |> Enum.reject(&MapSet.member?(held, &1.id))
  end

  defp add_form(q, errors), do: to_form(%{"q" => q}, as: :add, errors: errors)

  # `only` re-inserts the named rows; `reset` rebuilds every family stream.
  defp load(socket, opts) do
    scope = socket.assigns.current_scope
    %{open_id: open_id, row_errors: errors} = socket.assigns
    rows = scope |> Learners.list_profile() |> Enum.map(&build_row(&1, open_id, errors))
    counts = Map.new(@kinds, fn kind -> {kind, Enum.count(rows, &(&1.kind == kind))} end)
    ordered = for kind <- @kinds, row <- rows, row.kind == kind, do: row

    marks = Layouts.stage_marks(Layouts.stage_facts(scope), :profile)

    socket =
      assign(socket,
        counts: counts,
        marks: marks,
        today_info: today_for(scope, marks),
        total: length(rows),
        no_years?: Enum.all?(rows, &is_nil(&1.years)),
        no_last_used?: Enum.all?(rows, &is_nil(&1.last_used_on)),
        unconfirmed: Enum.count(rows, &(not &1.confirmed)),
        order: Enum.map(ordered, & &1.skill_id),
        first_inferred: Enum.find_value(ordered, &(not &1.confirmed and &1.skill_id))
      )

    socket = put_github_open(socket)

    case opts do
      [reset: true] ->
        Enum.reduce(@kinds, socket, &reset_family(&2, &1, rows))

      [only: ids] ->
        rows |> Enum.filter(&(&1.skill_id in ids)) |> Enum.reduce(socket, &insert_row(&2, &1))
    end
  end

  defp reset_family(socket, kind, rows) do
    in_kind = Enum.filter(rows, &(&1.kind == kind))
    head = %{type: :head, dom: "family-head-#{kind}", kind: kind, count: length(in_kind)}
    entries = Enum.flat_map(in_kind, &[&1, detail_of(&1)])
    stream(socket, kind, if(in_kind == [], do: [], else: [head | entries]), reset: true)
  end

  defp insert_row(socket, row) do
    socket |> stream_insert(row.kind, row) |> stream_insert(row.kind, detail_of(row))
  end

  defp detail_of(row), do: %{row | type: :detail, dom: "skill-detail-#{row.skill_id}"}

  defp build_row(%{skill: skill} = profile_skill, open_id, errors) do
    row_errors = Map.get(errors, skill.id, [])

    %{
      type: :row,
      dom: "skill-#{skill.id}",
      skill_id: skill.id,
      kind: skill.kind,
      icon: skill.icon,
      custom?: not is_nil(skill.learner_id),
      name: skill.name,
      level: profile_skill.level,
      years: profile_skill.years,
      last_used_on: profile_skill.last_used_on,
      source: profile_skill.source,
      evidence: profile_skill.evidence,
      confirmed: profile_skill.confirmed,
      open?: open_id == skill.id,
      errors: row_errors,
      form:
        to_form(
          %{
            "skill_id" => skill.id,
            "level" => profile_skill.level,
            "years" => profile_skill.years
          },
          as: :row,
          id: "row-form-#{skill.id}",
          errors: row_errors
        )
    }
  end

  @impl true
  def render(assigns) do
    assigns =
      assign(assigns,
        kinds: @kinds,
        family_names: @family_names,
        level_names: @level_names,
        rubric: @rubric,
        rubric_note: @rubric_note,
        check_levels?: assigns.coach? and assigns.unconfirmed > 0
      )

    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      socket={@socket}
      active={:profile}
      done={@marks.done}
      ribbon={@marks.ribbon}
      goal={@goal}
      hero="your skills"
    >
      <.chapter>
        <h1
          id="profile-heading"
          class="scroll-mt-20 text-(length:--text-page) leading-[1.1] font-heavy tracking-page"
        >
          Skill profile
        </h1>
        <p :if={@total > 0} class="mt-2.5 max-w-[54ch] text-lead text-ink-2">
          <b class="font-semibold text-ink">{@total} skills</b>{home_clause(@current_scope)}.
          <b :if={@unconfirmed > 0} class="font-semibold text-ink">{@unconfirmed} {if @unconfirmed ==
                                                                                        1,
                                                                                      do: "estimate",
                                                                                      else:
                                                                                        "estimates"}</b><span :if={
            @unconfirmed > 0
          }>: confirm them or change the level.</span>
        </p>
        <p :if={@total == 0} class="mt-2.5 max-w-[54ch] text-lead text-ink-2">
          Add the skills you know. Anything marked Estimate is a guess until you confirm it.
        </p>
        <:field>
          <.today_link
            :if={@marks.ribbon == :progress}
            today={@today_info}
            date={Switchback.Clock.today()}
            minutes={@current_scope.learner.minutes_per_day}
          />
          <.continue_field
            :if={@marks.ribbon != :progress and @check_levels?}
            id="check-levels-field"
            title="Next: check your levels"
            meta="The coach asks a few questions and sets a level only when you confirm it."
          >
            <.button
              id="check-levels"
              type="button"
              variant="go"
              phx-click="check_levels"
              data-coach-action="unfold"
              data-coach-drawer
            >
              Check my levels with the coach <.icon name="hero-sparkles" class="size-3.5" />
            </.button>
            <.link
              id="to-goal"
              navigate={~p"/goal"}
              class="text-small text-on-primary-muted underline underline-offset-3 hover:text-white"
            >
              Continue to Goal
            </.link>
          </.continue_field>
          <.continue_field
            :if={@marks.ribbon != :progress and not @check_levels?}
            title="Next: set your goal"
            meta="Your profile is enough to start. Estimates can be confirmed any time."
          >
            <.button id="to-goal" navigate={~p"/goal"} variant="go">
              Continue to Goal <.icon name="hero-arrow-right" class="size-3.5" />
            </.button>
          </.continue_field>
        </:field>
      </.chapter>

      <.toast :if={@toast} id="profile-toast" on_undo="undo" on_close="close_toast">
        {@toast.text}
      </.toast>

      <.card aria-labelledby="skills-title">
        <.action_error id="profile-action-error" message={@action_error} />
        <.card_head id="skills-title" title="Your skills" count={@total}>
          <:tools>
            <.button
              id="add-skill-toggle"
              type="button"
              aria-controls="add-skill-panel"
              aria-expanded={to_string(@total == 0 or @add_open?)}
              phx-click={
                JS.toggle_attribute({"hidden", "hidden"}, to: "#add-skill-panel")
                |> JS.toggle_attribute({"aria-expanded", "true", "false"})
                |> JS.focus(to: "#add-skill-q")
              }
            >
              <.icon name="hero-plus-micro" class="size-3" /> Add a skill
            </.button>
            <.button
              :if={@total > 0}
              id="github-import-toggle"
              type="button"
              aria-controls="github-import"
              aria-expanded={to_string(@github_open?)}
              phx-click={
                JS.toggle_attribute({"hidden", "hidden"}, to: "#github-import")
                |> JS.toggle_attribute({"aria-expanded", "true", "false"})
                |> JS.focus(to: "#github-import-input")
              }
            >
              <.skill_icon icon="github" size={12} /> Read GitHub
            </.button>
            <.button
              :if={@unconfirmed > 0}
              id="confirm-all"
              type="button"
              phx-click="confirm_all"
            >
              {if @unconfirmed == 1,
                do: "Confirm this estimate",
                else: "Confirm all #{@unconfirmed} estimates"}
            </.button>
          </:tools>
        </.card_head>

        <div
          id="github-import"
          hidden={not @github_open?}
          class={[
            "mx-5 mb-3.5 rounded-md px-4 py-3.5",
            if(@total == 0, do: "border border-line", else: "bg-sunken")
          ]}
        >
          <.form
            id="github-import-form"
            for={@blank_form}
            phx-change="import_change"
            phx-submit="import_submit"
            autocomplete="off"
            class="flex flex-wrap items-end gap-x-3 gap-y-2"
          >
            <.input
              id="github-import-input"
              name="username"
              label="GitHub username"
              value={@import_name}
              autocomplete="username"
              spellcheck="false"
              readonly={@import != nil}
              aria-invalid={@import_error && @import_error.field? && "true"}
              aria-describedby={
                if(@import_error,
                  do: "import-error import-limits",
                  else: "import-limits"
                )
              }
              wrapper_class="mb-0 min-w-56 flex-1"
              class={[
                "block h-9 w-full max-w-md rounded-md border border-line-strong bg-page px-3 text-ink placeholder:text-muted hover:border-muted focus:border-ink-2 focus:shadow-input-focus focus:outline-none",
                @import_error && @import_error.field? && "!border-2 !border-danger"
              ]}
            />
            <.button
              id="github-import-submit"
              type="submit"
              busy={@import != nil}
              aria-describedby="import-limits"
            >
              <.skill_icon icon="github" size={12} />
              {if @import, do: "Reading…", else: "Read GitHub"}
            </.button>
          </.form>
          <div :if={@import_error} id="import-error" role="alert">
            <.field_error id="import-error-text" message={@import_error.message} />
          </div>
          <div id="import-line" class="mt-2.5 text-small text-ink-2">
            <progress
              :if={@import || @import_done}
              id="import-bar"
              aria-hidden="true"
              max="100"
              value={import_bar(assigns)}
              class="mb-2 block h-0.5 w-full overflow-hidden rounded-full bg-sunken accent-target-ink"
            ></progress>
            <span
              :if={@import}
              id="import-progress"
              class="inline-flex items-center gap-2.5"
            >
              <.skill_icon icon="github" size={16} />
              <.import_line run={@import} />
            </span>
            <p id="import-summary" role="status">
              <span :if={@import_done} class="inline-flex items-center gap-2.5">
                <.skill_icon icon="github" size={16} />
                <.import_line done={@import_done} />
              </span>
              <span
                :if={@import_done && @import_problem}
                id="import-problem"
                class="block text-danger"
              >
                {@import_problem}
              </span>
            </p>
            <p
              :if={@import_done && @import_done.thin?}
              id="thin-import-notice"
              role="status"
              class="mt-1 flex flex-wrap items-center gap-x-1.5 text-small text-ink-2"
            >
              These levels come from little GitHub code and may read low.
              <.button
                :if={@first_inferred}
                id="thin-import-edit"
                type="button"
                variant="quiet"
                phx-click="edit_levels"
              >
                Edit levels
              </.button>
            </p>
          </div>
          <ul
            id="import-repos"
            phx-update="stream"
            aria-label="Repos read"
            class="mt-2 flex flex-wrap gap-1.5 text-caption text-ink-2 empty:hidden"
          >
            <li
              :for={{dom_id, repo} <- @streams.import_repos}
              id={dom_id}
              class="inline-flex h-5.5 items-center gap-1 rounded-full bg-sunken px-2"
            >
              <.icon
                :if={repo.status == :ok}
                name="hero-check-micro"
                class="size-3 text-target-ink"
              />
              <.icon
                :if={repo.status != :ok}
                name="hero-exclamation-circle-micro"
                class="size-3 text-muted"
              />
              {repo.name}<span :if={repo.status != :ok}>: {skip_text(elem(repo.status, 1))}</span>
            </li>
          </ul>
          <p id="import-limits" class="mt-2.5 text-caption text-muted">
            Reads public repos. An import uses about 12 GitHub requests (60 an hour without a token); public imports are cached for an hour. Imported skills stay marked Estimate until you confirm them.
          </p>
        </div>

        <div
          id="add-skill-panel"
          hidden={@total > 0 and not @add_open?}
          class="mx-5 mb-3.5 rounded-md bg-sunken px-4 py-3.5"
        >
          <.form
            id="add-skill-form"
            for={@add_form}
            phx-change="search"
            phx-submit="add"
            autocomplete="off"
          >
            <.input
              id="add-skill-q"
              field={@add_form[:q]}
              type="search"
              label="Add a skill"
              placeholder="Search skills, for example Elixir"
              autofocus={@add_open?}
              phx-debounce="150"
              wrapper_class="mb-0"
              class="block h-9 w-full max-w-md rounded-md border border-line-strong bg-page px-3 text-ink placeholder:text-muted hover:border-muted focus:border-ink-2 focus:shadow-input-focus focus:outline-none"
            />
          </.form>
          <p :if={@searched? and not @results?} id="search-empty" class="mt-1.5 text-small text-muted">
            No skill matches that name, or you already have it.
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

        <p :if={@total == 0} id="profile-empty" class="px-5 pb-5 text-ink-2">
          Nothing here yet. Search for a skill above and press Enter to add your first one.
        </p>

        <div class="relative overflow-x-auto px-5 pb-4.5">
          <.focus_listener />
          <table
            id="skills-table"
            hidden={@total == 0}
            data-no-years={@no_years?}
            data-no-last-used={@no_last_used?}
            class="group/skills w-full min-w-190 table-fixed border-collapse text-small"
          >
            <caption class="sr-only">
              Your skills by family: source, level, years and when last used.
            </caption>
            <colgroup>
              <col style="width: 24%" />
              <col style="width: 18%" />
              <col />
              <col class="w-18 group-data-no-years/skills:w-0" />
              <col class="w-26 group-data-no-last-used/skills:w-0" />
              <col style="width: 48px" />
            </colgroup>
            <thead>
              <tr class="text-caption font-label text-muted">
                <th scope="col" class={[th(), "text-left"]}>Skill</th>
                <th scope="col" class={[th(), "text-left"]}>Source</th>
                <th scope="col" class={[th(), "text-left"]}>Level</th>
                <th
                  scope="col"
                  class={[
                    th(),
                    "text-right",
                    hide_years()
                  ]}
                >
                  Years
                </th>
                <th
                  scope="col"
                  class={[
                    th(),
                    "text-right",
                    hide_last_used()
                  ]}
                >
                  Last used
                </th>
                <th scope="col" class={th()}><span class="sr-only">Details</span></th>
              </tr>
            </thead>
            <tbody
              :for={kind <- @kinds}
              id={"family-#{kind}"}
              phx-update="stream"
              hidden={@counts[kind] == 0}
            >
              <.entry
                :for={{dom_id, entry} <- @streams[kind]}
                id={dom_id}
                entry={entry}
                family_names={@family_names}
                level_names={@level_names}
                coach?={@coach?}
              />
            </tbody>
          </table>
        </div>

        <div class="px-5 pb-4.5">
          <.button
            id="level-rubric-toggle"
            type="button"
            variant="quiet"
            class="group"
            aria-controls="level-rubric"
            aria-expanded="false"
            phx-click={
              JS.toggle_attribute({"hidden", "hidden"}, to: "#level-rubric")
              |> JS.toggle_attribute({"aria-expanded", "true", "false"})
            }
          >
            What the levels mean
            <.icon
              name="hero-chevron-down-micro"
              class="size-3.5 transition-transform duration-200 group-aria-expanded:rotate-180"
            />
          </.button>
          <div id="level-rubric" hidden class="mt-2 overflow-x-auto rounded-md bg-sunken px-4 py-3.5">
            <table class="w-full min-w-160 table-fixed border-collapse text-small">
              <caption class="sr-only">
                What each level means: years, what was built, how recent.
              </caption>
              <colgroup>
                <col style="width: 18%" />
                <col style="width: 20%" />
                <col />
                <col style="width: 22%" />
              </colgroup>
              <thead>
                <tr class="text-caption font-label text-muted">
                  <th scope="col" class={[th(), "text-left"]}>Level</th>
                  <th scope="col" class={[th(), "text-left"]}>Years</th>
                  <th scope="col" class={[th(), "text-left"]}>What was built</th>
                  <th scope="col" class={[th(), "text-left"]}>How recent</th>
                </tr>
              </thead>
              <tbody>
                <tr
                  :for={level <- @rubric}
                  id={"rubric-#{level.level}"}
                  class="scroll-mt-24 target:bg-page"
                >
                  <th scope="row" class={[rubric_td(), "font-semibold text-ink"]}>
                    {level.level} · {level.name}
                  </th>
                  <td class={rubric_td()}>{level.years}</td>
                  <td class={rubric_td()}>{level.depth}</td>
                  <td class={rubric_td()}>{level.recency}</td>
                </tr>
              </tbody>
            </table>
            <p id="level-rubric-note" class="mt-2.5 text-caption text-muted">{@rubric_note}</p>
          </div>
        </div>
      </.card>
    </Layouts.app>
    """
  end

  # The anchor jumps to the line, so the folded rubric opens first.
  defp open_rubric do
    JS.remove_attribute("hidden", to: "#level-rubric")
    |> JS.set_attribute({"aria-expanded", "true"}, to: "#level-rubric-toggle")
  end

  defp th, do: "h-8.5 truncate border-b border-line-strong px-3"
  defp td_wrapping, do: "h-12 overflow-hidden border-b border-line px-3 align-middle"
  defp td, do: [td_wrapping(), "truncate whitespace-nowrap"]

  defp hide_years,
    do:
      "group-data-no-years/skills:invisible group-data-no-years/skills:border-0 group-data-no-years/skills:px-0"

  defp hide_last_used,
    do:
      "group-data-no-last-used/skills:invisible group-data-no-last-used/skills:border-0 group-data-no-last-used/skills:px-0"

  defp rubric_td, do: "border-b border-line px-3 py-2.5 text-left align-top text-ink-2"

  defp home_clause(%{learner: %{home_stack: stack}}) when is_binary(stack),
    do: ", with #{stack} as your home stack"

  defp home_clause(_scope), do: ""

  attr :id, :string, required: true
  attr :entry, :map, required: true
  attr :family_names, :map, required: true
  attr :level_names, :list, required: true
  attr :coach?, :boolean, default: true

  defp entry(%{entry: %{type: :head}} = assigns) do
    ~H"""
    <tr id={@id}>
      <th
        colspan="6"
        scope="rowgroup"
        class="h-10 border-b border-line-strong px-3 pt-3 text-left align-bottom text-small font-semibold text-ink-2"
      >
        {@family_names[@entry.kind]}<span class="ml-1.5 font-normal text-muted">{@entry.count}</span>
      </th>
    </tr>
    """
  end

  defp entry(%{entry: %{type: :row}} = assigns) do
    {source_label, source_icon} = Map.fetch!(@sources, assigns.entry.source)
    assigns = assign(assigns, source_label: source_label, source_icon: source_icon)

    ~H"""
    <tr id={@id} class={@entry.open? && "[&>*]:border-b-transparent [&>*]:bg-sunken"}>
      <th scope="row" class={[td(), "text-left font-normal"]}>
        <span class="flex items-center gap-2">
          <.skill_icon icon={@entry.icon} kind={@entry.kind} custom={@entry.custom?} />
          <span class="truncate text-base font-semibold text-ink" title={@entry.name}>
            {@entry.name}
          </span>
        </span>
      </th>
      <td class={td()}>
        <span
          id={"source-#{@entry.skill_id}"}
          class="inline-flex h-5.5 items-center gap-1 rounded-full bg-page px-2 text-caption font-label text-ink-2 shadow-[inset_0_0_0_1px_var(--color-line-strong)]"
        >
          <span :if={@source_icon} class="inline-flex text-muted">
            <.icon name={@source_icon} class="size-3" />
          </span>
          <span :if={!@source_icon} class="inline-flex text-muted">
            <.skill_icon icon="github" size={12} />
          </span>
          {@source_label}
        </span>
      </td>
      <td class={[td_wrapping(), "py-1.5"]}>
        <.form
          id={@entry.form.id}
          for={@entry.form}
          phx-change="update_row"
          class="flex flex-wrap items-center gap-x-2.5 gap-y-1"
        >
          <input type="hidden" name={@entry.form[:skill_id].name} value={@entry.skill_id} />
          <span id={"levels-label-#{@entry.skill_id}"} class="sr-only">{@entry.name} level</span>
          <div
            id={"levels-#{@entry.skill_id}"}
            role="radiogroup"
            tabindex="-1"
            aria-labelledby={"levels-label-#{@entry.skill_id}"}
            class="flex"
          >
            <%= for n <- 1..5 do %>
              <input
                type="radio"
                class="peer sr-only"
                id={"level-#{@entry.skill_id}-#{n}"}
                name={@entry.form[:level].name}
                value={n}
                checked={@entry.level == n}
              />
              <label
                for={"level-#{@entry.skill_id}-#{n}"}
                class="flex size-6 cursor-pointer items-center justify-center rounded-xs peer-focus-visible:outline-2 peer-focus-visible:outline-offset-1 peer-focus-visible:outline-ink"
              >
                <span class="sr-only">{n}, {Enum.at(@level_names, n - 1)}</span>
                <span
                  aria-hidden="true"
                  class={[
                    "w-5",
                    meter_cell(
                      n <= @entry.level,
                      n <= @entry.level and !@entry.confirmed,
                      @entry.level
                    )
                  ]}
                />
              </label>
            <% end %>
          </div>
          <a
            id={"level-link-#{@entry.skill_id}"}
            href={"#rubric-#{@entry.level}"}
            phx-click={open_rubric()}
            class="text-small text-ink-2 underline decoration-line-strong underline-offset-3 hover:text-ink"
          >
            {@entry.level} · {Enum.at(@level_names, @entry.level - 1)}<span class="sr-only">: what this level means</span>
          </a>
          <span
            :if={!@entry.confirmed}
            data-inferred
            class="inline-flex h-5 shrink-0 items-center rounded-full border border-dashed border-ink-2 px-1.75 text-tick font-semibold whitespace-nowrap text-ink-2"
          >
            Estimate
          </span>
          <.button
            :if={!@entry.confirmed and !@coach?}
            id={"confirm-row-#{@entry.skill_id}"}
            type="button"
            variant="small"
            phx-click="confirm"
            phx-value-id={@entry.skill_id}
            aria-label={"Confirm #{@entry.name}"}
          >
            Confirm
          </.button>
        </.form>
      </td>
      <td
        id={"years-cell-#{@entry.skill_id}"}
        class={[
          td(),
          "text-right font-semibold text-ink",
          hide_years()
        ]}
      >
        <.dash :if={is_nil(@entry.years)} label="no years given" />
        {@entry.years && format_years(@entry.years)}
      </td>
      <td
        id={"last-used-cell-#{@entry.skill_id}"}
        class={[
          td(),
          "text-right",
          hide_last_used()
        ]}
      >
        <.dash :if={is_nil(@entry.last_used_on)} label="not known" />
        {@entry.last_used_on && Calendar.strftime(@entry.last_used_on, "%b %Y")}
      </td>
      <td class={[td(), "pr-1 pl-2 text-right"]}>
        <button
          id={"toggle-#{@entry.skill_id}"}
          type="button"
          phx-click="toggle"
          phx-value-id={@entry.skill_id}
          aria-expanded={to_string(@entry.open?)}
          aria-controls={"skill-detail-#{@entry.skill_id}"}
          aria-label={"#{if @entry.open?, do: "Close", else: "Open"} #{@entry.name}"}
          class="group inline-grid size-8 place-items-center rounded-sm text-ink-2 hover:bg-ink/6"
        >
          <.icon
            name="hero-chevron-down-micro"
            class="size-4 transition-transform duration-200 group-aria-expanded:rotate-180"
          />
        </button>
      </td>
    </tr>
    """
  end

  defp entry(%{entry: %{type: :detail}} = assigns) do
    ~H"""
    <tr id={@id} hidden={!@entry.open?}>
      <td colspan="6" class="p-0 pb-2.5">
        <div class="mx-2 flex flex-wrap items-start gap-x-4.5 gap-y-2 rounded-md bg-sunken px-3 py-2.5 text-small text-ink-2">
          <div class="basis-full">
            <.error_summary
              id={"row-errors-#{@entry.skill_id}"}
              problems={row_problems(@entry.skill_id, @entry.errors)}
            />
          </div>
          <p :if={@entry.evidence} id={"evidence-#{@entry.skill_id}"} class="py-1.5">
            <b class="font-semibold text-ink">Evidence:</b> {@entry.evidence}
          </p>
          <.input
            id={"years-#{@entry.skill_id}"}
            field={@entry.form[:years]}
            form={@entry.form.id}
            type="number"
            label="Years"
            min="0"
            max="80"
            step="0.5"
            phx-debounce="400"
            wrapper_class="flex flex-wrap items-center gap-x-1.5 [&>p]:basis-full"
            label_class="mr-1.5 text-caption text-muted"
            class="h-7.5 w-16 rounded-sm border border-line-strong bg-page px-2 focus:border-ink-2 focus:shadow-input-focus focus:outline-none"
          />
          <.field_error
            :for={msg <- level_errors(@entry.errors)}
            id={"level-error-#{@entry.skill_id}"}
            message={msg}
          />
          <span class="ml-auto flex gap-1.5">
            <.button
              :if={!@entry.confirmed}
              id={"confirm-#{@entry.skill_id}"}
              type="button"
              variant="small"
              phx-click="confirm"
              phx-value-id={@entry.skill_id}
            >
              Confirm
            </.button>
            <.button
              id={"remove-#{@entry.skill_id}"}
              type="button"
              variant="quiet"
              class="!h-6.5 !text-caption"
              phx-click="remove"
              phx-value-id={@entry.skill_id}
              aria-label={"Remove #{@entry.name}"}
            >
              Remove
            </.button>
          </span>
        </div>
      </td>
    </tr>
    """
  end

  defp level_errors(errors), do: translate_errors(errors, :level)

  attr :label, :string, required: true

  defp dash(assigns) do
    ~H|<span aria-hidden="true">—</span><span class="sr-only">{@label}</span>|
  end

  defp format_years(years) when years == trunc(years), do: trunc(years)
  defp format_years(years), do: years
end
