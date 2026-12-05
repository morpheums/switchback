defmodule SwitchbackWeb.Charts do
  @moduledoc """
  The two small charts: have against need on Gap analysis and done against planned on Progress
  check. Server-rendered tables, so the numbers are the text alternative. Bars carry a stable id
  per skill (`have-bar-<id>`, `planned-bar-<id>`, `done-bar-<id>`, `missed-bar-<id>`).
  """
  use Phoenix.Component

  import SwitchbackWeb.CoreComponents, only: [skill_icon: 1]

  @hatch "bg-[repeating-linear-gradient(135deg,transparent_0_3px,oklch(0.36_0.147_340/0.35)_3px_4px)]"

  @doc "Done, Planned, Missed and Planned by today: shapes and fills, never colour alone."
  def progress_key(assigns) do
    assigns = assign(assigns, :hatch, @hatch)

    ~H"""
    <ul id="progress-key" class="flex flex-wrap items-center gap-x-4 gap-y-1 text-caption text-muted">
      <li class="flex items-center gap-1.5">
        <i class="inline-block h-2.5 w-4 rounded-[3px] bg-primary"></i>Done
      </li>
      <li class="flex items-center gap-1.5">
        <i class="inline-block h-2.5 w-4 rounded-[4px] shadow-[inset_0_0_0_1px_var(--color-line-strong)]">
        </i>Planned
      </li>
      <li class="flex items-center gap-1.5">
        <i class={["inline-block h-2.5 w-4", @hatch]}></i>Missed
      </li>
      <li class="flex items-center gap-1.5">
        <i class="inline-block h-3 w-0.5 rounded-[1px] bg-ink"></i>Planned by today
      </li>
    </ul>
    """
  end

  @doc """
  One row per step: sessions done against planned on one shared scale, then the three figures.

  Rows carry `:id` (skill id), `:number`, `:name`, `:skill` (`:icon`, `:kind`, `:custom?`),
  `:done`, `:planned` and `:current?`. `behind` is the missed study days, drawn on the current step.
  """
  attr :rows, :list, required: true
  attr :scale, :integer, required: true, doc: "the largest planned count, so bar lengths compare"
  attr :behind, :integer, required: true

  def progress_chart(assigns) do
    ~H"""
    <div class="overflow-x-auto px-5 pb-3">
      <table id="progress-table" class="w-full min-w-160 table-fixed border-collapse text-small">
        <caption class="sr-only">{progress_caption(@rows, @behind)}</caption>
        <colgroup>
          <col style="width: 170px" />
          <col />
          <col style="width: 84px" />
          <col style="width: 84px" />
          <col style="width: 84px" />
        </colgroup>
        <thead>
          <tr class="text-caption font-label text-muted">
            <th scope="col" class={[th(), "text-left"]}>Step</th>
            <th scope="col" class={[th(), "text-left"]}>Sessions, on one scale</th>
            <th scope="col" class={[th(), "text-right"]}>Done</th>
            <th scope="col" class={[th(), "text-right"]}>Planned</th>
            <th scope="col" class={[th(), "text-right"]}>Behind</th>
          </tr>
        </thead>
        <tbody>
          <tr :for={row <- @rows} id={"progress-row-#{row.id}"} data-skill={row.id}>
            <th scope="row" class={[td(), "text-left font-normal"]}>
              <span class="flex items-center gap-2.5">
                <span
                  aria-hidden="true"
                  class="grid size-5 shrink-0 place-items-center rounded-full bg-primary-soft text-tick font-heavy text-ink-2"
                >
                  {row.number}
                </span>
                <.skill_icon
                  icon={row.skill.icon}
                  kind={row.skill.kind}
                  custom={row.skill.custom?}
                  size={16}
                />
                <span class="truncate font-medium text-ink">{row.name}</span>
              </span>
            </th>
            <td class={[td(), "pr-5"]}>
              <.track row={row} scale={@scale} behind={if(row.current?, do: @behind, else: 0)} />
            </td>
            <td class={[td(), "text-right font-semibold tabular-nums"]}>{row.done}</td>
            <td class={[td(), "text-right tabular-nums"]}>{row.planned}</td>
            <td class={[td(), "text-right tabular-nums"]}>
              <%= if row.current? and @behind > 0 do %>
                {@behind}
              <% else %>
                <span aria-hidden="true" class="text-muted">—</span><span class="sr-only">none</span>
              <% end %>
            </td>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  attr :row, :map, required: true
  attr :scale, :integer, required: true
  attr :behind, :integer, required: true

  defp track(assigns) do
    assigns =
      assign(assigns,
        hatch: @hatch,
        late: min(assigns.behind, max(assigns.row.planned - assigns.row.done, 0))
      )

    ~H"""
    <span aria-hidden="true" class="relative block h-3.5">
      <span
        id={"planned-bar-#{@row.id}"}
        class="absolute inset-y-0 left-0 rounded-[5px] shadow-[inset_0_0_0_1px_var(--color-line-strong)]"
        style={"width: #{percent(@row.planned, @scale)}"}
      ></span>
      <span
        :if={@row.done > 0}
        id={"done-bar-#{@row.id}"}
        class="absolute inset-y-0 left-0 rounded-l-[5px] bg-primary"
        style={"width: #{percent(@row.done, @scale)}"}
      ></span>
      <span
        :if={@late > 0}
        id={"missed-bar-#{@row.id}"}
        class={["absolute inset-y-0", @hatch]}
        style={"left: #{percent(@row.done, @scale)}; width: #{percent(@late, @scale)}"}
      ></span>
      <span
        :if={@row.current? and @row.done + @late > 0}
        class="absolute -inset-y-1 w-0.5 rounded-[1px] bg-ink"
        style={"left: #{percent(@row.done + @late, @scale)}"}
      ></span>
    </span>
    """
  end

  @doc """
  The level held against the level needed per goal skill, five cells each: held filled, still to
  learn outlined, the rest faint. Rows carry `:skill_id`, `:name`, `:icon`, `:kind`, `:custom?`,
  `:held` and `:target`.
  """
  attr :rows, :list, required: true

  def have_need_chart(assigns) do
    assigns = assign(assigns, :at_target, Enum.count(assigns.rows, &(&1.held >= &1.target)))

    ~H"""
    <div class="overflow-x-auto px-5 pb-3">
      <table id="have-need-table" class="w-full min-w-120 table-fixed border-collapse text-small">
        <caption class="sr-only">
          Level held against level needed per skill: {@at_target} of {length(@rows)} {if length(@rows) ==
                                                                                           1,
                                                                                         do: "skill",
                                                                                         else:
                                                                                           "skills"} at target.
        </caption>
        <colgroup>
          <col />
          <col style="width: 140px" />
          <col style="width: 72px" />
          <col style="width: 72px" />
        </colgroup>
        <thead>
          <tr class="text-caption font-label text-muted">
            <th scope="col" class={[th(), "text-left"]}>Skill</th>
            <th scope="col" class={[th(), "text-left"]}>Have → need</th>
            <th scope="col" class={[th(), "text-right"]}>Have</th>
            <th scope="col" class={[th(), "text-right"]}>Need</th>
          </tr>
        </thead>
        <tbody>
          <tr :for={row <- @rows} id={"have-row-#{row.skill_id}"} data-skill={row.skill_id}>
            <th scope="row" class={[td(), "text-left font-normal"]}>
              <span class="flex items-center gap-2.5">
                <.skill_icon icon={row.icon} kind={row.kind} custom={row.custom?} size={16} />
                <span class="truncate font-medium text-ink">{row.name}</span>
              </span>
            </th>
            <td class={td()}>
              <span
                id={"have-bar-#{row.skill_id}"}
                aria-hidden="true"
                data-held={row.held}
                data-target={row.target}
                class="inline-flex gap-0.5"
              >
                <span :for={n <- 1..5} data-cell={cell(n, row)} class={cell_class(cell(n, row))} />
              </span>
              <span class="sr-only">
                {if row.held >= row.target,
                  do: "at target",
                  else: "level #{row.held} of target #{row.target}"}
              </span>
            </td>
            <td class={[td(), "text-right font-semibold tabular-nums"]}>{row.held}</td>
            <td class={[td(), "text-right tabular-nums"]}>{row.target}</td>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  defp cell(n, %{held: held}) when n <= held, do: "held"
  defp cell(n, %{target: target}) when n <= target, do: "need"
  defp cell(_n, _row), do: "beyond"

  defp cell_class(kind) do
    [
      "h-3 w-5 rounded-[3px]",
      kind == "held" && "bg-primary",
      kind == "need" && "shadow-[inset_0_0_0_1.5px_var(--color-primary)]",
      kind == "beyond" && "bg-line"
    ]
  end

  defp progress_caption(rows, behind) do
    case Enum.find(rows, & &1.current?) do
      nil ->
        "Sessions done against planned, per step."

      current ->
        late = if behind == 0, do: "none behind", else: "#{behind} behind"

        "Sessions done against planned, per step. #{current.name}: #{current.done} done of #{current.planned} planned, #{late}."
    end
  end

  defp percent(n, scale), do: "#{Float.round(n * 100 / scale, 2)}%"

  defp th, do: "h-8.5 border-b border-line-strong px-3"
  defp td, do: "h-12 border-b border-line px-3 align-middle whitespace-nowrap"
end
