defmodule SwitchbackWeb.Charts do
  @moduledoc """
  Done against planned on Progress check. Server-rendered table, so the numbers are the text
  alternative. Bars carry a stable id per skill (`planned-bar-<id>`, `done-bar-<id>`).
  """
  use Phoenix.Component

  import SwitchbackWeb.CoreComponents, only: [skill_icon: 1]

  alias SwitchbackWeb.LevelLine

  @doc "Done and Planned: shapes and fills, never colour alone."
  attr :interchange, :boolean, default: false, doc: "adds the shortened-by-what-you-know entry"

  def progress_key(assigns) do
    ~H"""
    <ul id="progress-key" class="flex flex-wrap items-center gap-x-4 gap-y-1 text-caption text-muted">
      <li class="flex items-center gap-1.5">
        <i class="inline-block h-2.5 w-4 rounded-[3px] bg-primary"></i>Done
      </li>
      <li class="flex items-center gap-1.5">
        <i class="inline-block h-2.5 w-4 rounded-[4px] shadow-[inset_0_0_0_1px_var(--color-line-strong)]">
        </i>Planned
      </li>
      <li :if={@interchange} data-interchange class="flex items-center gap-1.5">
        <svg width="16" height="16" viewBox="0 0 16 16" aria-hidden="true" class="shrink-0">
          <circle cx="8" cy="8" r="6.5" fill="white" stroke="var(--color-ink)" stroke-width="1.5" />
          <circle cx="8" cy="8" r="3.5" fill="white" stroke="var(--color-ink)" stroke-width="1.5" />
        </svg>
        Shortened by what you know
      </li>
    </ul>
    """
  end

  @doc """
  One row per step: sessions done against planned on one shared scale, then the three figures.

  Rows carry `:id` (skill id), `:number`, `:name`, `:skill` (`:icon`, `:kind`, `:custom?`),
  `:done`, `:planned` and `:current?`. Missed days are not drawn: they only move the finish.
  """
  attr :rows, :list, required: true
  attr :scale, :integer, required: true, doc: "the largest planned count, so bar lengths compare"
  attr :pinned, :integer, default: nil, doc: "the pinned step's skill id; its bars are marked"

  def progress_chart(assigns) do
    ~H"""
    <div class="relative overflow-x-auto px-5 pb-3">
      <table id="progress-table" class="w-full min-w-160 table-fixed border-collapse text-small">
        <caption class="sr-only">{progress_caption(@rows)}</caption>
        <colgroup>
          <col style="width: 170px" />
          <col />
          <col style="width: 84px" />
          <col style="width: 84px" />
        </colgroup>
        <thead>
          <tr class="text-caption font-label text-muted">
            <th scope="col" data-col="step" class={[th(), "text-left"]}>Step</th>
            <th scope="col" data-col="sessions" class={[th(), "text-left"]}>Sessions</th>
            <th scope="col" data-col="done" class={[th(), "text-right"]}>Done</th>
            <th scope="col" data-col="planned" class={[th(), "text-right"]}>Planned</th>
          </tr>
        </thead>
        <tbody>
          <tr
            :for={row <- @rows}
            id={"progress-row-#{row.id}"}
            data-skill={row.id}
            data-lit={@pinned && if(row.id == @pinned, do: "on", else: "off")}
            class="transition-colors duration-(--dur-fast) ease-out focus-within:bg-sunken hover:bg-sunken"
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
                  interchange={Map.get(row, :interchange?, false)}
                  small
                />
                <span class="sr-only">{badge_words(row)}</span>
                <.skill_icon
                  icon={row.skill.icon}
                  kind={row.skill.kind}
                  custom={row.skill.custom?}
                  size={16}
                />
                <span class="min-w-0">
                  <span data-part="name" class="block truncate font-medium text-ink">{row.name}</span>
                  <span class={[
                    "block text-caption font-label",
                    LevelLine.family_text(row.skill.kind)
                  ]}>
                    {LevelLine.family_name(row.skill.kind)}
                  </span>
                </span>
              </button>
            </th>
            <td class={[td(), "pr-5"]}>
              <.track row={row} scale={@scale} pinned?={row.id == @pinned} />
            </td>
            <td class={[td(), "text-right font-semibold tabular-nums"]}>{row.done}</td>
            <td class={[td(), "text-right tabular-nums"]}>{row.planned}</td>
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
  attr :pinned?, :boolean, default: false

  defp track(assigns) do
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
        data-part="fill"
        data-pinned={@pinned? && ""}
        class="absolute inset-y-0 left-0 rounded-l-[5px] bg-primary"
        style={"width: #{percent(@row.done, @scale)}"}
      ></span>
    </span>
    """
  end

  defp progress_caption(rows) do
    case Enum.find(rows, & &1.current?) do
      nil ->
        "Sessions done against planned, per step."

      current ->
        "Sessions done against planned, per step. #{current.name}: #{current.done} done of #{current.planned} planned."
    end
  end

  defp percent(n, scale), do: "#{Float.round(n * 100 / scale, 2)}%"

  defp th, do: "h-8.5 border-b border-line-strong px-3"
  defp td, do: "h-13.5 border-b border-line px-3 align-middle whitespace-nowrap"
end
