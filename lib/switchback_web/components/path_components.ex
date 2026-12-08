defmodule SwitchbackWeb.PathComponents do
  @moduledoc """
  The Learning path page's markup: the heading and its next-step field, the schedule card with its
  budget drawer, and the steps table.

  The host LiveView handles `"toggle_budget"`, `"budget_change"`, `"toggle_day"`, `"toggle_history"`,
  `"restore_version"`, `"clear_pin"`, `"undo_move"`, `"toggle"`, `"move"`, `"take_route"`,
  `"dismiss_rule"` and `"move_anyway"`.
  """
  use SwitchbackWeb, :html

  import SwitchbackWeb.GapComponents, only: [credit_source: 1]
  import SwitchbackWeb.PlanComponents, only: [count: 2, date: 1]
  import SwitchbackWeb.ScheduleChart
  import SwitchbackWeb.SessionComponents, only: [session_link: 1]

  alias Switchback.Learners.Scope
  alias Switchback.Paths
  alias Switchback.Paths.PlanVersion
  alias Switchback.Planning.Plan
  alias SwitchbackWeb.{Format, LevelLine, PathBudget}

  @weekday_names ~w(Mon Tue Wed Thu Fri Sat Sun)
  @weekday_full ~w(Monday Tuesday Wednesday Thursday Friday Saturday Sunday)

  attr :goal, :any, required: true, doc: "the learner's `Goal`, or nil"
  attr :plan, Plan, default: nil
  attr :rows, :list, required: true
  attr :nothing?, :boolean, required: true
  attr :saved_hours, :integer, required: true
  attr :today, Date, required: true
  attr :today_info, :map, default: nil
  attr :current_scope, Scope, required: true

  def path_chapter(assigns) do
    ~H"""
    <.chapter>
      <h1
        id="path-heading"
        class="scroll-mt-20 text-(length:--text-page) leading-[1.1] font-heavy tracking-page"
      >
        Learning path
      </h1>
      <p :if={!@goal} id="path-no-goal" class="mt-2.5 max-w-[66ch] text-lead text-ink-2">
        No goal yet. Set one to see what you need.
      </p>
      <p :if={@nothing?} id="path-nothing" class="mt-2.5 max-w-[66ch] text-lead text-ink-2">
        Nothing to learn yet: you already meet the goal.
      </p>
      <p :if={@plan && !@nothing?} id="path-lede" class="mt-2.5 max-w-[66ch] text-lead text-ink-2">
        {count(length(@rows), "step")} to the goal. You finish on <b
          id="finish-date"
          class="font-semibold text-ink"
        ><.tween id="finish-date-text" value={Format.weekday_date(@plan.finish_date, @today)} /></b>: {count(
          @plan.weeks,
          "week"
        )} at {@current_scope.learner.minutes_per_day}&nbsp;minutes a day, {days_label(
          @current_scope.learner.weekdays
        )}.
        <span :if={@saved_hours > 0}>
          What you already know saves <b class="font-semibold text-transfer"><.tween id="path-saved-hours" value={@saved_hours} unit=" h" /></b>.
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
        <.session_link
          :if={@plan && !@nothing?}
          today={@today_info}
          date={@today}
          minutes={@current_scope.learner.minutes_per_day}
        />
      </:field>
    </.chapter>
    """
  end

  attr :pinned, :integer, default: nil, doc: "the pinned step's skill id"
  slot :inner_block, required: true

  def path_views(assigns) do
    ~H"""
    <div id="path-views" class="contents" phx-hook=".ConnectedViews" data-pinned={@pinned}>
      <script :type={Phoenix.LiveView.ColocatedHook} name=".ConnectedViews">
        export default {
          mounted() {
            const step = (e) => e.target.closest?.("[data-step]")
            const set = (key, show) => (e) => {
              const el = step(e)
              if (!el || el.contains(e.relatedTarget)) return
              this[key] = show ? el.dataset.step : null
              this.paint()
            }
            this.el.addEventListener("pointerover", set("hover", true))
            this.el.addEventListener("pointerout", set("hover", false))
            this.el.addEventListener("focusin", set("focus", true))
            this.el.addEventListener("focusout", set("focus", false))
            this.el.addEventListener("keydown", (e) => {
              if (e.key === "Escape" && this.el.dataset.pinned) {
                this.focus = null
                return this.pushEvent("clear_pin", {})
              }
              this.roam(e)
            })
            // Server patches strip the attributes painted here, so repaint after each one.
            this.watch = new MutationObserver(() => this.paint())
            this.watch.observe(this.el, {subtree: true, childList: true, attributes: true, attributeFilter: ["data-lit", "data-pinned"]})
            this.paint()
          },
          destroyed() { this.watch.disconnect() },
          paint() {
            const id = this.hover || this.focus || this.el.dataset.pinned || null
            const steps = [...this.el.querySelectorAll("[data-step]")]
            const card = steps.find((el) => el.tagName === "TBODY" && el.dataset.step === id)
            const needs = (card?.dataset.needs || "").split(" ")
            for (const el of steps) {
              const lit = !id ? null : el.dataset.step === id ? "on" : needs.includes(el.dataset.step) ? "need" : "off"
              if (el.getAttribute("data-lit") !== lit) lit ? el.setAttribute("data-lit", lit) : el.removeAttribute("data-lit")
            }
          },
          updated() { this.settle() },
          settle() {
            if (!this.rest) return
            const bars = [...this.el.querySelectorAll(this.rest.q)]
            const next = bars[Math.min(this.rest.at, bars.length - 1)]
            if (next) bars.forEach((bar) => { const t = bar === next ? 0 : -1; if (bar.tabIndex !== t) bar.tabIndex = t })
          },
          roam(e) {
            const sets = ["#schedule-plot button[data-step]", "#steps-table [data-step-button]"]
            const q = sets.find((q) => [...this.el.querySelectorAll(q)].includes(document.activeElement))
            const bars = q ? [...this.el.querySelectorAll(q)] : []
            const at = bars.indexOf(document.activeElement)
            const vertical = bars.length > 0 && bars[0].matches("[data-step-button]")
            const keys = vertical ? {ArrowDown: at + 1, ArrowUp: at - 1} : {ArrowRight: at + 1, ArrowDown: at + 1, ArrowLeft: at - 1, ArrowUp: at - 1}
            const to = {...keys, Home: 0, End: bars.length - 1}[e.key]
            if (at < 0 || to === undefined) return
            e.preventDefault()
            const next = bars[Math.max(0, Math.min(to, bars.length - 1))]
            this.rest = {q, at: bars.indexOf(next)}
            this.settle()
            next.focus()
          }
        }
      </script>
      {render_slot(@inner_block)}
    </div>
    """
  end

  attr :plan, Plan, required: true
  attr :rows, :list, required: true
  attr :version, PlanVersion, required: true
  attr :history, :list, required: true
  attr :history_open?, :boolean, required: true
  attr :budget_open?, :boolean, required: true
  attr :budget_form, Phoenix.HTML.Form, required: true
  attr :minutes_error, :string, default: nil
  attr :days_message, :string, default: nil
  attr :alternative, :map, default: nil
  attr :pinned, :integer, default: nil, doc: "the pinned step's skill id"
  attr :today, Date, required: true
  attr :current_scope, Scope, required: true

  def schedule_card(assigns) do
    ~H"""
    <.card id="schedule-card" aria-labelledby="schedule-title">
      <.card_head id="schedule-title" title="Schedule">
        <:tools>
          <.button
            id="budget-toggle"
            type="button"
            phx-click="toggle_budget"
            aria-expanded={to_string(@budget_open?)}
            aria-controls="budget-drawer"
          >
            {@current_scope.learner.minutes_per_day}&nbsp;min a day · {days_label(
              @current_scope.learner.weekdays
            )}
            <.icon
              name="hero-chevron-down-micro"
              class={["size-3 transition-transform duration-200", @budget_open? && "rotate-180"]}
            />
          </.button>
          <.button
            id="history-toggle"
            type="button"
            phx-click="toggle_history"
            aria-expanded={to_string(@history_open?)}
            aria-controls="history-list"
            aria-label={"Path version #{@version.number}. #{if @history_open?, do: "Close", else: "Open"} history"}
          >
            <b class="font-semibold">v{@version.number}</b> History
          </.button>
        </:tools>
      </.card_head>
      <ol
        :if={@history_open?}
        id="history-list"
        aria-label="Path history"
        class="mx-5 mb-4 rounded-md bg-sunken px-4 py-1.5 text-small"
      >
        <li
          :for={entry <- @history}
          id={"version-#{entry.number}"}
          class="flex flex-wrap items-baseline gap-x-3 py-2"
        >
          <b class="font-semibold">v{entry.number}<span :if={entry.current?}> · current</span></b>
          <span class="min-w-0 flex-1 text-ink-2">{entry.note}</span>
          <.button
            :if={!entry.current?}
            id={"restore-#{entry.number}"}
            type="button"
            variant="small"
            phx-click="restore_version"
            phx-value-number={entry.number}
            aria-label={"Restore version #{entry.number}"}
          >
            Restore
          </.button>
        </li>
      </ol>
      <.budget_drawer
        :if={@budget_open?}
        form={@budget_form}
        learner={@current_scope.learner}
        error={@minutes_error}
        message={@days_message}
        alternative={@alternative}
      />
      <div id="schedule-chart-slot" class="px-5 pb-4.5">
        <.schedule_chart
          rows={@rows}
          today={@today}
          finish={@plan.finish_date}
          minutes={@current_scope.learner.minutes_per_day}
          weekdays={@current_scope.learner.weekdays}
          ghost={if(@budget_open?, do: @alternative)}
          pinned={@pinned}
        />
      </div>
    </.card>
    """
  end

  attr :plan, Plan, required: true
  attr :rows, :list, required: true
  attr :pinned, :integer, default: nil, doc: "the pinned step's skill id"
  attr :missing_step, :integer, default: nil
  attr :status, :map, default: nil
  attr :action_error, :any, default: nil
  attr :rule, :map, default: nil
  attr :numbers, :map, required: true
  attr :today, Date, required: true
  attr :today_info, :map, default: nil, doc: "`Paths.today/3`; its session numbers today's step"

  def steps_section(assigns) do
    assigns =
      assign(assigns,
        session: assigns.today_info && assigns.today_info.session,
        tab_stop_id: tab_stop_id(assigns.pinned, assigns.rows),
        last_kind: assigns.rows |> List.last() |> then(&(&1 && &1.skill.kind)) || :tool,
        kinds: assigns.rows |> Enum.map(& &1.skill.kind) |> Enum.uniq(),
        interchange?: Enum.any?(assigns.rows, &(&1.helper != nil))
      )

    ~H"""
    <.card id="steps-section" aria-labelledby="steps-heading">
      <.card_head id="steps-heading" title="Your route" count={length(@rows)}>
        <LevelLine.family_key
          id="route-key"
          kinds={@kinds}
          here
          interchange={@interchange?}
        />
      </.card_head>
      <p
        :if={@missing_step}
        id="step-missing"
        role="status"
        class="px-5 pb-2 text-small text-ink-2"
      >
        No step {@missing_step}
      </p>
      <div
        id="steps-status"
        role="status"
        class="mx-5 mb-2 flex min-h-0 flex-wrap items-center gap-x-3 text-small text-ink-2 empty:hidden"
      >
        <%= if @status do %>
          <span>{@status.text}</span>
          <.button id="undo-move" type="button" variant="small" phx-click="undo_move">Undo</.button>
        <% end %>
      </div>
      <.action_error id="path-action-error" message={@action_error} />
      <div class="relative overflow-x-auto px-2 pb-2 [container:steps/inline-size]">
        <table id="steps-table" class="w-full min-w-185 table-fixed border-collapse text-small">
          <caption class="sr-only">
            The steps in the order you learn them, drawn as one line with a station per step: a double ring where a skill you know shortens the step. Level, dates and hours. Open a step for what it needs first, the math and the why.
          </caption>
          <colgroup>
            <col style="width: 56px" />
            <col />
            <col style="width: 150px" />
            <col style="width: 176px" />
            <col style="width: 72px" />
            <col style="width: 48px" />
          </colgroup>
          <thead>
            <tr class="text-caption font-label text-muted">
              <th scope="col" class="h-8.5 border-b border-line-strong">
                <span class="sr-only">Station</span>
              </th>
              <th scope="col" class={[th_class(), "text-left"]}>Step</th>
              <th scope="col" data-col="level" class={[th_class(), "text-left"]}>Have → need</th>
              <th scope="col" class={[th_class(), "text-left"]}>Dates</th>
              <th scope="col" class={[th_class(), "text-right"]}>Time</th>
              <th scope="col" class={th_class()}><span class="sr-only">Details</span></th>
            </tr>
          </thead>
          <.step_group
            :for={row <- @rows}
            :key={row.id}
            row={row}
            today={@today}
            open?={row.id == @pinned}
            session={@session}
            tab_stop?={row.id == @tab_stop_id}
            rule={@rule}
            numbers={@numbers}
          />
          <tfoot>
            <tr data-terminus-row>
              <td
                data-cell="seg"
                class="relative p-0 before:absolute before:top-0 before:bottom-1/2 before:left-[calc(50%-3px)] before:w-1.5 before:bg-(--fam)"
                style={fam(@last_kind)}
              >
                <span
                  class="relative z-1 mx-auto block h-2 w-6 rounded-full bg-(--fam)"
                  aria-hidden="true"
                ></span>
              </td>
              <th scope="row" colspan="3" class="h-16 px-3 text-left font-normal" data-cell="terminus">
                <span id="steps-terminus" class="text-title font-bold">
                  Arrive {Format.weekday_date(@plan.finish_date, @today)}
                  <span class="ml-2 text-base font-normal text-muted">{count(@plan.weeks, "week")} from today</span>
                </span>
              </th>
              <td id="steps-total" data-cell="hours" class="px-3 text-right font-bold tabular-nums">
                <span class="sr-only">In all </span><.tween
                  id="steps-total-hours"
                  value={@plan.total_hours}
                  unit=" h"
                />
              </td>
              <td></td>
            </tr>
          </tfoot>
        </table>
      </div>
    </.card>
    """
  end

  defp days_label(days) do
    names = Enum.map(days, &Enum.at(@weekday_names, &1 - 1))
    run? = days |> Enum.chunk_every(2, 1, :discard) |> Enum.all?(fn [a, b] -> b == a + 1 end)

    cond do
      length(days) == 7 -> "every day"
      run? and length(days) > 2 -> "#{hd(names)} to #{List.last(names)}"
      true -> Enum.join(names, ", ")
    end
  end

  defp tab_stop_id(nil, [%{id: id} | _rows]), do: id
  defp tab_stop_id(pinned, _rows), do: pinned

  defp td, do: "h-16 border-b border-line px-3 align-middle whitespace-nowrap"

  attr :form, Phoenix.HTML.Form, required: true
  attr :learner, :map, required: true
  attr :error, :string, default: nil
  attr :message, :string, default: nil
  attr :alternative, :map, default: nil

  defp budget_drawer(assigns) do
    assigns =
      assign(assigns,
        presets: PathBudget.presets(),
        other?: assigns.form[:minutes].value == "other",
        days: Enum.zip([1..7, @weekday_names, @weekday_full])
      )

    ~H"""
    <div
      id="budget-drawer"
      class="mx-5 mb-4 grid gap-x-8 gap-y-3 rounded-md bg-sunken px-4 py-3.5 min-[900px]:grid-cols-[auto_auto_minmax(0,1fr)] min-[900px]:items-end"
    >
      <.form id="budget-form" for={@form} phx-change="budget_change" phx-submit="budget_change">
        <fieldset class="m-0 min-w-0 border-0 p-0">
          <legend class="mb-1.5 text-caption font-label text-muted">Minutes a day</legend>
          <div class="flex flex-wrap items-end gap-3">
            <div class="inline-flex gap-0.5 rounded-lg border border-line bg-page p-0.75">
              <label :for={minutes <- @presets} class="relative">
                <input
                  type="radio"
                  id={"minutes-#{minutes}"}
                  name={@form[:minutes].name}
                  value={minutes}
                  checked={@form[:minutes].value == to_string(minutes)}
                  class="peer absolute inset-0 m-0 cursor-pointer opacity-0"
                />
                <span class={segment()}>{minutes}<span class="sr-only"> minutes</span></span>
              </label>
              <label class="relative">
                <input
                  type="radio"
                  id="minutes-other"
                  name={@form[:minutes].name}
                  value="other"
                  checked={@other?}
                  class="peer absolute inset-0 m-0 cursor-pointer opacity-0"
                />
                <span class={segment()}>Other</span>
              </label>
            </div>
            <div :if={@other?} class="flex flex-col gap-1">
              <label for="budget-other" class="text-caption font-label text-muted">Minutes</label>
              <input
                id="budget-other"
                type="text"
                inputmode="numeric"
                name={@form[:other].name}
                value={@form[:other].value}
                phx-debounce="400"
                aria-invalid={@error && "true"}
                aria-describedby={@error && "budget-minutes-error"}
                class="block h-9 w-24 rounded-md border border-line-control bg-page px-3 text-right text-ink tabular-nums hover:border-muted focus:border-ink-2 focus:shadow-input-focus focus:outline-none aria-[invalid=true]:border-2 aria-[invalid=true]:border-danger"
              />
            </div>
          </div>
          <p
            :if={@error}
            id="budget-minutes-error"
            role="alert"
            class="mt-1.5 flex items-start gap-1.5 text-base font-medium text-danger"
          >
            <.icon name="hero-exclamation-circle" class="mt-0.5 size-4 shrink-0" />
            <span>{@error}</span>
          </p>
        </fieldset>
      </.form>
      <div>
        <span id="days-label" class="mb-1.5 block text-caption font-label text-muted">
          Study days
        </span>
        <div
          id="days-toolbar"
          role="toolbar"
          aria-labelledby="days-label"
          phx-hook=".DaysToolbar"
          class="inline-flex gap-0.75 rounded-lg border border-line bg-page p-0.75"
        >
          <script :type={Phoenix.LiveView.ColocatedHook} name=".DaysToolbar">
            export default {
              mounted() {
                this.el.addEventListener("keydown", (event) => {
                  const step = {ArrowRight: 1, ArrowLeft: -1}[event.key]
                  if (!step) return
                  const days = [...this.el.querySelectorAll("button")]
                  const next = days[(days.indexOf(document.activeElement) + step + days.length) % days.length]
                  event.preventDefault()
                  days.forEach((day) => day.tabIndex = day === next ? 0 : -1)
                  next.focus()
                })
              }
            }
          </script>
          <button
            :for={{day, letter, name} <- @days}
            id={"day-#{day}"}
            type="button"
            phx-click="toggle_day"
            phx-value-day={day}
            aria-pressed={to_string(day in @learner.weekdays)}
            aria-label={name}
            tabindex={if(day == (List.first(@learner.weekdays) || 1), do: "0", else: "-1")}
            class={[
              "h-7 w-8 cursor-pointer rounded-sm text-caption transition-colors duration-150 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ink",
              if(day in @learner.weekdays,
                do: "bg-ink font-semibold text-white",
                else: "font-medium text-muted line-through decoration-line-graph hover:text-ink"
              )
            ]}
          >
            {String.first(letter)}
          </button>
        </div>
      </div>
      <p :if={@alternative} id="budget-note" class="self-center text-small text-ink-2">
        At {@alternative.minutes} minutes a day you would finish on <b class="font-semibold text-ink">{date(@alternative.finish)}</b>.
      </p>
      <.link
        id="calendar-export"
        href={~p"/path.ics"}
        class="col-span-full w-fit text-small font-medium text-ink-2 underline underline-offset-2 transition-colors duration-150 hover:text-ink"
      >
        Add the sessions to your calendar (.ics)
      </.link>
      <p
        id="days-message"
        role="status"
        class="col-span-full flex items-center gap-1.5 text-caption text-ink-2 empty:hidden"
      >
        <.icon :if={@message} name="hero-information-circle-micro" class="size-4 shrink-0" />{@message}
      </p>
    </div>
    """
  end

  defp segment do
    "block min-w-13.5 cursor-pointer rounded-sm px-3 py-1 text-center font-medium text-muted transition-colors duration-150 hover:text-ink peer-checked:bg-ink peer-checked:font-semibold peer-checked:text-white peer-focus-visible:outline-2 peer-focus-visible:outline-offset-2 peer-focus-visible:outline-ink"
  end

  attr :row, :map, required: true
  attr :today, Date, required: true
  attr :open?, :boolean, required: true
  attr :session, :map, default: nil
  attr :tab_stop?, :boolean, required: true
  attr :rule, :map, default: nil
  attr :numbers, :map, required: true

  defp step_group(assigns) do
    ~H"""
    <tbody
      id={"step-#{@row.id}"}
      data-current={@row.current?}
      data-step={@row.id}
      data-open={@open? && ""}
      data-needs={Enum.map_join(@row.needs, " ", & &1.skill_id)}
    >
      <tr data-head phx-click="toggle" phx-value-id={@row.id} class="cursor-pointer">
        <td data-cell="seg" class={seg(@row.number == 1)} style={fam(@row.skill.kind)}>
          <LevelLine.station
            number={@row.number}
            kind={@row.skill.kind}
            partial={@row.status == :partial}
            here={@row.current?}
            interchange={@row.helper != nil}
          />
          <span class="sr-only">{station_words(@row)}</span>
        </td>
        <th scope="row" data-cell="step" class={[td(), "text-left font-normal"]}>
          <span class="flex items-center gap-3">
            <.skill_icon
              icon={@row.skill.icon}
              kind={@row.skill.kind}
              custom={@row.skill.custom?}
              size={18}
            />
            <span class="min-w-0">
              <span
                data-part="name"
                class="block truncate text-title font-semibold tracking-title text-ink"
              >
                <span class="sr-only">Step {@row.number}: </span>{@row.step.skill_name}
              </span>
              <span data-part="sub" class="block truncate text-caption text-muted">
                <span class={["font-label", LevelLine.family_text(@row.skill.kind)]}>
                  {LevelLine.family_name(@row.skill.kind)}
                </span>
                <span :if={@row.slot.sessions > 0 and !(@row.current? and @session)}>
                  · {Format.plural(@row.slot.sessions, "session")}
                </span>
                <span
                  :if={@row.current?}
                  id="today-tag"
                  data-session={@session && @session.number}
                  data-of={@session && @session.planned}
                  class="font-semibold text-ink"
                >
                  · today<span :if={@session}>, session {@session.number} of {@session.planned}</span><span class="sr-only">, continue here</span>
                </span>
                <span :if={@row.helper}>
                  · {@row.helper.name} saves
                  <b class="font-semibold text-transfer">{saved_text(@row.saves)}</b>
                </span>
              </span>
            </span>
          </span>
        </th>
        <td data-level data-cell="level" data-label="Level" class={[td(), "text-ink-2 tabular-nums"]}>
          <span class="inline-flex flex-col items-start gap-1">
            <span class="inline-flex items-center gap-2.5">
              <LevelLine.level_meter
                held={@row.step.held_level}
                target={@row.step.target_level}
                kind={@row.skill.kind}
                width={72}
              />
              <span>
                {@row.step.held_level}<span aria-hidden="true"> → </span><span class="sr-only"> to </span>{@row.step.target_level}
              </span>
            </span>
            <LevelLine.estimate_chip :if={@row.estimate?} />
          </span>
        </td>
        <td data-dates data-cell="dates" data-label="Dates" class={[td(), "text-ink-2"]}>
          <.dates slot={@row.slot} today={@today} />
        </td>
        <td data-hours data-cell="hours" class={[td(), "text-right font-bold tabular-nums"]}>
          {@row.estimate.total} h
        </td>
        <td data-cell="open" class={[td(), "pr-1 pl-2 text-right"]}>
          <.button
            id={"open-#{@row.id}"}
            type="button"
            data-step-button
            tabindex={if @tab_stop?, do: "0", else: "-1"}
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
      <tr :if={@open?} id={"step-detail-#{@row.id}"} data-detail>
        <td data-cell="seg" class={seg(false)} style={fam(@row.skill.kind)}></td>
        <td colspan="5" data-cell="detail" class="px-3 pt-1 pb-4">
          <.detail row={@row} rule={@rule} numbers={@numbers} session={@session} />
        </td>
      </tr>
    </tbody>
    """
  end

  defp seg(first?) do
    [
      "relative p-0 text-center before:absolute before:bottom-0 before:left-[calc(50%-3px)] before:w-1.5 before:bg-(--fam)",
      if(first?, do: "before:top-1/2", else: "before:top-0")
    ]
  end

  defp fam(kind), do: "--fam: var(--color-family-#{kind})"

  defp station_words(row) do
    [
      if(row.current?, do: "today, you are here", else: nil),
      if(row.status == :partial, do: "part-way", else: "to learn"),
      row.helper && "shortened by #{row.helper.name}"
    ]
    |> Enum.reject(&is_nil/1)
    |> Enum.join(", ")
  end

  # Estimate's own words for a credit that rounds to no hours.
  defp saved_text(0), do: "less than an hour"
  defp saved_text(hours), do: "#{hours} h"

  defp sessions_text(%{current?: true}, %{planned: planned, done: done, remaining: left}),
    do: "#{Format.plural(planned, "session")} · #{done} done, #{left} left"

  defp sessions_text(row, _session), do: Format.plural(row.slot.sessions, "session")

  attr :slot, :any, required: true
  attr :today, Date, required: true

  defp dates(%{slot: %{start_date: nil}} = assigns) do
    ~H|<span aria-hidden="true" class="text-muted">—</span><span class="sr-only">No time</span>|
  end

  defp dates(assigns) do
    ~H"""
    <span class="tabular-nums">
      <b :if={@slot.start_date == @today} class="font-semibold text-ink">Today</b>
      <span :if={@slot.start_date != @today}>{Format.date(@slot.start_date, @today)}</span>
      <span aria-hidden="true" class="px-1 text-muted">→</span><span class="sr-only"> to </span>
      {Format.date(@slot.end_date, @today)}
    </span>
    """
  end

  attr :row, :map, required: true
  attr :rule, :map, default: nil
  attr :numbers, :map, required: true
  attr :session, :map, default: nil

  defp detail(assigns) do
    ~H"""
    <div class="grid gap-3">
      <dl class="grid grid-cols-[auto_1fr] gap-x-6 gap-y-1.5 text-small">
        <dt class="text-caption font-label text-muted">Needs first</dt>
        <dd id={"needs-first-#{@row.id}"} class="flex flex-wrap gap-x-4 text-ink-2">
          <span :if={@row.needs == []}>Nothing</span>
          <span :for={dep <- @row.needs} class="inline-flex items-center gap-1.5">
            <LevelLine.station number={dep.number} kind={dep.kind} small />
            <span class="sr-only">Step {dep.number}, </span>{dep.name}
          </span>
        </dd>
        <dt class="text-caption font-label text-muted">Helped by</dt>
        <dd id={"helped-by-#{@row.id}"} class="text-ink-2">
          <%= cond do %>
            <% @row.helper -> %>
              {@row.helper.name}
              <b class="font-semibold text-ink"><span class="sr-only">level </span>{@row.helper.level}</b>
              · {@row.helper.percent}% of the step skipped · <.credit_source helper={@row.helper} />
            <% @row.status == :partial -> %>
              You are at level {@row.held} already
            <% true -> %>
              Nothing you know
          <% end %>
        </dd>
        <dt class="text-caption font-label text-muted">Time</dt>
        <dd
          id={"time-#{@row.id}"}
          data-zero={@row.zero}
          data-saved={@row.saves}
          data-net={@row.zero - @row.saves}
          class="text-ink-2"
        >
          <%= if @row.saves > 0 do %>
            {@row.zero} h from zero
            <span :if={@row.already > 0}>
              − <b data-saving class="font-semibold text-transfer">{@row.already} h</b>, you are at level {@row.held}
            </span>
            <span :if={@row.carry > 0 and @row.helper}>
              − <b data-saving class="font-semibold text-transfer">{@row.carry} h</b>, you know {@row.helper.name} at level {@row.helper.level}
            </span>
            = <b class="font-semibold text-ink">{@row.zero - @row.saves} h</b>,
          <% else %>
            {@row.estimate.reason} ·
          <% end %>
          {sessions_text(@row, @session)}
          <LevelLine.estimate_chip :if={@row.estimate?} />
        </dd>
        <dt class="text-caption font-label text-muted">Why here</dt>
        <dd id={"why-here-#{@row.id}"} class="max-w-[62ch] text-ink-2">{@row.step.reason}</dd>
      </dl>
      <div class="flex flex-wrap gap-2">
        <.button
          id={"move-up-#{@row.id}"}
          type="button"
          phx-click="move"
          phx-value-id={@row.id}
          phx-value-dir="up"
          disabled={@row.number == 1}
          title={@row.up_hint && "Needs #{@row.up_hint} first"}
        >
          <.icon name="hero-arrow-up-micro" class="size-3.5" /> Move up
          <span :if={@row.up_hint} id={"up-hint-#{@row.id}"} class="font-normal text-muted">
            · Needs {@row.up_hint} first
          </span>
        </.button>
        <.button
          id={"move-down-#{@row.id}"}
          type="button"
          phx-click="move"
          phx-value-id={@row.id}
          phx-value-dir="down"
          disabled={@row.last?}
          title={@row.down_hint && "#{@row.down_hint} needs #{@row.step.skill_name} first"}
        >
          <.icon name="hero-arrow-down-micro" class="size-3.5" /> Move down
          <span :if={@row.down_hint} id={"down-hint-#{@row.id}"} class="font-normal text-muted">
            · {@row.down_hint} needs it first
          </span>
        </.button>
      </div>
      <.rule_check :if={@rule && @rule.id == @row.id} rule={@rule} row={@row} numbers={@numbers} />
    </div>
    """
  end

  attr :rule, :map, required: true
  attr :row, :map, required: true
  attr :numbers, :map, required: true

  defp rule_check(assigns) do
    ~H"""
    <div
      id="rule-check"
      phx-window-keydown="dismiss_rule"
      phx-key="Escape"
      class="max-w-[62ch] rounded-md border border-coach-line bg-coach px-3.5 py-3 text-small"
    >
      <h4 class="text-caption font-label text-muted">Same rule as the AI coach</h4>
      <p id="rule-text" class="mt-1 text-ink">{rule_text(@rule, @row)}</p>
      <p :if={@rule.kind == :refused} id="rule-chain" class="mt-2 flex flex-wrap items-center gap-2">
        <span class="text-caption font-label text-muted">Chain</span>
        <span
          :for={{link, index} <- Enum.with_index(@rule.chain)}
          class="inline-flex items-center gap-2"
        >
          <span :if={index > 0} class="text-muted">needs</span>
          <span class="inline-flex items-center gap-1.5 font-semibold text-ink">
            <span
              :if={@numbers[link.skill_id]}
              aria-hidden="true"
              class="grid size-4.5 place-items-center rounded-full bg-page text-tick font-heavy"
            >
              {@numbers[link.skill_id]}
            </span>
            {link.name}
          </span>
        </span>
      </p>
      <div class="mt-3 flex flex-wrap gap-2">
        <.button
          :for={{route, index} <- Enum.with_index(Map.get(@rule, :routes, []))}
          id={"route-#{index}"}
          type="button"
          variant="outline"
          phx-click="take_route"
          phx-value-index={index}
        >
          {Paths.route_label(route)}
        </.button>
        <.button
          :if={@rule.kind == :refused}
          id="rule-ok"
          type="button"
          variant="outline"
          phx-click="dismiss_rule"
        >
          OK
        </.button>
        <.button
          :if={@rule.kind == :pushback}
          id="move-anyway"
          type="button"
          variant="outline"
          phx-click="move_anyway"
        >
          Move anyway
        </.button>
        <.button
          :if={@rule.kind == :pushback}
          id="keep-order"
          type="button"
          variant="outline"
          phx-click="dismiss_rule"
        >
          Keep the order
        </.button>
      </div>
    </div>
    """
  end

  defp rule_text(%{kind: :pushback, reason: reason}, _row), do: "#{reason}. Move it anyway?"

  defp rule_text(%{kind: :refused, chain: chain}, row),
    do: Paths.refusal_text(chain, row.id)
end
