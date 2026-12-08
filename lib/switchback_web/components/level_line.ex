defmodule SwitchbackWeb.LevelLine do
  @moduledoc "A level as five stops on a line in its skill family's colour, filled to the level."
  use Phoenix.Component

  import SwitchbackWeb.CoreComponents, only: [icon: 1]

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

  @doc "The dashed amber tag on a level the learner has not confirmed."
  def estimate_chip(assigns) do
    ~H"""
    <span
      data-estimate
      class="inline-flex h-5.5 shrink-0 items-center rounded-[5px] border border-dashed border-partial-edge bg-partial-tint px-2 text-caption font-semibold text-partial-ink"
    >
      Estimate
    </span>
    """
  end

  @doc "Level held and level needed on one line: solid to what you have, dashed to what is left, the target an outlined stop."
  attr :held, :integer, required: true
  attr :target, :integer, required: true
  attr :kind, :atom, required: true, values: Switchback.Skills.Skill.kinds()
  attr :width, :integer, default: 96, doc: "pixels wide; the drawing scales"
  attr :rest, :global

  def level_meter(assigns) do
    assigns = assign(assigns, xs: Enum.with_index(@xs, 1), stops: stops(assigns))

    ~H"""
    <svg
      width={@width}
      height={Float.round(@width * 18 / 96, 1)}
      viewBox="0 0 96 18"
      aria-hidden="true"
      data-part="meter"
      data-held={@held}
      data-target={@target}
      style={"--line: var(--color-family-#{@kind})"}
      class="block shrink-0 overflow-visible"
      {@rest}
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
      <line
        :if={@held > 0}
        x1="2.5"
        y1="9"
        x2={Enum.at(@xs, @held - 1) |> elem(0)}
        y2="9"
        stroke="var(--line)"
        stroke-width="4"
        stroke-linecap="round"
      />
      <line
        :if={@target > @held}
        x1={if @held > 0, do: Enum.at(@xs, @held - 1) |> elem(0), else: 2.5}
        y1="9"
        x2={Enum.at(@xs, @target - 1) |> elem(0)}
        y2="9"
        stroke="var(--line)"
        stroke-width="2.5"
        stroke-dasharray="3.5 3"
      />
      <%= for {x, n, kind} <- @stops do %>
        <circle :if={kind == :passed} cx={x} cy="9" r="1.5" fill="white" />
        <circle :if={kind == :held} cx={x} cy="9" r="4.2" fill="var(--line)" />
        <circle
          :if={kind == :between}
          cx={x}
          cy="9"
          r="2.6"
          fill="white"
          stroke="var(--line)"
          stroke-width="1.5"
        />
        <g :if={kind in [:target, :at_target]} data-stop={n}>
          <circle cx={x} cy="9" r="5.75" fill="white" stroke="var(--line)" stroke-width="2.5" />
          <circle :if={kind == :at_target} cx={x} cy="9" r="2.1" fill="var(--line)" />
        </g>
        <circle
          :if={kind == :beyond}
          cx={x}
          cy="9"
          r="2.6"
          fill="white"
          stroke="var(--color-line-graph)"
          stroke-width="1.5"
        />
      <% end %>
    </svg>
    """
  end

  defp stops(%{held: held, target: target}) do
    for {x, n} <- Enum.with_index(@xs, 1) do
      kind =
        cond do
          n < held -> :passed
          n == held and target > held -> :held
          n == held -> :at_target
          n < target -> :between
          n == target -> :target
          true -> :beyond
        end

      {x, n, kind}
    end
  end

  @doc """
  A step's station: its number in a ring of the skill family's colour, or of ink-2 for `:neutral`, a stop that is not a skill.

  Part-way is half amber, done a neutral fill with a check, and today's step the signal disc.
  An interchange, a step a known skill shortens, takes a second ring. The caller supplies the screen-reader text.
  """
  attr :number, :integer, required: true
  attr :kind, :atom, required: true, values: [:neutral | Switchback.Skills.Skill.kinds()]
  attr :partial, :boolean, default: false
  attr :done, :boolean, default: false
  attr :here, :boolean, default: false
  attr :interchange, :boolean, default: false
  attr :small, :boolean, default: false
  attr :rest, :global

  def station(assigns) do
    assigns = assign(assigns, :status, status(assigns))

    ~H"""
    <span
      aria-hidden="true"
      data-part="badge"
      data-station
      data-status={@status}
      data-here={@here && ""}
      data-interchange={@interchange && ""}
      style={"--fam: #{station_colour(@kind)}"}
      class={[
        "relative inline-grid shrink-0 place-items-center rounded-full leading-none font-bold tabular-nums",
        size(@small, @here),
        fill(@status, @here),
        border(@status, @here, @interchange)
      ]}
      {@rest}
    >
      <.icon :if={@status == "done" && !@here} name="hero-check-micro" class="size-3.5" />
      <%= if @status != "done" or @here do %>
        {@number}
      <% end %>
    </span>
    """
  end

  defp station_colour(:neutral), do: "var(--color-ink-2)"
  defp station_colour(kind), do: "var(--color-family-#{kind})"

  defp status(%{done: true}), do: "done"
  defp status(%{partial: true}), do: "partial"
  defp status(_assigns), do: "learn"

  defp border(_status, true, _interchange),
    do: "border-signal outline-[1.5px] outline-offset-2 outline-signal"

  defp border("done", false, _interchange), do: "border-target"
  defp border(_status, false, true), do: "border-shell outline-2 outline-offset-2 outline-shell"
  defp border(_status, false, false), do: "border-(--fam)"

  defp fill(_status, true), do: "bg-signal text-white"
  defp fill("done", false), do: "bg-target text-white"

  defp fill("partial", false),
    do: "bg-[linear-gradient(to_top,var(--color-partial)_50%,white_50%)] text-ink"

  defp fill(_status, false), do: "bg-white text-ink"

  defp size(true, true), do: "size-5.5 border-[2.5px] text-[11.5px]"
  defp size(true, false), do: "size-5 border-[2.5px] text-[11.5px]"
  defp size(false, true), do: "size-7 border-3 text-[12.5px]"
  defp size(false, false), do: "size-6 border-3 text-[12.5px]"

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
  attr :kinds, :list, default: nil, doc: "the families to show; all of them when nil"
  attr :here, :boolean, default: false, doc: "adds the you-are-here entry"
  attr :interchange, :boolean, default: false, doc: "adds the shortened-by-what-you-know entry"
  attr :partway, :boolean, default: false, doc: "adds the part-way entry"
  attr :saved, :boolean, default: false, doc: "adds the saved-by-what-you-know entry"
  attr :rest, :global

  def family_key(assigns) do
    shown = assigns.kinds || Switchback.Skills.Skill.kinds()

    assigns =
      assign(assigns,
        families:
          for(
            kind <- Switchback.Skills.Skill.kinds(),
            kind in shown,
            do: {kind, family_name(kind)}
          )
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
      <li :if={@partway} data-partway class="inline-flex items-center gap-1.5 whitespace-nowrap">
        <span
          aria-hidden="true"
          class="size-3.5 shrink-0 rounded-full border-2 border-partial-edge bg-[linear-gradient(to_top,var(--color-partial)_50%,white_50%)]"
        /> Part-way
      </li>
      <li :if={@here} data-here class="inline-flex items-center gap-1.5 whitespace-nowrap">
        <svg width="16" height="16" viewBox="0 0 16 16" aria-hidden="true" class="shrink-0">
          <circle cx="8" cy="8" r="7" fill="var(--color-signal)" />
        </svg>
        You are here
      </li>
      <li
        :if={@interchange}
        data-interchange
        class="inline-flex items-center gap-1.5 whitespace-nowrap"
      >
        <svg width="16" height="16" viewBox="0 0 16 16" aria-hidden="true" class="shrink-0">
          <circle cx="8" cy="8" r="6.5" fill="white" stroke="var(--color-ink)" stroke-width="1.5" />
          <circle cx="8" cy="8" r="3.5" fill="white" stroke="var(--color-ink)" stroke-width="1.5" />
        </svg>
        Shortened by what you know
      </li>
      <li :if={@saved} data-saved class="inline-flex items-center gap-1.5 whitespace-nowrap">
        <span aria-hidden="true" class="h-2.5 w-5 shrink-0 rounded-xs bg-transfer" />
        Saved by what you know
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
