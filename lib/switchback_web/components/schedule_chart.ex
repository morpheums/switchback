defmodule SwitchbackWeb.ScheduleChart do
  @moduledoc """
  The schedule chart on Learning path: weeks as columns grouped by month, one bar per step,
  a today marker with today's session in the first bar, a finish flag, and the faster-budget
  ghost. Server-rendered HTML; the bars are buttons with a stable id per step (`bar-<skill id>`).
  """
  use SwitchbackWeb, :html

  import SwitchbackWeb.PlanComponents, only: [date: 1]

  alias Switchback.Planning.ScheduleView

  @plot_px 728
  @char_px 6.4

  attr :rows, :list,
    required: true,
    doc: "route rows with `:skill`, `:status`, `:slot`, `:estimate`"

  attr :today, Date, required: true
  attr :finish, Date, default: nil
  attr :minutes, :integer, required: true
  attr :weekdays, :list, required: true
  attr :pinned, :integer, default: nil, doc: "the pinned step's skill id"

  attr :ghost, :map,
    default: nil,
    doc: "`%{minutes:, finish:}` of the other budget, while the drawer is open"

  def schedule_chart(assigns) do
    assigns = assign(assigns, :c, layout(assigns))

    ~H"""
    <div id="schedule-chart">
      <ul
        id="schedule-key"
        aria-label="Key"
        class="flex flex-wrap gap-x-4 gap-y-1 pb-3 text-caption text-muted"
      >
        <li class="inline-flex items-center gap-1.5">
          <i class="h-2.5 w-4 rounded-[2px] bg-primary"></i>Study time
        </li>
        <li :if={@c.any_saved?} class="inline-flex items-center gap-1.5">
          <i class="h-2.5 w-4 rounded-[2px] border-[1.5px] border-dashed border-transfer bg-transfer-tint">
          </i>Saved by what you know
        </li>
        <li :if={@c.any_partial?} class="inline-flex items-center gap-1.5">
          <i class="h-2.5 w-4 rounded-[2px] bg-partial shadow-[inset_0_0_0_1px_var(--color-partial-edge)]">
          </i>Part-way
        </li>
        <li :if={@c.freed} class="inline-flex items-center gap-1.5">
          <i class="h-2.5 w-4 rounded-[2px] bg-[repeating-linear-gradient(135deg,transparent_0_2px,oklch(0.36_0.147_340/0.3)_2px_3px)] shadow-[inset_0_0_0_1px_var(--color-line)]">
          </i>Weeks you get back
        </li>
      </ul>

      <div class="relative grid grid-cols-[112px_540px] overflow-x-auto min-[761px]:grid-cols-[150px_minmax(0,1fr)]">
        <div class="sticky left-0 z-2 bg-page" aria-hidden="true">
          <div class="h-13"></div>
          <div
            :for={bar <- @c.bars}
            id={"schedule-label-#{bar.id}"}
            data-step={bar.id}
            data-status={if bar.partial?, do: "partial", else: "missing"}
            class="flex h-10 min-w-0 items-center gap-2 border-t border-line pr-3"
          >
            <span
              data-part="badge"
              class={[
                "grid size-5 shrink-0 place-items-center rounded-full text-tick font-heavy",
                if(bar.partial?,
                  do: "bg-partial text-ink shadow-[inset_0_0_0_1px_var(--color-partial-edge)]",
                  else: "bg-primary text-white"
                )
              ]}
            >
              {bar.number}
            </span>
            <span class="max-[760px]:hidden">
              <.skill_icon
                icon={bar.skill.icon}
                kind={bar.skill.kind}
                custom={bar.skill.custom?}
                size={16}
              />
            </span>
            <b class="min-w-0 truncate text-small font-label">{bar.skill.name}</b>
          </div>
          <div style={"height: #{@c.bottom}px"}></div>
        </div>

        <div id="schedule-plot" role="group" aria-label={@c.summary} class="relative min-w-135">
          <div class="relative h-7.5">
            <div id="schedule-today" class="absolute top-0 h-0" style="left: 0">
              <span class="absolute top-[3px] left-[-1px] flex h-6 items-center gap-1.5 rounded-r-[4px] bg-ink px-2.5 text-caption font-semibold whitespace-nowrap text-white">
                <i class="size-2 rounded-full bg-white"></i>Today · {Calendar.strftime(
                  @today,
                  "%a %-d %b"
                )}
              </span>
            </div>
            <div :if={@finish} class="absolute top-0 h-0" style={"left: #{@c.finish_left}"}>
              <span
                id="schedule-finish"
                class="absolute top-[3px] right-[-1px] flex h-6 items-center gap-1.5 rounded-l-[4px] bg-ink px-2.5 text-caption font-semibold whitespace-nowrap text-white"
              >
                Finish {date(@finish)}
              </span>
            </div>
          </div>

          <div class="relative h-5.5" aria-hidden="true">
            <span
              :for={month <- @c.months}
              class="absolute inset-y-0 overflow-hidden border-l border-line-strong pt-0.5 pl-1.5 text-caption font-semibold whitespace-nowrap"
              style={"left: #{month.left}; width: #{month.width}"}
            >
              {month.label}<em :if={month.year} class="pl-1 font-normal text-muted not-italic">{month.year}</em>
            </span>
          </div>

          <div
            class="relative bg-[linear-gradient(to_right,color-mix(in_oklch,var(--color-line)_55%,transparent)_1px,transparent_1px)]"
            style={"background-size: calc(100% / #{@c.weeks}) 100%"}
          >
            <div
              :if={@c.freed}
              id="schedule-freed"
              aria-hidden="true"
              class="pointer-events-none absolute inset-y-0 bg-[repeating-linear-gradient(135deg,transparent_0_7px,oklch(0.36_0.147_340/0.12)_7px_8px)]"
              style={"left: #{@c.freed.left}; width: #{@c.freed.width}"}
            >
            </div>
            <div
              :for={bar <- @c.bars}
              id={"track-#{bar.id}"}
              class="group/track relative h-10 border-t border-line"
            >
              <span :if={!bar.span} class="absolute top-2 left-2 text-caption text-muted">
                No time left
              </span>
              <button
                :if={bar.span}
                id={"bar-#{bar.id}"}
                type="button"
                data-step={bar.id}
                data-status={if bar.partial?, do: "partial", else: "missing"}
                phx-click="pin"
                phx-value-id={bar.id}
                aria-pressed={to_string(bar.id == @pinned)}
                tabindex={if bar.id == @c.tab_stop, do: "0", else: "-1"}
                data-sessions={bar.sessions}
                aria-label={bar.sentence}
                class="group/bar absolute top-2 flex h-6 rounded-[5px] text-caption leading-6 font-label focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ink"
                style={"left: #{bar.span.left}; width: calc(#{bar.span.width} - 2px); --i: #{bar.number - 1}"}
              >
                <span
                  data-part="fill"
                  class={[
                    "flex h-full flex-none items-center gap-1.5 overflow-hidden rounded-[5px] px-1.75 whitespace-nowrap",
                    bar.saved && "rounded-r-none",
                    if(bar.partial?,
                      do:
                        "bg-partial text-ink shadow-[inset_0_0_0_1px_var(--color-partial-edge),0_2px_5px_-1px_oklch(0.6_0.14_70/0.4)]",
                      else: "bg-primary text-white shadow-bar"
                    )
                  ]}
                  style={"width: #{bar.span.fill}%"}
                >
                  <i
                    :if={bar.today?}
                    id="bar-today-session"
                    aria-hidden="true"
                    class="grid size-4 shrink-0 place-items-center rounded-full bg-white text-tick font-heavy text-primary not-italic"
                  >
                    1
                  </i>
                  <span :if={bar.inside?} aria-hidden="true">{bar.label}</span>
                </span>
                <span
                  :if={bar.saved}
                  data-part="saved"
                  aria-hidden="true"
                  class="flex h-full min-w-0 flex-1 items-center overflow-hidden rounded-r-[5px] border-[1.5px] border-l-0 border-dashed border-transfer bg-transfer-tint pl-1.5 text-[11.5px] whitespace-nowrap text-transfer"
                >
                  <span class="opacity-0 transition-opacity duration-150 group-hover/bar:opacity-100 group-focus-visible/bar:opacity-100">
                    {bar.saved.text}
                  </span>
                </span>
              </button>
              <span
                :if={bar.span && !bar.inside?}
                aria-hidden="true"
                class={[
                  "pointer-events-none absolute top-2 z-1 rounded-[4px] bg-page px-1 text-caption leading-6 font-label whitespace-nowrap text-ink-2 opacity-0 transition-opacity duration-150 group-focus-within/track:opacity-100 group-hover/track:opacity-100",
                  bar.out_left? && "text-right"
                ]}
                style={bar.out_style}
              >
                {bar.label}
              </span>
            </div>
          </div>

          <div
            class="pointer-events-none absolute inset-x-0"
            style={"top: 52px; bottom: #{@c.bottom}px"}
            aria-hidden="true"
          >
            <span class="absolute inset-y-0 left-[-1px] w-0.5 bg-ink"></span>
            <span
              :if={@finish}
              class="absolute inset-y-0 w-0.5 bg-ink"
              style={"left: calc(#{@c.finish_left} - 1px)"}
            ></span>
            <span
              :if={@c.ghost}
              class="absolute inset-y-0 w-0 border-l-2 border-dashed border-muted opacity-70"
              style={"left: #{@c.ghost.left}"}
            ></span>
          </div>

          <div class="relative" style={"height: #{@c.bottom}px"}>
            <span
              :if={@c.ghost}
              id="schedule-ghost"
              class={[
                "absolute top-1.25 flex h-6 items-center rounded-[4px] bg-page px-2.5 text-caption font-label whitespace-nowrap text-ink-2 shadow-[inset_0_0_0_1px_var(--color-line-graph)]",
                @c.ghost.flip? && "right-0"
              ]}
              style={if(!@c.ghost.flip?, do: "left: #{@c.ghost.left}")}
            >
              {@c.ghost.text}
            </span>
            <span
              :if={@c.freed && @c.freed.caption && !@c.ghost.flip?}
              id="schedule-freed-caption"
              class="absolute top-1.25 flex h-6 items-center text-caption whitespace-nowrap text-muted"
              style={"right: #{@c.freed.right}"}
            >
              <b class="mr-1 font-semibold text-ink">{@c.freed.weeks}</b>{@c.freed.caption}
            </span>
          </div>
        </div>
      </div>
    </div>
    """
  end

  defp layout(%{ghost: ghost} = a) do
    v =
      ScheduleView.build(
        a.rows,
        Map.take(a, [:today, :finish, :minutes, :weekdays, :ghost, :pinned])
      )

    total = v.total
    day_px = @plot_px / total
    bars = Enum.map(v.bars, &place(&1, total, day_px, v.finish_end))

    %{
      bars: bars,
      weeks: v.weeks,
      bottom: if(v.ghost_end, do: 34, else: 10),
      months: Enum.map(v.months, &month(&1, total, day_px)),
      finish_left: v.finish_end && pct(v.finish_end, total),
      tab_stop: v.tab_stop,
      any_saved?: Enum.any?(bars, & &1.saved),
      any_partial?: Enum.any?(bars, & &1.partial?),
      summary: v.summary,
      ghost: ghost && ghost_marker(ghost, v.ghost_end, total, day_px),
      freed: v.freed && freed_marker(v.freed, v.finish_end, v.ghost_end, total, day_px)
    }
  end

  defp place(%{span: nil} = bar, _total, _day_px, _finish_end),
    do: Map.merge(bar, %{inside?: false, out_left?: false})

  defp place(%{span: span} = bar, total, day_px, finish_end) do
    text_px = String.length(bar.label) * @char_px
    inside? = text_px + 16 + if(bar.today?, do: 22, else: 0) <= (span.stop - span.left) * day_px

    right_px = span.right * day_px
    finish_px = finish_end && finish_end * day_px
    limit = if finish_px && right_px < finish_px - 1, do: finish_px - 6, else: @plot_px
    out_left? = right_px + 6 + text_px + 8 > limit and span.left * day_px - 6 - text_px - 8 >= 0

    out_style =
      if out_left?,
        do: "right: calc(#{Float.round(100 - span.left / total * 100, 3)}% + 6px)",
        else: "left: calc(#{pct(span.right, total)} + 2px)"

    %{
      bar
      | span: %{
          left: pct(span.left, total),
          width: pct(span.right - span.left, total),
          fill: Float.round((span.stop - span.left) / (span.right - span.left) * 100, 2)
        },
        saved: bar.saved && fit_saved(bar.saved, (span.right - span.stop) * day_px)
    }
    |> Map.merge(%{inside?: inside?, out_left?: out_left?, out_style: out_style})
  end

  defp fit_saved(saved, px) do
    short = "−#{saved.hours} h"

    text =
      cond do
        String.length(saved.text) * @char_px + 10 <= px -> saved.text
        String.length(short) * @char_px + 10 <= px -> short
        true -> ""
      end

    %{saved | text: text}
  end

  defp ghost_marker(ghost, end_off, total, day_px) do
    text = "At #{ghost.minutes} min a day: #{date(ghost.finish)}"
    flag_px = String.length(text) * @char_px + 20
    %{left: pct(end_off, total), text: text, flip?: end_off * day_px + flag_px > @plot_px}
  end

  defp freed_marker(freed, finish_end, ghost_end, total, day_px) do
    count = "#{freed.weeks} #{if freed.weeks == 1, do: "week", else: "weeks"}"

    caption =
      Enum.find(["sooner than #{freed.minutes} min a day", "sooner"], fn tail ->
        (String.length(count) + String.length(tail) + 1) * @char_px + 8 <= freed.days * day_px
      end)

    %{
      left: pct(finish_end, total),
      width: pct(freed.days, total),
      right: "#{Float.round(100 - ghost_end / total * 100, 3)}%",
      weeks: count,
      caption: caption
    }
  end

  defp month(m, total, day_px) do
    width_px = m.days * day_px

    %{
      left: pct(m.offset, total),
      width: pct(m.days, total),
      label: if(width_px >= 30, do: Calendar.strftime(m.date, "%b"), else: ""),
      year: year_mark(m, width_px)
    }
  end

  defp year_mark(%{year_start?: true} = m, width_px) when width_px >= 64,
    do: Integer.to_string(m.date.year)

  # A narrow January still carries the year, short, so a plan past a year reads.
  defp year_mark(%{year_start?: true, date: %Date{month: 1} = date}, width_px)
       when width_px >= 30,
       do: "’" <> String.slice("#{date.year}", 2, 2)

  defp year_mark(_month, _width_px), do: nil

  defp pct(n, total), do: "#{Float.round(n / total * 100, 3)}%"
end
