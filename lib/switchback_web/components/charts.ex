defmodule SwitchbackWeb.Charts do
  @moduledoc """
  Done against planned on Progress check. Server-rendered table, so the numbers are the text
  alternative. Bars carry a stable id per skill (`planned-bar-<id>`, `done-bar-<id>`,
  `missed-bar-<id>`).
  """
  use Phoenix.Component

  import SwitchbackWeb.CoreComponents, only: [skill_icon: 1]

  alias SwitchbackWeb.LevelLine

  @hatch "bg-[repeating-linear-gradient(135deg,transparent_0_3px,oklch(0.3_0.006_256/0.35)_3px_4px)]"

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
  attr :pinned, :integer, default: nil, doc: "the pinned step's skill id; its bars are marked"

  def progress_chart(assigns) do
    ~H"""
    <div class="relative overflow-x-auto px-5 pb-3">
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
            <th scope="col" class={[th(), "text-left"]}>Sessions</th>
            <th scope="col" class={[th(), "text-right"]}>Done</th>
            <th scope="col" class={[th(), "text-right"]}>Planned</th>
            <th scope="col" class={[th(), "text-right"]}>Behind</th>
          </tr>
        </thead>
        <tbody>
          <tr
            :for={row <- @rows}
            id={"progress-row-#{row.id}"}
            data-skill={row.id}
            data-lit={@pinned && if(row.id == @pinned, do: "on", else: "off")}
            class="data-[lit=off]:opacity-55"
          >
            <th scope="row" class={[td(), "text-left font-normal"]}>
              <button
                id={"pin-#{row.id}"}
                type="button"
                phx-click="pin"
                phx-value-id={row.id}
                aria-pressed={to_string(row.id == @pinned)}
                class="flex w-full min-w-0 cursor-pointer items-center gap-2.5 text-left"
              >
                <LevelLine.station
                  number={row.number}
                  kind={row.skill.kind}
                  done={row.planned > 0 and row.done >= row.planned}
                  partial={row.done > 0 and row.done < row.planned}
                  here={row.current?}
                  small
                />
                <span class="sr-only">{badge_words(row)}</span>
                <.skill_icon
                  icon={row.skill.icon}
                  kind={row.skill.kind}
                  custom={row.skill.custom?}
                  size={16}
                />
                <span class="truncate font-medium text-ink">{row.name}</span>
              </button>
            </th>
            <td class={[td(), "pr-5"]}>
              <.track
                row={row}
                scale={@scale}
                behind={if(row.current?, do: @behind, else: 0)}
                pinned?={row.id == @pinned}
              />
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

  defp badge_words(%{planned: planned, done: done}) when planned > 0 and done >= planned,
    do: "Done. "

  defp badge_words(%{current?: true}), do: "Today's step. "
  defp badge_words(%{done: done}) when done > 0, do: "Part-way. "
  defp badge_words(_row), do: ""

  attr :row, :map, required: true
  attr :scale, :integer, required: true
  attr :behind, :integer, required: true
  attr :pinned?, :boolean, default: false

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
        data-pinned={@pinned? && ""}
        class="absolute inset-y-0 left-0 rounded-[5px] shadow-[inset_0_0_0_1px_var(--color-line-strong)]"
        style={"width: #{percent(@row.planned, @scale)}"}
      ></span>
      <span
        :if={@row.done > 0}
        id={"done-bar-#{@row.id}"}
        data-pinned={@pinned? && ""}
        class="absolute inset-y-0 left-0 rounded-l-[5px] bg-primary"
        style={"width: #{percent(@row.done, @scale)}"}
      ></span>
      <span
        :if={@late > 0}
        id={"missed-bar-#{@row.id}"}
        data-pinned={@pinned? && ""}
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
