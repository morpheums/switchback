defmodule SwitchbackWeb.PathLive do
  @moduledoc "Learning path: the steps in order with hours, sessions and dates, the finish date and the time budget."
  use SwitchbackWeb, :live_view

  alias Switchback.{Clock, Learners, Paths, Skills}
  alias SwitchbackWeb.Params

  @weekday_names ~w(Mon Tue Wed Thu Fri Sat Sun)

  on_mount {SwitchbackWeb.LearnerAuth, :require_scope}

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket), do: Paths.subscribe(socket.assigns.current_scope)

    socket =
      socket
      |> assign(
        page_title: "Learning path",
        goal: Learners.get_goal(socket.assigns.current_scope),
        open_id: nil
      )
      |> load()

    {:ok, socket, layout: false}
  end

  @impl true
  def handle_event("toggle", %{"id" => id}, socket) do
    case Params.parse_id(id) do
      {:ok, id} when id == socket.assigns.open_id -> {:noreply, assign(socket, open_id: nil)}
      {:ok, id} -> {:noreply, assign(socket, open_id: id)}
      :error -> {:noreply, socket}
    end
  end

  defp load(socket) do
    scope = socket.assigns.current_scope

    case socket.assigns.goal && Paths.current_with_version(scope) do
      {:ok, %{plan: plan}} ->
        graph = Skills.graph(scope)
        rows = rows(plan, graph)

        assign(socket,
          plan: plan,
          rows: rows,
          saved_hours: saved_hours(rows),
          nothing?: rows == []
        )

      _ ->
        assign(socket, plan: nil, rows: [], saved_hours: 0, nothing?: false)
    end
  end

  # Steps already at target stay in the plan with no hours; the table lists only what is left to learn.
  defp rows(plan, graph) do
    slots = Enum.filter(plan.schedule.steps, &(&1.step.held_level < &1.step.target_level))
    numbered = slots |> Enum.with_index(1) |> Map.new(fn {s, n} -> {s.step.skill_id, n} end)
    items = Map.new(plan.gap_items, &{&1.skill_id, &1})

    for {slot, number} <- Enum.with_index(slots, 1) do
      step = slot.step
      needs = Map.get(graph.hard, step.skill_id, [])

      %{
        id: step.skill_id,
        number: number,
        step: step,
        slot: slot,
        estimate: plan.estimates[step.skill_id],
        current?: number == 1,
        needs: for(id <- needs, n = numbered[id], do: %{number: n, name: name_of(slots, id)}),
        credit: items[step.skill_id] && items[step.skill_id].skip_credit
      }
    end
  end

  defp name_of(slots, id), do: Enum.find_value(slots, &(&1.step.skill_id == id && &1.step.skill_name))

  defp saved_hours(rows) do
    rows |> Enum.flat_map(&List.wrap(&1.credit)) |> Enum.sum_by(& &1.hours)
  end

  defp path_to(path),
    do: Phoenix.VerifiedRoutes.unverified_path(SwitchbackWeb.Endpoint, SwitchbackWeb.Router, path)

  defp date(nil), do: nil
  defp date(date), do: Calendar.strftime(date, "%a %-d %b %Y")

  defp short(date), do: Calendar.strftime(date, "%-d %b")

  defp days_label(days) do
    names = Enum.map(days, &Enum.at(@weekday_names, &1 - 1))
    run? = days |> Enum.chunk_every(2, 1, :discard) |> Enum.all?(fn [a, b] -> b == a + 1 end)

    cond do
      length(days) == 7 -> "every day"
      run? and length(days) > 2 -> "#{hd(names)} to #{List.last(names)}"
      true -> Enum.join(names, ", ")
    end
  end

  defp count(n, word), do: "#{n} #{word}#{if n == 1, do: "", else: "s"}"

  defp finish_line(plan, rows, learner) do
    [
      "#{count(length(rows), "step")}, #{plan.total_hours} h.",
      plan.finish_date &&
        "Finish #{date(plan.finish_date)} at #{learner.minutes_per_day} minutes a day."
    ]
    |> Enum.filter(& &1)
    |> Enum.join(" ")
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      socket={@socket}
      active={:path}
      done={[:profile, :gap]}
      ribbon={:progress}
      goal={@goal}
      hero="your steps"
    >
      <.focus_listener />
      <.chapter>
        <h1
          id="path-heading"
          class="scroll-mt-20 text-(length:--text-page) leading-[1.1] font-heavy tracking-page"
        >
          Learning path
        </h1>
        <p :if={!@goal} id="path-no-goal" class="mt-2.5 max-w-[54ch] text-lead text-ink-2">
          No goal yet. Set one to see what you need.
        </p>
        <p :if={@nothing?} id="path-nothing" class="mt-2.5 max-w-[54ch] text-lead text-ink-2">
          Nothing to learn yet: you already meet the goal.
        </p>
        <p :if={@plan && !@nothing?} id="path-lede" class="mt-2.5 max-w-[54ch] text-lead text-ink-2">
          {count(length(@rows), "step")} to the goal. You finish on
          <b id="finish-date" class="font-semibold text-ink">{date(@plan.finish_date)}</b>:
          {count(@plan.weeks, "week")} at {@current_scope.learner.minutes_per_day} minutes a day, {days_label(
            @current_scope.learner.weekdays
          )}.
          <span :if={@saved_hours > 0}>
            What you already know saves <b class="font-semibold text-target-ink">{@saved_hours} h</b>.
          </span>
        </p>
        <:field>
          <.continue_field
            :if={!@goal}
            title="Next: choose a goal"
            meta="A learning path starts from a goal."
          >
            <.button id="to-goal" navigate={~p"/goal"} variant="go">
              Set a goal <.icon name="hero-arrow-right" class="size-3.5" />
            </.button>
          </.continue_field>
          <.continue_field
            :if={@nothing?}
            title="First: raise a target"
            meta="Raise a target or add a skill on Goal to get a path."
          >
            <.button id="to-goal" navigate={~p"/goal"} variant="go">
              Back to Goal <.icon name="hero-arrow-right" class="size-3.5" />
            </.button>
          </.continue_field>
          <.continue_field
            :if={@plan && !@nothing?}
            title="Next: your progress check"
            meta={finish_line(@plan, @rows, @current_scope.learner)}
          >
            <.button id="to-progress" navigate={path_to("/progress")} variant="go">
              Open Progress check <.icon name="hero-arrow-right" class="size-3.5" />
            </.button>
          </.continue_field>
        </:field>
      </.chapter>

      <.card :if={@plan && !@nothing?} id="schedule-card" aria-labelledby="schedule-title">
        <.card_head id="schedule-title" title="Schedule" />
        <div id="schedule-chart-slot" class="px-5 pb-4.5"></div>
      </.card>

      <section :if={@plan && !@nothing?} id="steps-section" aria-labelledby="steps-heading">
        <h2 id="steps-heading" class="px-1 pb-3 text-title font-semibold tracking-title">
          Steps<span class="ml-1.5 font-normal text-muted">{length(@rows)}</span>
        </h2>
        <div class="overflow-x-auto">
          <table id="steps-table" class="w-full min-w-170 table-fixed border-collapse text-small">
            <caption class="sr-only">
              The steps in the order you learn them: level, dates and hours. Open a step for what it needs first, the math and the why.
            </caption>
            <colgroup>
              <col />
              <col style="width: 88px" />
              <col style="width: 176px" />
              <col style="width: 72px" />
              <col style="width: 48px" />
            </colgroup>
            <thead>
              <tr class="text-caption font-label text-muted">
                <th scope="col" class={[th(), "text-left"]}>Step</th>
                <th scope="col" class={[th(), "text-left"]}>Level</th>
                <th scope="col" class={[th(), "text-left"]}>Dates</th>
                <th scope="col" class={[th(), "text-right"]}>Time</th>
                <th scope="col" class={th()}><span class="sr-only">Details</span></th>
              </tr>
            </thead>
            <.step_group :for={row <- @rows} row={row} open?={row.id == @open_id} />
            <tfoot>
              <tr>
                <th scope="row" colspan="3" class="px-3 pt-3 text-left font-semibold">In all</th>
                <td id="steps-total" class="px-3 pt-3 text-right font-semibold tabular-nums">
                  <span class="sr-only">In all </span>{@plan.total_hours} h
                </td>
                <td></td>
              </tr>
            </tfoot>
          </table>
        </div>
      </section>
    </Layouts.app>
    """
  end

  defp th, do: "h-8.5 truncate border-b border-line-strong px-3"
  defp td, do: "h-12 border-b border-line px-3 align-middle whitespace-nowrap"

  attr :row, :map, required: true
  attr :open?, :boolean, required: true

  defp step_group(assigns) do
    ~H"""
    <tbody id={"step-#{@row.id}"} data-current={@row.current?}>
      <tr class={[@open? && "bg-page shadow-card"]}>
        <th scope="row" class={[td(), "relative text-left font-normal"]}>
          <.ribbon :if={@row.current?} class="absolute top-0 -left-0.5" />
          <span class="flex items-center gap-2.5">
            <span
              aria-hidden="true"
              class="grid size-5.5 shrink-0 place-items-center rounded-full bg-primary-soft text-tick font-heavy text-ink-2"
            >
              {@row.number}
            </span>
            <span class="truncate text-title font-semibold tracking-title text-ink">
              <span class="sr-only">Step {@row.number}: </span>{@row.step.skill_name}<span
                :if={@row.current?}
                class="sr-only"
              >, continue here</span>
            </span>
          </span>
        </th>
        <td data-level class={[td(), "text-ink-2 tabular-nums"]}>
          {@row.step.held_level} → {@row.step.target_level}
        </td>
        <td data-dates class={[td(), "text-ink-2"]}>
          <.dates slot={@row.slot} />
        </td>
        <td data-hours class={[td(), "text-right font-semibold tabular-nums"]}>
          {@row.estimate.total} h
        </td>
        <td class={[td(), "pr-1 pl-2 text-right"]}>
          <.button
            id={"open-#{@row.id}"}
            type="button"
            variant="icon"
            phx-click="toggle"
            phx-value-id={@row.id}
            aria-expanded={to_string(@open?)}
            aria-controls={"step-detail-#{@row.id}"}
            aria-label={"#{if @open?, do: "Close", else: "Open"} #{@row.step.skill_name}"}
          >
            <.icon
              name="hero-chevron-down-micro"
              class={["size-4 transition-transform duration-200", @open? && "rotate-180"]}
            />
          </.button>
        </td>
      </tr>
      <tr :if={@open?} id={"step-detail-#{@row.id}"} class="bg-page shadow-card">
        <td colspan="5" class="px-3 pt-1 pb-4 pl-11">
          <.detail row={@row} />
        </td>
      </tr>
    </tbody>
    """
  end

  attr :slot, :any, required: true

  defp dates(%{slot: %{start_date: nil}} = assigns) do
    ~H|<span aria-hidden="true" class="text-muted">—</span><span class="sr-only">No time</span>|
  end

  defp dates(assigns) do
    assigns = assign(assigns, today?: assigns.slot.start_date == Clock.today())

    ~H"""
    <span class="tabular-nums">
      <b :if={@today?} class="font-semibold text-primary">Today</b>
      <span :if={!@today?}>{short(@slot.start_date)}</span>
      <span aria-hidden="true" class="px-1 text-muted">→</span><span class="sr-only"> to </span>
      {short(@slot.end_date)}
    </span>
    """
  end

  attr :row, :map, required: true

  defp detail(assigns) do
    ~H"""
    <div class="grid gap-3">
      <dl class="grid grid-cols-[auto_1fr] gap-x-6 gap-y-1.5 text-small">
        <dt class="text-caption font-label text-muted">Needs first</dt>
        <dd class="flex flex-wrap gap-x-4 text-ink-2">
          <span :if={@row.needs == []}>Nothing</span>
          <span :for={dep <- @row.needs} class="inline-flex items-center gap-1.5">
            <span
              aria-hidden="true"
              class="grid size-4.5 place-items-center rounded-full bg-primary-soft text-tick font-heavy"
            >
              {dep.number}
            </span>
            <span class="sr-only">Step {dep.number}, </span>{dep.name}
          </span>
        </dd>
        <dt class="text-caption font-label text-muted">Helped by</dt>
        <dd class="text-ink-2">
          <%= if @row.credit do %>
            {@row.credit.skill_name}
            <b class="font-semibold text-ink"><span class="sr-only">level </span>{@row.credit.level}</b>
            · {@row.credit.percent}% of the step skipped
          <% else %>
            Nothing you know
          <% end %>
        </dd>
      </dl>
      <p class="text-small text-muted">{@row.estimate.reason}</p>
      <p class="max-w-[62ch] text-small leading-relaxed text-ink-2">{@row.step.reason}</p>
    </div>
    """
  end
end
