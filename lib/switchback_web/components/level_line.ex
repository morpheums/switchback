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

  @family_names %{
    language: "Language",
    framework: "Framework",
    tool: "Tool",
    practice: "Practice",
    platform: "Platform"
  }

  @doc "What each family colour means: its swatch, drawn as the line and stop it labels, then its name."
  attr :id, :string, required: true
  attr :learn, :boolean, default: false, doc: "adds the dashed still-to-learn entry"
  attr :rest, :global

  def family_key(assigns) do
    assigns =
      assign(assigns,
        families: Enum.map(Switchback.Skills.Skill.kinds(), &{&1, family_name(&1)})
      )

    ~H"""
    <ul
      id={@id}
      aria-label="Key"
      class="m-0 flex list-none flex-wrap items-center gap-x-4 gap-y-1.5 p-0 text-caption text-muted"
      {@rest}
    >
      <li
        :for={{kind, name} <- @families}
        data-family={kind}
        class="inline-flex items-center gap-1.5 whitespace-nowrap"
        style={"--line: var(--color-family-#{kind})"}
      >
        <svg width="22" height="10" viewBox="0 0 22 10" aria-hidden="true" class="shrink-0">
          <line
            x1="1"
            y1="5"
            x2="21"
            y2="5"
            stroke="var(--line)"
            stroke-width="4"
            stroke-linecap="round"
          />
          <circle cx="11" cy="5" r="3.75" fill="white" stroke="var(--line)" stroke-width="2.5" />
        </svg>
        {name}
      </li>
      <li :if={@learn} data-learn class="inline-flex items-center gap-1.5 whitespace-nowrap">
        <svg width="26" height="10" viewBox="0 0 26 10" aria-hidden="true" class="shrink-0">
          <line
            x1="1"
            y1="5"
            x2="10"
            y2="5"
            stroke="var(--color-ink-2)"
            stroke-width="3"
            stroke-linecap="round"
          />
          <line
            x1="10"
            y1="5"
            x2="21"
            y2="5"
            stroke="var(--color-ink-2)"
            stroke-width="2"
            stroke-dasharray="3 2.5"
          />
          <circle cx="21" cy="5" r="3.5" fill="white" stroke="var(--color-ink-2)" stroke-width="1.8" />
        </svg>
        Dashed: still to learn
      </li>
    </ul>
    """
  end

  @family_texts %{
    language: "text-family-language",
    framework: "text-family-framework",
    tool: "text-family-tool",
    practice: "text-family-practice",
    platform: "text-family-platform"
  }

  @doc "The five stop positions of the line's 96 px drawing, for controls laid over it."
  @spec stops() :: [number()]
  def stops, do: @xs

  @doc "A family's name in words."
  @spec family_name(atom()) :: String.t()
  def family_name(kind), do: Map.fetch!(@family_names, kind)

  @doc "The text colour class of a skill family."
  @spec family_text(atom()) :: String.t()
  def family_text(kind), do: Map.fetch!(@family_texts, kind)

  @doc "The filled badge class of a skill family."
  @spec family_fill(atom()) :: String.t()
  def family_fill(kind), do: Map.fetch!(@family_fills, kind)
end
