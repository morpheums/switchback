defmodule SwitchbackWeb.RouteRows do
  @moduledoc "The route rows: the Gap analysis hero as one fixed table."
  use Phoenix.Component

  import SwitchbackWeb.CoreComponents, only: [icon: 1, level_class: 1, skill_icon: 1, th_class: 0]
  import SwitchbackWeb.GapComponents, only: [check_detail: 1, credit_source: 1]

  alias Switchback.Planning.Layout

  @doc """
  One row per step in route order, then the skipped line, the totals and the unused count.

  The host LiveView handles `"pin"` (`id`), `"clear_pin"`, `"toggle_unused"` and, for removable
  rows, `"remove"` (`id`). Skill names are interpolated, never rendered raw.
  """
  attr :layout, Layout, required: true
  attr :pinned, :integer, default: nil, doc: "the pinned step's skill id"
  attr :show_unused?, :boolean, default: false
  attr :checks, :map, default: %{}, doc: "skill id to its recorded check"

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
      class="relative overflow-x-auto px-5 pb-4.5"
    >
      <table id="gap-table" class="w-full min-w-225 table-fixed border-collapse text-small">
        <caption class="sr-only">
          Each step to learn in route order: the level you have against the level you need, what it needs first, the known skill that shortens it, the hours that saves and the hours left.
        </caption>
        <colgroup>
          <col style="width: 18%" />
          <col style="width: 140px" />
          <col style="width: 19%" />
          <col />
          <col style="width: 84px" />
          <col style="width: 72px" />
          <col style="width: 48px" />
        </colgroup>
        <thead>
          <tr class="text-caption font-label text-muted">
            <th scope="col" class={[th_class(), "text-left"]}>Step</th>
            <th scope="col" class={[th_class(), "text-left"]}>Have → need</th>
            <th scope="col" class={[th_class(), "text-left"]}>Needs first</th>
            <th scope="col" class={[th_class(), "text-left"]}>Helped by what you know</th>
            <th scope="col" class={[th_class(), "text-right"]}>Saves</th>
            <th scope="col" class={[th_class(), "text-right"]}>Time</th>
            <th scope="col" class={th_class()}><span class="sr-only">Remove</span></th>
          </tr>
        </thead>
        <tbody id="gap-rows">
          <.step_row
            :for={row <- @layout.rows}
            row={row}
            pinned?={row.skill.skill_id == @pinned}
            prerequisite?={MapSet.member?(@prerequisites, row.number)}
            tab_stop?={row.skill.skill_id == @tab_stop}
            lit?={@lit?}
            statuses={@statuses}
            check={@checks[row.skill.skill_id]}
          />
        </tbody>
        <tfoot>
          <tr :if={@layout.skipped != []} id="held-skills">
            <td colspan="4" class={[td(), "text-ink-2"]}>
              <span class="flex items-center gap-2.5 overflow-hidden">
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
            <td class={[td(), "text-right font-semibold text-transfer"]}>
              <.hours_saved hours={Enum.sum_by(@layout.skipped, & &1.saves)} />
            </td>
            <td class={[td(), "text-right text-muted"]}><.dash label="No time" /></td>
            <td class={td()}></td>
          </tr>
          <tr :if={@layout.rows != []} id="route-total">
            <th
              scope="row"
              colspan="4"
              class="h-13 border-t border-line-strong px-3 text-left font-semibold"
            >
              In all
            </th>
            <td
              id="route-saves"
              class="h-13 border-t border-line-strong px-3 text-right font-semibold text-transfer"
            >
              <.hours_saved hours={@layout.saves} />
            </td>
            <td
              id="route-hours"
              class="h-13 border-t border-line-strong px-3 text-right font-semibold"
            >
              {@layout.hours} h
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

  defp step_row(assigns) do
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
      class="group cursor-pointer hover:bg-sunken has-[:focus-visible]:bg-primary-tint data-[active]:bg-primary-tint data-[prerequisite]:bg-sunken"
    >
      <th scope="row" class={[td(), "pr-1 text-left font-normal"]}>
        <button
          id={"pin-#{@row.skill.skill_id}"}
          type="button"
          data-row-button
          tabindex={if @tab_stop?, do: "0", else: "-1"}
          aria-pressed={to_string(@pinned?)}
          class="flex w-full min-w-0 cursor-pointer items-center gap-2.5 text-left"
        >
          <.badge number={@row.number} status={@row.status} size={:step} />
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
              class="max-w-full truncate text-title font-semibold tracking-title text-ink"
              title={@row.skill.name}
            >
              <span class="sr-only">Step {@row.number}: </span>{@row.skill.name}<span class="sr-only">{if @row.status ==
                                                                                                            :partial,
                                                                                                          do:
                                                                                                            ", part-way",
                                                                                                          else:
                                                                                                            ", new"}</span>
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
      <td class={td()}>
        <span class="inline-flex items-center gap-2">
          <span aria-hidden="true" data-part="meter" class="inline-flex gap-0.5">
            <span :for={n <- 1..5} data-filled={n <= @row.held && ""} class={meter_cell(n, @row)} />
          </span>
          <span aria-hidden="true" class="text-ink-2 tabular-nums">{@row.held} → {@row.target}</span>
          <span class="sr-only">level {@row.held} of target {@row.target}</span>
        </span>
      </td>
      <td id={"needs-first-#{@row.skill.skill_id}"} class={td()}>
        <span :if={@row.needs_first == []} class="text-muted"><.dash label="Nothing" /></span>
        <span :if={@row.needs_first != []} class="flex items-center gap-2.5 overflow-hidden">
          <span
            :for={need <- @row.needs_first}
            class="inline-flex min-w-0 items-center gap-1.5 font-label text-ink-2"
          >
            <.badge number={need.number} status={Map.fetch!(@statuses, need.number)} size={:need} />
            <.skill_icon icon={need.icon} kind={need.kind} custom={need.custom?} size={18} />
            <span class="truncate"><span class="sr-only">Step {need.number}, </span>{need.name}</span>
          </span>
        </span>
      </td>
      <td id={"helped-by-#{@row.skill.skill_id}"} class={td()}>
        <span :if={@row.helper} class="@container block max-w-100">
          <span class="grid grid-cols-[minmax(7.5rem,1fr)_3.25rem] items-center gap-x-2 @min-[15rem]:grid-cols-[minmax(7.5rem,1fr)_minmax(0,6rem)_3.25rem]">
            <span data-part="helper" class="flex min-w-0 items-center gap-1.5 rounded-md py-1">
              <.skill_icon
                icon={@row.helper.icon}
                kind={@row.helper.kind}
                custom={@row.helper.custom?}
                size={18}
              />
              <span class="flex min-w-0 flex-col">
                <span class="flex min-w-0 items-baseline gap-1.5">
                  <b class="min-w-0 truncate font-label text-ink" title={@row.helper.name}>
                    {@row.helper.name}
                  </b>
                  <b class="shrink-0 font-semibold text-muted"><span class="sr-only">level </span>{@row.helper.level}</b>
                </span>
                <span class="truncate text-caption leading-tight font-normal text-muted">
                  {@row.helper.family}
                </span>
              </span>
            </span>
            <%!-- The bar repeats the percent, so it drops out rather than shrink to a sliver. --%>
            <span
              aria-hidden="true"
              data-part="helper-bar"
              class="hidden h-1.5 w-full overflow-hidden rounded-full bg-page shadow-[inset_0_0_0_1px_var(--color-line-strong)] @min-[15rem]:block"
            >
              <span
                class="block h-full rounded-full bg-transfer"
                style={"width: #{@row.helper.percent}%"}
              />
            </span>
            <span class="flex items-center gap-1">
              <span data-part="saving" class="font-semibold text-transfer">
                {@row.helper.percent}%<span class="sr-only"> of the step skipped</span>
              </span>
              <.credit_source helper={@row.helper} compact />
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
      <td
        id={"saves-#{@row.skill.skill_id}"}
        data-part="saving"
        class={[td(), "text-right font-semibold text-transfer"]}
      >
        <.hours_saved hours={@row.saves} />
      </td>
      <td class={[td(), "text-right font-semibold"]}>{@row.hours} h</td>
      <td class={[td(), "pr-1 pl-2 text-right"]}>
        <SwitchbackWeb.CoreComponents.button
          :if={!@row.auto?}
          id={"remove-#{@row.skill.skill_id}"}
          type="button"
          variant="icon"
          phx-click="remove"
          phx-value-id={@row.skill.skill_id}
          aria-label={"Remove #{@row.skill.name} from the goal"}
        >
          <.icon name="hero-x-mark-micro" class="size-4" />
        </SwitchbackWeb.CoreComponents.button>
      </td>
    </tr>
    <tr :if={@pinned? and @check}>
      <td colspan="7" class="border-b border-line bg-primary-tint px-3 py-2.5">
        <.check_detail check={@check} />
      </td>
    </tr>
    """
  end

  attr :number, :integer, required: true
  attr :status, :atom, required: true
  attr :size, :atom, required: true

  defp badge(assigns) do
    ~H"""
    <span
      aria-hidden="true"
      data-part="badge"
      class={[
        "grid shrink-0 place-items-center rounded-full font-heavy",
        if(@size == :step, do: "size-7 text-small", else: "size-5 text-tick"),
        if(@status == :partial,
          do: "bg-partial text-ink shadow-[inset_0_0_0_2px_var(--color-partial-edge)]",
          else: "bg-primary text-white"
        )
      ]}
    >
      {@number}
    </span>
    """
  end

  attr :label, :string, required: true

  defp dash(assigns) do
    ~H|<span aria-hidden="true">—</span><span class="sr-only">{@label}</span>|
  end

  attr :hours, :integer, required: true

  defp hours_saved(%{hours: 0} = assigns),
    do: ~H|<span class="text-muted"><.dash label="No saving" /></span>|

  defp hours_saved(assigns), do: ~H|<span class="sr-only">Saves </span>−{@hours} h|

  defp meter_cell(n, %{held: held, target: target, status: status}) do
    [
      "block h-2 w-3 rounded-[2px] box-border",
      cond do
        n <= held -> [level_class(held), "bg-(--meter)"]
        n <= target and status == :partial -> "border-[1.5px] border-partial-edge"
        n <= target -> "border-[1.5px] border-primary"
        true -> "border border-line-strong"
      end
    ]
  end

  defp lit(true, _prerequisite?), do: "on"
  defp lit(false, true), do: "need"
  defp lit(false, false), do: "off"

  defp td, do: "h-13 truncate border-b border-line px-3 align-middle whitespace-nowrap"
end
