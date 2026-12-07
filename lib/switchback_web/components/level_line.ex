defmodule SwitchbackWeb.LevelLine do
  @moduledoc "A level as five stops on a line in its skill family's colour, filled to the level."
  use Phoenix.Component

  alias Switchback.Skills.Rubric

  @xs [7, 27.5, 48, 68.5, 89]
  @names Rubric.names()

  @family_fills %{
    language: "bg-family-language",
    framework: "bg-family-framework",
    tool: "bg-family-tool",
    practice: "bg-family-practice",
    platform: "bg-family-platform"
  }

  @doc ~s(The line, then "4 · Strong"; an estimate is dashed with hollow stops and says Estimate.)
  attr :level, :integer, required: true
  attr :kind, :atom, required: true, values: Switchback.Skills.Skill.kinds()
  attr :estimate, :boolean, default: false
  attr :rest, :global

  def level_line(assigns) do
    assigns =
      assign(assigns,
        xs: Enum.with_index(@xs, 1),
        at: Enum.at(@xs, assigns.level - 1),
        name: Enum.at(@names, assigns.level - 1)
      )

    ~H"""
    <span
      class="inline-flex items-center gap-2.5 whitespace-nowrap"
      style={"--line: var(--color-family-#{@kind})"}
      {@rest}
    >
      <svg
        width="96"
        height="18"
        viewBox="0 0 96 18"
        aria-hidden="true"
        class="block shrink-0 overflow-visible"
      >
        <line
          x1="2.5"
          y1="9"
          x2="93.5"
          y2="9"
          stroke="var(--color-line-strong)"
          stroke-width="2"
          stroke-linecap="round"
        />
        <%= if @estimate do %>
          <line
            x1="3"
            y1="9"
            x2={@at}
            y2="9"
            stroke="var(--line)"
            stroke-width="2.5"
            stroke-dasharray="3.5 3"
            stroke-linecap="round"
          />
          <circle
            :for={{x, n} <- @xs}
            :if={n != @level}
            cx={x}
            cy="9"
            r="2.6"
            fill="white"
            stroke={if(n < @level, do: "var(--line)", else: "var(--color-line-graph)")}
            stroke-width="1.5"
          />
          <circle cx={@at} cy="9" r="5.5" fill="white" stroke="var(--line)" stroke-width="1.6" />
        <% else %>
          <line
            :if={@level > 1}
            x1="2.5"
            y1="9"
            x2={@at}
            y2="9"
            stroke="var(--line)"
            stroke-width="4"
            stroke-linecap="round"
          />
          <circle :for={{x, n} <- @xs} :if={n < @level} cx={x} cy="9" r="1.5" fill="white" />
          <circle
            :for={{x, n} <- @xs}
            :if={n > @level}
            cx={x}
            cy="9"
            r="2.6"
            fill="white"
            stroke="var(--color-line-graph)"
            stroke-width="1.5"
          />
          <circle cx={@at} cy="9" r="5.75" fill="white" stroke="var(--line)" stroke-width="2.5" />
          <circle cx={@at} cy="9" r="2.1" fill="var(--line)" />
        <% end %>
      </svg>
      <span class="min-w-[74px] text-base text-ink tabular-nums">{@level} · {@name}</span>
      <span
        :if={@estimate}
        data-inferred
        class="inline-flex h-5.5 items-center rounded-[5px] border border-dashed border-partial-edge bg-partial-tint px-2 text-caption font-semibold text-partial-ink"
      >
        Estimate
      </span>
    </span>
    """
  end

  @doc "The filled badge class of a skill family."
  @spec family_fill(atom()) :: String.t()
  def family_fill(kind), do: Map.fetch!(@family_fills, kind)
end
