defmodule SwitchbackWeb.RouteRows do
  @moduledoc "The route rows: the Gap analysis hero as one fixed table."
  use Phoenix.Component

  import SwitchbackWeb.CoreComponents,
    only: [button: 1, icon: 1, skill_icon: 1, th_class: 0, tween: 1]

  import SwitchbackWeb.GapComponents, only: [check_detail: 1, credit_source: 1]

  alias Phoenix.LiveView.JS
  alias Switchback.Planning.Layout
  alias SwitchbackWeb.LevelLine

  @doc """
  One row per step in route order, then the skipped line, the totals and the unused count.

  The host LiveView handles `"pin"` (`id`), `"clear_pin"`, `"toggle_unused"` and, for removable
  rows, `"remove"` (`id`). Skill names are interpolated, never rendered raw.
  A chevron opens each row's detail; a pinned step with a check opens on its own.
  """
  attr :layout, Layout, required: true
  attr :pinned, :integer, default: nil, doc: "the pinned step's skill id"
  attr :show_unused?, :boolean, default: false
  attr :checks, :map, default: %{}, doc: "skill id to its recorded check"
  attr :today, Date, required: true

  def route_rows(assigns) do
    pinned = Enum.find(assigns.layout.rows, &(&1.skill.skill_id == assigns.pinned))

    assigns =
      assign(assigns,
        prerequisites: MapSet.new((pinned && pinned.needs_first) || [], & &1.number),
        statuses: Map.new(assigns.layout.rows, &{&1.number, &1.status}),
        tab_stop: (pinned || List.first(assigns.layout.rows) || %{skill: %{}}).skill[:skill_id],
        helped?: Enum.any?(assigns.layout.rows, & &1.helper),
        lit?: pinned != nil
      )

    ~H"""
    <div
      id="route-rows"
      phx-hook=".RouteRows"
      role="region"
      aria-labelledby="route-title"
      tabindex="0"
      class="relative px-5 pb-4.5 [container:rows/inline-size]"
    >
      <table id="gap-table" class="w-full table-fixed border-collapse text-small">
        <caption class="sr-only">
          Each step to learn in route order: the level you have against the level you need, the known skill that shortens it, and the hours left. Open a step for what it needs first, any check, and to remove it.
        </caption>
        <colgroup>
          <col style="width: 26%" />
          <col style="width: 176px" />
          <col />
          <col style="width: 84px" />
          <col style="width: 52px" />
        </colgroup>
        <thead>
          <tr class="text-caption font-label text-muted">
            <th scope="col" class={[th_class(), "text-left"]}>Step</th>
            <th scope="col" class={[th_class(), "text-left"]}>Have → need</th>
            <th scope="col" class={[th_class(), "text-left"]}>Helped by what you know</th>
            <th scope="col" class={[th_class(), "text-right"]}>Time</th>
            <th scope="col" class={th_class()}><span class="sr-only">Details</span></th>
          </tr>
        </thead>
        <tbody id="gap-rows">
          <.step_row
            :for={row <- @layout.rows}
            :key={row.skill.skill_id}
            row={row}
            pinned?={row.skill.skill_id == @pinned}
            prerequisite?={MapSet.member?(@prerequisites, row.number)}
            tab_stop?={row.skill.skill_id == @tab_stop}
            lit?={@lit?}
            statuses={@statuses}
            check={@checks[row.skill.skill_id]}
            today={@today}
          />
        </tbody>
        <tfoot>
          <tr :if={@layout.skipped != []} id="held-skills">
            <td colspan="3" class={[td(), "text-ink-2"]}>
              <span class="flex flex-wrap items-center gap-x-2.5 gap-y-1">
                <span
                  aria-hidden="true"
                  class="grid size-7 shrink-0 place-items-center rounded-full bg-target text-white"
                >
                  <.icon name="hero-check-micro" class="size-4" />
                </span>
                <span class="shrink-0">Skipped, you know it:</span>
                <span :for={{skill, i} <- Enum.with_index(@layout.skipped)} class="contents">
                  <span :if={i > 0} aria-hidden="true" class="text-muted">·</span>
                  <span id={"held-#{skill.skill_id}"} class="inline-flex items-center gap-1.5">
                    <.skill_icon icon={skill.icon} kind={skill.kind} custom={skill.custom?} size={18} />
                    <b class="font-semibold text-ink">{skill.name}</b>
                    <b class="font-semibold text-muted"><span class="sr-only">level </span>{skill.level}</b>
                  </span>
                </span>
              </span>
            </td>
            <td class={[td(), "text-right text-caption font-semibold text-transfer"]}>
              <.saved hours={Enum.sum_by(@layout.skipped, & &1.saves)} />
            </td>
            <td class={td()}></td>
          </tr>
          <tr :if={@layout.rows != []} id="route-total">
            <th
              scope="row"
              colspan="3"
              class="h-13 border-t border-line-strong px-3 text-left font-semibold"
            >
              In all
            </th>
            <td id="route-hours" class="h-13 border-t border-line-strong px-3 text-right">
              <b class="font-semibold">{@layout.hours} h</b>
              <span
                id="route-saves"
                class="block text-caption leading-tight font-semibold text-transfer"
              >
                saved
                <.tween id="route-saves-hours" unit=" h">{@layout.saves}</.tween>
              </span>
            </td>
            <td class="h-13 border-t border-line-strong"></td>
          </tr>
        </tfoot>
      </table>

      <div
        :if={@layout.rows != [] and (@layout.unused != [] or not @helped?)}
        class="pt-3.5 text-caption text-muted"
      >
        <p id="route-unused" class="flex flex-wrap items-center gap-x-3 gap-y-1">
          <span :if={not @helped?}>None of the skills you know shortens a step.</span>
          <span :if={@helped? and @layout.unused != []}>
            {length(@layout.unused)} more {if length(@layout.unused) == 1, do: "skill", else: "skills"} you know shorten no step.
          </span>
          <button
            :if={@layout.unused != []}
            id="toggle-unused"
            type="button"
            phx-click="toggle_unused"
            aria-expanded={to_string(@show_unused?)}
            aria-controls="unused-skills"
            class="cursor-pointer text-ink-2 underline underline-offset-2 hover:text-ink"
          >
            {if @show_unused?, do: "Hide them", else: "Show them"}
          </button>
        </p>
        <ul
          :if={@show_unused?}
          id="unused-skills"
          class="mt-2 flex flex-wrap gap-x-4 gap-y-1.5 text-small text-ink-2"
        >
          <li
            :for={skill <- @layout.unused}
            id={"unused-#{skill.skill_id}"}
            class="inline-flex items-center gap-1.5"
          >
            <.skill_icon icon={skill.icon} kind={skill.kind} custom={skill.custom?} size={18} />
            <b class="font-semibold text-ink">{skill.name}</b>
            <b class="font-semibold text-muted"><span class="sr-only">level </span>{skill.level}</b>
          </li>
        </ul>
      </div>
    </div>

    <script :type={Phoenix.LiveView.ColocatedHook} name=".RouteRows">
      export default {
        buttons() { return Array.from(this.el.querySelectorAll("[data-row-button]")) },
        stop(button) {
          this.current = button.id
          this.buttons().forEach(b => b.setAttribute("tabindex", b === button ? "0" : "-1"))
        },
        mounted() {
          this.el.addEventListener("focusin", e => {
            if (e.target.matches("[data-row-button]")) this.stop(e.target)
          })
          this.el.addEventListener("keydown", e => {
            if (e.key === "Escape") return this.pushEvent("clear_pin", {})
            const buttons = this.buttons()
            const at = buttons.indexOf(document.activeElement)
            if (at < 0) return
            const next = {ArrowDown: at + 1, ArrowUp: at - 1, Home: 0, End: buttons.length - 1}[e.key]
            if (next === undefined) return
            e.preventDefault()
            const target = buttons[Math.max(0, Math.min(next, buttons.length - 1))]
            this.stop(target)
            target.focus()
          })
        },
        updated() {
          const keep = this.current && this.el.querySelector(`#${this.current}`)
          if (keep) this.stop(keep)
        }
      }
    </script>
    """
  end

  attr :row, :map, required: true
  attr :pinned?, :boolean, required: true
  attr :prerequisite?, :boolean, required: true
  attr :tab_stop?, :boolean, required: true
  attr :lit?, :boolean, required: true
  attr :statuses, :map, required: true
  attr :check, :any, default: nil
  attr :today, Date, required: true

  defp step_row(assigns) do
    assigns = assign(assigns, :open?, assigns.pinned? and assigns.check != nil)

    ~H"""
    <tr
      id={"gap-row-#{@row.skill.skill_id}"}
      data-status={@row.status}
      data-auto={to_string(@row.auto?)}
      data-step={@row.skill.skill_id}
      data-lit={@lit? && lit(@pinned?, @prerequisite?)}
      data-active={@pinned? && ""}
      data-prerequisite={@prerequisite? && ""}
      phx-click="pin"
      phx-value-id={@row.skill.skill_id}
      class="group cursor-pointer transition-colors duration-150 hover:bg-sunken has-[:focus-visible]:bg-sunken data-[active]:bg-primary-tint data-[prerequisite]:bg-sunken"
    >
      <th scope="row" data-cell="step" class={[td(), "pr-1 text-left font-normal"]}>
        <button
          id={"pin-#{@row.skill.skill_id}"}
          type="button"
          data-row-button
          tabindex={if @tab_stop?, do: "0", else: "-1"}
          aria-pressed={to_string(@pinned?)}
          class="flex w-full min-w-0 cursor-pointer items-center gap-2.5 text-left"
        >
          <LevelLine.station
            number={@row.number}
            kind={@row.skill.kind}
            partial={@row.status == :partial}
            interchange={@row.helper != nil}
          />
          <span id={"glyph-#{@row.skill.skill_id}"} data-kind={@row.skill.kind} class="contents">
            <.skill_icon
              icon={@row.skill.icon}
              kind={@row.skill.kind}
              custom={@row.skill.custom?}
              size={18}
            />
          </span>
          <span class="flex min-w-0 flex-col items-start">
            <span
              data-part="name"
              class="max-w-full text-title leading-tight font-semibold tracking-title break-words text-ink"
            >
              <span class="sr-only">Step {@row.number}: </span>{@row.skill.name}<span class="sr-only">{status_words(
                @row
              )}</span>
            </span>
            <span class="text-caption leading-tight text-muted">
              <span class={["font-label", LevelLine.family_text(@row.skill.kind)]}>
                {LevelLine.family_name(@row.skill.kind)}
              </span>
              <span :if={@row.status == :partial} data-sub="part-way"> · part-way</span>
              <span
                :if={@row.needs_first != []}
                data-sub="after"
                data-after={hd(@row.needs_first).name}
              > · after {hd(@row.needs_first).name}</span>
            </span>
            <span
              :if={@prerequisite?}
              id={"needed-first-#{@row.skill.skill_id}"}
              class="text-caption font-label text-ink-2"
            >
              Needed first
            </span>
          </span>
          <span
            :if={@row.skill.custom?}
            id={"custom-chip-#{@row.skill.skill_id}"}
            class="inline-flex h-5.5 shrink-0 items-center rounded-full bg-page px-2 text-caption font-label text-ink-2 shadow-[inset_0_0_0_1px_var(--color-line-strong)]"
          >
            Custom<span class="sr-only"> skill</span>
          </span>
        </button>
      </th>
      <td id={"have-#{@row.skill.skill_id}"} data-cell="have" class={td()}>
        <span class="inline-flex flex-col items-start gap-1">
          <span class="inline-flex items-center gap-2.5 whitespace-nowrap">
            <LevelLine.level_meter held={@row.held} target={@row.target} kind={@row.skill.kind} />
            <span aria-hidden="true" class="text-ink-2 tabular-nums">{@row.held} → {@row.target}</span>
            <span class="sr-only">level {@row.held} of target {@row.target}</span>
          </span>
          <.estimate_chip :if={@row.estimate?} />
        </span>
      </td>
      <td
        id={"helped-by-#{@row.skill.skill_id}"}
        data-cell="helped"
        data-empty={(!@row.helper and @row.status == :missing) && ""}
        class={td()}
      >
        <span :if={@row.helper} class="@container block max-w-100">
          <span class="grid grid-cols-[minmax(7.5rem,1fr)_3.25rem] items-center gap-x-2 gap-y-0.5 @min-[15rem]:grid-cols-[minmax(7.5rem,1fr)_minmax(0,6rem)_3.25rem]">
            <span data-part="helper" class="flex min-w-0 items-center gap-1.5 rounded-md py-1">
              <.skill_icon
                icon={@row.helper.icon}
                kind={@row.helper.kind}
                custom={@row.helper.custom?}
                size={18}
              />
              <span class="flex min-w-0 items-baseline gap-1.5">
                <b class="min-w-0 font-label break-words text-ink">{@row.helper.name}</b>
                <b class="shrink-0 font-semibold text-muted"><span class="sr-only">level </span>{@row.helper.level}</b>
                <.estimate_chip :if={@row.helper[:estimate?]} />
              </span>
            </span>
            <%!-- The bar repeats the percent, so it drops out rather than shrink to a sliver. --%>
            <span
              aria-hidden="true"
              data-part="helper-bar"
              class="hidden h-1.5 w-full overflow-hidden rounded-full bg-sunken shadow-[inset_0_0_0_1px_var(--color-line-strong)] @min-[15rem]:block"
            >
              <span
                class="block h-full rounded-full bg-transfer"
                style={"width: #{@row.helper.percent}%"}
              />
            </span>
            <span data-part="saving" class="text-right font-semibold text-transfer">
              {@row.helper.percent}%<span class="sr-only"> of the step skipped</span>
            </span>
            <span class="col-span-full flex flex-wrap items-center gap-x-1.5 text-caption text-muted">
              {@row.helper.family} · <.credit_source helper={@row.helper} />
            </span>
          </span>
        </span>
        <span :if={!@row.helper and @row.status == :partial} class="text-ink-2">
          You're at level {@row.held} already
        </span>
        <span :if={!@row.helper and @row.status == :missing} class="text-muted">
          <.dash label="Nothing you know" />
        </span>
      </td>
      <td id={"time-#{@row.skill.skill_id}"} data-cell="time" class={[td(), "text-right"]}>
        <b class="font-semibold">{@row.hours} h</b>
        <span
          :if={@row.saves > 0}
          data-part="saving"
          data-hours={@row.saves}
          class="block text-caption leading-tight font-semibold text-transfer"
        >
          saved {@row.saves} h
        </span>
      </td>
      <td data-cell="open" class={[td(), "pr-2 pl-0 text-right"]}>
        <.button
          id={"open-#{@row.skill.skill_id}"}
          type="button"
          variant="icon"
          class="group/open"
          aria-controls={"gap-detail-#{@row.skill.skill_id}"}
          aria-expanded={to_string(@open?)}
          aria-label={"Details of #{@row.skill.name}"}
          phx-click={
            JS.toggle_attribute({"hidden", "hidden"}, to: "#gap-detail-#{@row.skill.skill_id}")
            |> JS.toggle_attribute({"aria-expanded", "true", "false"})
          }
        >
          <.icon
            name="hero-chevron-down-micro"
            class="size-4.5 transition-transform group-aria-expanded/open:rotate-180"
          />
        </.button>
      </td>
    </tr>
    <tr id={"gap-detail-#{@row.skill.skill_id}"} data-detail hidden={!@open?}>
      <td
        colspan="5"
        class={["border-b border-line px-3 pt-1 pb-3 pl-14", @pinned? && "bg-primary-tint"]}
      >
        <dl class="grid grid-cols-[6.5rem_minmax(0,1fr)] items-baseline gap-x-3 gap-y-2 text-small">
          <dt class="text-caption font-label text-muted">Needs first</dt>
          <dd id={"needs-first-#{@row.skill.skill_id}"} class="m-0">
            <span :if={@row.needs_first == []} class="text-muted"><.dash label="Nothing" /></span>
            <span
              :if={@row.needs_first != []}
              class="flex flex-wrap items-center gap-x-2.5 gap-y-1"
            >
              <span
                :for={need <- @row.needs_first}
                class="inline-flex min-w-0 items-center gap-1.5 font-label text-ink-2"
              >
                <LevelLine.station
                  number={need.number}
                  kind={need.kind}
                  partial={Map.fetch!(@statuses, need.number) == :partial}
                  small
                />
                <.skill_icon icon={need.icon} kind={need.kind} custom={need.custom?} size={18} />
                <span><span class="sr-only">Step {need.number}, </span>{need.name}</span>
              </span>
            </span>
          </dd>
        </dl>
        <div :if={@pinned? and @check} class="mt-2 -ml-11">
          <.check_detail check={@check} today={@today} />
        </div>
        <div :if={!@row.auto?} class="mt-2.5">
          <.button
            id={"remove-#{@row.skill.skill_id}"}
            type="button"
            variant="small"
            phx-click="remove"
            phx-value-id={@row.skill.skill_id}
          >
            <.icon name="hero-x-mark-micro" class="size-3.5" /> Remove {@row.skill.name} from the goal
          </.button>
        </div>
      </td>
    </tr>
    """
  end

  defp estimate_chip(assigns) do
    ~H"""
    <span
      data-estimate
      class="inline-flex h-5.5 shrink-0 items-center rounded-[5px] border border-dashed border-partial-edge bg-partial-tint px-2 text-caption font-semibold text-partial-ink"
    >
      Estimate
    </span>
    """
  end

  attr :hours, :integer, required: true

  defp saved(%{hours: 0} = assigns),
    do: ~H|<span class="text-muted"><.dash label="No saving" /></span>|

  defp saved(assigns), do: ~H|saved {@hours} h|

  defp status_words(%{status: :partial, helper: nil}), do: ", part-way"
  defp status_words(%{status: :partial, helper: h}), do: ", part-way, shortened by #{h.name}"
  defp status_words(%{helper: nil}), do: ", new"
  defp status_words(%{helper: h}), do: ", new, shortened by #{h.name}"

  attr :label, :string, required: true

  defp dash(assigns) do
    ~H|<span aria-hidden="true">—</span><span class="sr-only">{@label}</span>|
  end

  defp lit(true, _prerequisite?), do: "on"
  defp lit(false, true), do: "need"
  defp lit(false, false), do: "off"

  defp td, do: "min-h-13 border-b border-line px-3 py-2 align-middle"
end
