defmodule SwitchbackWeb.ProfileLive do
  @moduledoc "Skill profile: what you know, by family, with level, years, evidence and confirm (UX-1, UX-16, UX-17, UX-31)."
  use SwitchbackWeb, :live_view

  alias Switchback.Learners
  alias Switchback.Skills
  alias Switchback.Skills.Skill
  alias SwitchbackWeb.Params

  @kinds Skill.kinds()
  @family_names %{
    language: "Languages",
    framework: "Frameworks",
    tool: "Tools",
    practice: "Practices",
    platform: "Platforms"
  }
  @level_names ~w(Novice Beginner Competent Proficient Expert)
  @sources %{
    manual: {"By hand", "hero-hand-raised"},
    github: {"GitHub", "hero-code-bracket"},
    cv: {"CV", "hero-document-text"},
    answer: {"Your answer", "hero-chat-bubble-left"},
    coach: {"AI coach", "hero-sparkles"}
  }

  on_mount {SwitchbackWeb.LearnerAuth, :require_scope}

  @unavailable "That skill is not available."
  @not_held "That skill is not in your profile."

  @impl true
  def mount(_params, _session, socket) do
    socket =
      Enum.reduce(@kinds, socket, fn kind, acc ->
        stream_configure(acc, kind, dom_id: &"skill-#{&1.skill_id}")
      end)

    socket =
      socket
      |> stream_configure(:results, dom_id: &"search-result-#{&1.id}")
      |> stream(:results, [])
      |> assign(
        page_title: "Skill profile",
        add_form: add_form("", []),
        results?: false,
        searched?: false
      )
      |> load(reset: true)

    {:ok, socket, layout: false}
  end

  @impl true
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
      _ -> {:noreply, put_flash(socket, :error, @unavailable)}
    end
  end

  def handle_event("update_row", %{"row" => params}, socket) do
    scope = socket.assigns.current_scope

    with {:ok, skill_id} <- Params.parse_id(params["skill_id"]),
         attrs = %{skill_id: skill_id, level: params["level"], years: params["years"]},
         {:ok, _row} <- Learners.put_profile_skill(scope, attrs, confirm: true) do
      {:noreply, load(socket, only: skill_id)}
    else
      _ -> {:noreply, put_flash(socket, :error, "That level or number of years was not valid.")}
    end
  end

  def handle_event("confirm", %{"id" => id}, socket) do
    scope = socket.assigns.current_scope

    with {:ok, skill_id} <- Params.parse_id(id),
         {:ok, _row} <- Learners.confirm_profile_skill(scope, skill_id) do
      {:noreply, load(socket, only: skill_id)}
    else
      _ -> {:noreply, put_flash(socket, :error, @not_held)}
    end
  end

  def handle_event("confirm_all", _params, socket) do
    Learners.confirm_all(socket.assigns.current_scope)
    {:noreply, load(socket, reset: true)}
  end

  def handle_event("remove", %{"id" => id}, socket) do
    scope = socket.assigns.current_scope

    with {:ok, skill_id} <- Params.parse_id(id),
         {:ok, _row} <- Learners.remove_profile_skill(scope, skill_id) do
      {:noreply, load(socket, reset: true)}
    else
      _ -> {:noreply, put_flash(socket, :error, @not_held)}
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
          put_flash(socket, :error, "That skill could not be added.")
      end
    end
  end

  defp held?(scope, skill_id), do: skill_id in held_ids(scope)

  defp held_ids(scope), do: scope |> Learners.list_profile() |> Enum.map(& &1.skill_id)

  defp search(socket, q) do
    held = socket.assigns.current_scope |> held_ids() |> MapSet.new()
    q |> Skills.search() |> Enum.reject(&MapSet.member?(held, &1.id))
  end

  defp add_form(q, errors), do: to_form(%{"q" => q}, as: :add, errors: errors)

  # `only` re-inserts one row; `reset` rebuilds every family stream.
  defp load(socket, opts) do
    rows = socket.assigns.current_scope |> Learners.list_profile() |> Enum.map(&build_row/1)
    counts = Map.new(@kinds, fn kind -> {kind, Enum.count(rows, &(&1.kind == kind))} end)

    socket =
      assign(socket,
        counts: counts,
        total: length(rows),
        unconfirmed: Enum.count(rows, &(not &1.confirmed))
      )

    case opts do
      [reset: true] ->
        Enum.reduce(@kinds, socket, fn kind, acc ->
          stream(acc, kind, Enum.filter(rows, &(&1.kind == kind)), reset: true)
        end)

      [only: skill_id] ->
        case Enum.find(rows, &(&1.skill_id == skill_id)) do
          nil -> socket
          row -> stream_insert(socket, row.kind, row)
        end
    end
  end

  defp build_row(%{skill: skill} = profile_skill) do
    %{
      skill_id: skill.id,
      kind: skill.kind,
      name: skill.name,
      level: profile_skill.level,
      years: profile_skill.years,
      last_used_on: profile_skill.last_used_on,
      source: profile_skill.source,
      evidence: profile_skill.evidence,
      confirmed: profile_skill.confirmed,
      form:
        to_form(
          %{
            "skill_id" => skill.id,
            "level" => profile_skill.level,
            "years" => profile_skill.years
          },
          as: :row,
          id: "row-form-#{skill.id}"
        )
    }
  end

  @impl true
  def render(assigns) do
    assigns =
      assign(assigns, kinds: @kinds, family_names: @family_names, level_names: @level_names)

    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      socket={@socket}
      active={:profile}
      hero="your skills"
    >
      <div class="mx-auto max-w-[760px] pt-6">
        <h1
          id="profile-heading"
          class="scroll-mt-20 text-[22px] leading-tight font-heavy tracking-section text-ink"
        >
          Skill profile
        </h1>
        <p class="mt-2 text-lead text-ink-2">
          What you know, how well, and where we learned it. Anything marked Inferred is a guess until you confirm it.
        </p>

        <.form
          id="add-skill-form"
          for={@add_form}
          phx-change="search"
          phx-submit="add"
          class="mt-6"
          autocomplete="off"
        >
          <.input
            id="add-skill-q"
            field={@add_form[:q]}
            type="search"
            label="Add a skill"
            placeholder="Search skills, for example Elixir"
            phx-debounce="150"
            class="scroll-mt-20 block h-11 w-full rounded-btn border border-line-strong bg-white px-3 text-ink placeholder:text-muted focus:border-ink-2 focus:shadow-input-focus focus:outline-none"
          />
        </.form>
        <p :if={@searched? and not @results?} id="search-empty" class="mt-1 text-small text-muted">
          No skill matches that name, or you already have it.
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

        <div class="mt-8 flex items-center justify-between gap-4">
          <h2 class="text-title font-semibold text-ink">
            Your skills <span class="font-normal text-muted">({@total})</span>
          </h2>
          <.button
            :if={@unconfirmed > 0}
            id="confirm-all"
            type="button"
            variant="default"
            phx-click="confirm_all"
          >
            Confirm all ({@unconfirmed})
          </.button>
        </div>

        <p
          :if={@total == 0}
          id="profile-empty"
          class="mt-4 rounded-card border border-dashed border-line-strong p-5 text-ink-2"
        >
          Nothing here yet. Search for a skill above and press Enter to add your first one.
        </p>

        <section
          :for={kind <- @kinds}
          id={"family-#{kind}"}
          hidden={@counts[kind] == 0}
          aria-labelledby={"family-#{kind}-title"}
          class="mt-6"
        >
          <h3
            id={"family-#{kind}-title"}
            class="mb-2 text-caption font-semibold tracking-wide text-muted uppercase"
          >
            {@family_names[kind]}
          </h3>
          <ul id={"family-#{kind}-list"} phx-update="stream" class="divide-y divide-line">
            <li
              :for={{dom_id, row} <- @streams[kind]}
              id={dom_id}
              class="scroll-mt-20 py-4"
            >
              <.skill_row row={row} level_names={@level_names} />
            </li>
          </ul>
        </section>

        <.button id="to-goal" navigate={~p"/goal"} variant="default" class="mt-8 mb-16">
          Next: set your goal
        </.button>
      </div>
    </Layouts.app>
    """
  end

  attr :row, :map, required: true
  attr :level_names, :list, required: true

  defp skill_row(assigns) do
    {source_label, source_icon} = Map.fetch!(@sources, assigns.row.source)
    assigns = assign(assigns, source_label: source_label, source_icon: source_icon)

    ~H"""
    <div class="flex flex-wrap items-start justify-between gap-x-6 gap-y-2">
      <div class="min-w-0">
        <p class="flex flex-wrap items-center gap-2">
          <span class="text-title font-semibold text-ink">{@row.name}</span>
          <span
            id={"source-#{@row.skill_id}"}
            class="inline-flex h-[22px] items-center gap-1 rounded-full bg-white px-2 text-caption font-medium text-ink-2 ring-1 ring-line-strong ring-inset"
          >
            <.icon name={@source_icon} class="size-3 text-muted" /> {@source_label}
          </span>
          <span
            :if={!@row.confirmed}
            data-inferred
            class="inline-flex h-[22px] items-center rounded-full border border-dashed border-ink-2 px-2 text-caption font-medium text-ink-2"
          >
            Inferred
          </span>
        </p>
        <p :if={@row.evidence} id={"evidence-#{@row.skill_id}"} class="mt-1 text-small text-muted">
          {@row.evidence}
        </p>
        <p :if={@row.last_used_on} class="mt-1 text-small text-muted">
          Last used {Calendar.strftime(@row.last_used_on, "%b %Y")}
        </p>
      </div>

      <.form
        id={@row.form.id}
        for={@row.form}
        phx-change="update_row"
        class="flex items-end gap-4"
      >
        <input type="hidden" name={@row.form[:skill_id].name} value={@row.skill_id} />
        <div>
          <span id={"levels-label-#{@row.skill_id}"} class="sr-only">{@row.name} level</span>
          <div
            id={"levels-#{@row.skill_id}"}
            role="radiogroup"
            aria-labelledby={"levels-label-#{@row.skill_id}"}
            class="flex"
          >
            <%= for n <- 1..5 do %>
              <input
                type="radio"
                class="peer sr-only"
                id={"level-#{@row.skill_id}-#{n}"}
                name={@row.form[:level].name}
                value={n}
                checked={@row.level == n}
              />
              <label
                for={"level-#{@row.skill_id}-#{n}"}
                class="flex h-6 w-5 cursor-pointer items-center justify-center rounded-hair peer-focus-visible:outline-2 peer-focus-visible:outline-offset-1 peer-focus-visible:outline-ink"
              >
                <span class="sr-only">{n}, {Enum.at(@level_names, n - 1)}</span>
                <span
                  aria-hidden="true"
                  class={[
                    "block h-2 w-4 rounded-hair transition-colors duration-(--dur-fast)",
                    if(n <= @row.level, do: "bg-ink-2", else: "bg-line"),
                    n <= @row.level && !@row.confirmed &&
                      "outline-1 -outline-offset-2 outline-white outline-dashed"
                  ]}
                />
              </label>
            <% end %>
          </div>
          <p class="mt-0.5 text-caption text-muted">
            Level {@row.level} of 5, {Enum.at(@level_names, @row.level - 1)}
          </p>
        </div>
        <.input
          id={"years-#{@row.skill_id}"}
          field={@row.form[:years]}
          type="number"
          label="Years"
          min="0"
          max="80"
          step="0.5"
          phx-debounce="400"
          class="block h-9 w-20 rounded-btn border border-line-strong bg-white px-2 text-ink focus:border-ink-2 focus:shadow-input-focus focus:outline-none"
        />
      </.form>
    </div>
    <div class="mt-2 flex items-center gap-2">
      <.button
        :if={!@row.confirmed}
        id={"confirm-#{@row.skill_id}"}
        type="button"
        variant="small"
        phx-click="confirm"
        phx-value-id={@row.skill_id}
      >
        Confirm
      </.button>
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
