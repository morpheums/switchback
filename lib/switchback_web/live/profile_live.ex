defmodule SwitchbackWeb.ProfileLive do
  @moduledoc "Skill profile: one table of what you know, by family, with evidence and Confirm on request (UX-51, UX-16, UX-17, UX-31)."
  use SwitchbackWeb, :live_view

  alias Switchback.{Coach, Learners, Paths}
  alias Switchback.Coach.Walkthrough
  alias Switchback.Skills
  alias Switchback.Skills.Skill
  alias SwitchbackWeb.ActionError
  alias SwitchbackWeb.PageContext
  alias SwitchbackWeb.Params
  alias SwitchbackWeb.ProfileComponents
  alias SwitchbackWeb.ProfileEditor
  alias SwitchbackWeb.ProfileImport
  alias SwitchbackWeb.Undo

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

  on_mount {SwitchbackWeb.LearnerAuth, :require_scope}
  on_mount SwitchbackWeb.ActionError

  @unavailable "That skill is not available."
  @not_held "That skill is not in your profile."

  @impl true
  def mount(params, _session, socket) do
    if connected?(socket) do
      Paths.subscribe(socket.assigns.current_scope)
      Walkthrough.subscribe(transport_pid(socket))
    end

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
        draft: nil,
        adding: nil,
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
        {:noreply, pick(socket, skill)}

      [] ->
        {:noreply, assign(socket, add_form: add_form(q, q: {"No skill matches that name", []}))}
    end
  end

  def handle_event("add_result", %{"id" => id}, socket) do
    case fetch_skill(socket, id) do
      {:ok, skill} -> {:noreply, pick(socket, skill)}
      _ -> {:noreply, ActionError.fail(socket, @unavailable)}
    end
  end

  def handle_event("add_change", %{"add_line" => params}, %{assigns: %{adding: %{}}} = socket),
    do:
      {:noreply, assign(socket, adding: ProfileEditor.change_add(socket.assigns.adding, params))}

  def handle_event("add_save", params, %{assigns: %{adding: %{} = adding}} = socket) do
    %{skill: skill, level: level, years: years} =
      ProfileEditor.change_add(adding, params["add_line"] || %{})

    attrs = %{skill_id: skill.id, level: level, years: years}

    case level && Learners.put_profile_skill(socket.assigns.current_scope, attrs, confirm: true) do
      {:ok, _row} ->
        {:noreply,
         socket
         |> assign(add_form: add_form("", []), adding: nil, results?: false, searched?: false)
         |> stream(:results, [], reset: true)
         |> load(reset: true)
         |> push_event("sb:focus", %{to: "#toggle-#{skill.id}"})}

      _ ->
        {:noreply, ActionError.fail(socket, "That skill could not be added.")}
    end
  end

  def handle_event("add_cancel", _params, socket),
    do: {:noreply, socket |> assign(adding: nil) |> push_event("sb:focus", %{to: "#add-skill-q"})}

  def handle_event("toggle", %{"id" => id}, socket) do
    case Params.parse_id(id) do
      {:ok, skill_id} ->
        {:noreply,
         open_row(socket, if(socket.assigns.open_id == skill_id, do: nil, else: skill_id))}

      :error ->
        {:noreply, ActionError.fail(socket, @not_held)}
    end
  end

  def handle_event("edit_levels", _params, %{assigns: %{first_inferred: id}} = socket)
      when is_integer(id),
      do: {:noreply, open_row(socket, id)}

  def handle_event("edit_levels", _params, socket), do: {:noreply, socket}

  def handle_event("draft", %{"draft" => params}, %{assigns: %{draft: %{} = draft}} = socket),
    do: {:noreply, socket |> assign(draft: ProfileEditor.change(draft, params)) |> put_editor()}

  def handle_event("use_level", %{"level" => level}, %{assigns: %{draft: %{} = draft}} = socket) do
    draft = ProfileEditor.change(draft, %{"level" => level})
    to = "#level-#{draft.before.skill_id}-#{draft.level}"

    {:noreply,
     socket |> assign(draft: draft) |> put_editor() |> push_event("sb:focus", %{to: to})}
  end

  def handle_event("apply", %{"draft" => params}, %{assigns: %{draft: %{} = draft}} = socket) do
    draft = ProfileEditor.change(draft, params)
    %{before: before} = draft
    attrs = ProfileEditor.attrs(draft)

    case Learners.put_profile_skill(socket.assigns.current_scope, attrs, confirm: true) do
      {:ok, row} ->
        {:noreply,
         socket
         |> close_row()
         |> Undo.toast(
           ProfileEditor.saved_text(before.skill.name, row),
           {:revert_profile, before}
         )}

      {:error, %Ecto.Changeset{errors: errors}} ->
        draft = %{draft | errors: errors}

        {:noreply,
         socket
         |> assign(draft: draft)
         |> put_editor()
         |> push_event("sb:focus", %{to: ProfileEditor.first_invalid(draft)})}

      _ ->
        {:noreply, ActionError.fail(socket, @not_held)}
    end
  end

  def handle_event("cancel", _params, %{assigns: %{draft: %{}}} = socket),
    do: {:noreply, close_row(socket)}

  def handle_event(event, _params, socket)
      when event in ~w(draft use_level apply cancel add_change add_save),
      do: {:noreply, socket}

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
         {:ok, %{skill: skill}} <- Learners.fetch_profile_skill(scope, skill_id),
         {:ok, row} <- Learners.remove_profile_skill(scope, skill_id) do
      target = next_focus(socket.assigns.order, skill_id)

      {:noreply,
       socket
       |> assign(open_id: nil, draft: nil)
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

  def handle_info({:plan_changed, _version}, socket),
    do:
      {:noreply,
       socket
       |> assign(goal: Learners.get_goal(socket.assigns.current_scope))
       |> load(reset: true)}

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

  defp open_row(%{assigns: %{open_id: open_id, draft: draft}} = socket, target) do
    cond do
      target != nil and target == open_id ->
        push_event(socket, "sb:focus", %{to: "#level-#{target}-#{draft.level}"})

      ProfileEditor.dirty?(draft) ->
        socket
        |> assign(draft: %{draft | guard?: true})
        |> put_editor()
        |> push_event("sb:focus", %{to: "#apply-#{open_id}"})

      true ->
        row = target && held_row(socket.assigns.current_scope, target)

        socket = assign(socket, open_id: row && target, draft: row && ProfileEditor.open(row))
        to = if row, do: "#level-#{target}-#{row.level}", else: "#toggle-#{open_id}"

        socket
        |> load(only: Enum.reject([open_id, target], &is_nil/1))
        |> push_event("sb:focus", %{to: to})
    end
  end

  defp applied_row(%{undo: {:revert_profile, row}}), do: "skill-#{row.skill_id}"
  defp applied_row(_toast), do: nil

  defp applied_kind(%{undo: {:revert_profile, row}}), do: row.skill.kind
  defp applied_kind(_toast), do: nil

  defp close_row(%{assigns: %{open_id: id}} = socket) do
    socket
    |> assign(open_id: nil, draft: nil)
    |> load(only: [id])
    |> push_event("sb:focus", %{to: "#toggle-#{id}"})
  end

  defp put_editor(%{assigns: %{draft: draft, open_id: id}} = socket) do
    row = ProfileComponents.row_entry(draft.before, id)
    stream_insert(socket, row.kind, detail_of(row, draft))
  end

  defp pick(socket, skill) do
    if held?(socket.assigns.current_scope, skill.id) do
      put_flash(socket, :info, "#{skill.name} is already in your profile.")
    else
      socket
      |> assign(adding: %{skill: skill, level: nil, years: ""})
      |> push_event("sb:focus", %{to: "#level-add-1"})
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

  defp held_row(scope, id) do
    case Learners.fetch_profile_skill(scope, id) do
      {:ok, row} -> row
      {:error, :not_found} -> nil
    end
  end

  defp held?(scope, skill_id), do: match?({:ok, _}, Learners.fetch_profile_skill(scope, skill_id))

  defp held_ids(scope), do: scope |> Learners.list_profile() |> Enum.map(& &1.skill_id)

  defp search(socket, q) do
    held = socket.assigns.current_scope |> held_ids() |> MapSet.new()
    socket.assigns.current_scope |> Skills.search(q) |> Enum.reject(&MapSet.member?(held, &1.id))
  end

  defp add_form(q, errors), do: to_form(%{"q" => q}, as: :add, errors: errors)

  # `only` re-inserts the named rows; `reset` rebuilds every family stream.
  defp load(socket, opts) do
    scope = socket.assigns.current_scope
    %{open_id: open_id, draft: draft} = socket.assigns
    rows = scope |> Learners.list_profile() |> Enum.map(&ProfileComponents.row_entry(&1, open_id))
    counts = Map.new(@kinds, fn kind -> {kind, Enum.count(rows, &(&1.kind == kind))} end)
    ordered = for kind <- @kinds, row <- rows, row.kind == kind, do: row

    socket =
      socket
      |> PageContext.assign(:profile)
      |> assign(
        counts: counts,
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
        Enum.reduce(@kinds, socket, &reset_family(&2, &1, rows, draft))

      [only: ids] ->
        rows
        |> Enum.filter(&(&1.skill_id in ids))
        |> Enum.reduce(socket, &insert_row(&2, &1, draft))
    end
  end

  defp reset_family(socket, kind, rows, draft) do
    in_kind = Enum.filter(rows, &(&1.kind == kind))
    head = %{type: :head, dom: "family-head-#{kind}", kind: kind, count: length(in_kind)}
    entries = Enum.flat_map(in_kind, &[&1, detail_of(&1, draft)])
    stream(socket, kind, if(in_kind == [], do: [], else: [head | entries]), reset: true)
  end

  defp insert_row(socket, row, draft) do
    socket |> stream_insert(row.kind, row) |> stream_insert(row.kind, detail_of(row, draft))
  end

  defp detail_of(row, draft),
    do: %{row | type: :detail, dom: "skill-detail-#{row.skill_id}", draft: row.open? && draft}

  @impl true
  def render(assigns) do
    assigns =
      assign(assigns,
        kinds: @kinds,
        family_names: @family_names,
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
        check_levels?={@check_levels?}
        current_scope={@current_scope}
      />

      <.toast
        :if={@toast}
        id="profile-toast"
        on_undo="undo"
        on_close="close_toast"
        wash={applied_row(@toast)}
        wash_kind={applied_kind(@toast)}
      >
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
          adding={@adding}
        />

        <p :if={@total == 0} id="profile-empty" class="px-5 pb-5 text-ink-2">
          Nothing here yet. Search for a skill above, pick it, then choose its level.
        </p>

        <.skills_table
          total={@total}
          no_years?={@no_years?}
          no_last_used?={@no_last_used?}
          kinds={@kinds}
          counts={@counts}
          streams={@streams}
          family_names={@family_names}
        />

        <.level_rubric rubric={@rubric} rubric_note={@rubric_note} />
      </.card>
    </Layouts.app>
    """
  end
end
