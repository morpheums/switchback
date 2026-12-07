defmodule SwitchbackWeb.ProfileLive do
  @moduledoc "Skill profile: one table of what you know, by family, with evidence and Confirm on request (UX-51, UX-16, UX-17, UX-31)."
  use SwitchbackWeb, :live_view

  alias Switchback.{Coach, Learners}
  alias Switchback.Coach.Walkthrough
  alias Switchback.Skills
  alias Switchback.Skills.Skill
  alias SwitchbackWeb.ActionError
  alias SwitchbackWeb.Params
  alias SwitchbackWeb.ProfileComponents
  alias SwitchbackWeb.ProfileImport
  alias SwitchbackWeb.Undo

  import SwitchbackWeb.SessionComponents, only: [today_for: 2]

  import SwitchbackWeb.ProfileComponents,
    only: [
      profile_chapter: 1,
      skills_tools: 1,
      github_import: 1,
      add_panel: 1,
      skills_table: 1,
      level_rubric: 1
    ]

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
    do: {:noreply, ProfileImport.change(socket, name)}

  def handle_event("import_submit", _params, %{assigns: %{import: %{}}} = socket),
    do: {:noreply, socket}

  def handle_event("import_submit", %{"username" => name}, socket),
    do: {:noreply, ProfileImport.submit(socket, name)}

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
  def handle_info({:import_repo, ref, report}, %{assigns: %{import: %{ref: ref} = run}} = socket),
    do: {:noreply, ProfileImport.repo(socket, run, report)}

  def handle_info({:import_total, ref, total}, %{assigns: %{import: %{ref: ref} = run}} = socket),
    do: {:noreply, ProfileImport.total(socket, run, total)}

  def handle_info({:import_total, _ref, _total}, socket), do: {:noreply, socket}

  def handle_info(:coach_run_ended, socket), do: {:noreply, load(socket, reset: true)}

  def handle_info(:check_levels, socket), do: {:noreply, socket}

  def handle_info({:import_repo, _ref, _report}, socket), do: {:noreply, socket}

  @impl true
  def handle_async(:import, {:ok, {:ok, summary}}, socket),
    do: {:noreply, socket |> ProfileImport.finished(summary) |> load(reset: true)}

  def handle_async(:import, {:ok, {:error, reason}}, socket),
    do: {:noreply, ProfileImport.failed(socket, reason)}

  def handle_async(:import, {:exit, _reason}, socket),
    do: {:noreply, ProfileImport.stopped(socket)}

  defp first_invalid(skill_id, errors) do
    case ProfileComponents.row_problems(skill_id, errors) do
      [{field, _message}] -> "#" <> field
      _several -> "#row-errors-#{skill_id}"
    end
  end

  defp write_row(scope, skill_id, attrs) do
    case Learners.put_profile_skill(scope, attrs, confirm: true) do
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
      case Learners.put_profile_skill(scope, %{skill_id: skill.id, level: 1}, confirm: true) do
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

    socket = ProfileImport.put_github_open(socket)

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
      <.profile_chapter
        total={@total}
        unconfirmed={@unconfirmed}
        marks={@marks}
        today_info={@today_info}
        check_levels?={@check_levels?}
        current_scope={@current_scope}
      />

      <.toast :if={@toast} id="profile-toast" on_undo="undo" on_close="close_toast">
        {@toast.text}
      </.toast>

      <.card aria-labelledby="skills-title">
        <.action_error id="profile-action-error" message={@action_error} />
        <.skills_tools
          total={@total}
          unconfirmed={@unconfirmed}
          add_open?={@add_open?}
          github_open?={@github_open?}
        />

        <.github_import
          total={@total}
          github_open?={@github_open?}
          blank_form={@blank_form}
          import={@import}
          import_name={@import_name}
          import_error={@import_error}
          import_done={@import_done}
          import_problem={@import_problem}
          first_inferred={@first_inferred}
          repos={@streams.import_repos}
        />

        <.add_panel
          total={@total}
          add_open?={@add_open?}
          add_form={@add_form}
          searched?={@searched?}
          results?={@results?}
          results={@streams.results}
        />

        <p :if={@total == 0} id="profile-empty" class="px-5 pb-5 text-ink-2">
          Nothing here yet. Search for a skill above and press Enter to add your first one.
        </p>

        <.skills_table
          total={@total}
          no_years?={@no_years?}
          no_last_used?={@no_last_used?}
          kinds={@kinds}
          counts={@counts}
          streams={@streams}
          family_names={@family_names}
          level_names={@level_names}
          coach?={@coach?}
        />

        <.level_rubric rubric={@rubric} rubric_note={@rubric_note} />
      </.card>
    </Layouts.app>
    """
  end
end
