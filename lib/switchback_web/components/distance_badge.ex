defmodule SwitchbackWeb.DistanceBadge do
  @moduledoc "Extension 1: how far the goal stack is from the home stack, as one outlined pill with signal bars; the hours multiplier stays as screen-reader text (UX-38)."
  use Phoenix.Component

  alias Switchback.Tiers

  @lit %{close: 1, medium: 2, far: 3}

  attr :distance, :atom, required: true, values: [:close, :medium, :far]

  attr :variant, :atom,
    default: :light,
    values: [:light, :dark, :tile],
    doc: "light for the lede, dark for the shell bar, tile for the stack chooser"

  attr :class, :any, default: nil

  def badge(assigns) do
    assigns =
      assign(assigns,
        lit: @lit[assigns.distance],
        factor: Tiers.factor(assigns.distance)
      )

    ~H"""
    <span
      data-distance={@distance}
      data-variant={@variant}
      class={[
        "inline-flex items-center gap-1.5 rounded-full border-[1.5px] py-0.5 pr-2.5 pl-2 align-middle text-caption leading-[1.2] font-bold tracking-[0.04em] whitespace-nowrap uppercase",
        if(@variant == :dark, do: "border-white/50 text-white", else: "border-ink bg-page text-ink"),
        @variant == :tile && "shrink-0",
        @class
      ]}
    >
      <span aria-hidden="true" class="flex h-2.5 items-end gap-0.5">
        <span
          :for={n <- 1..3}
          data-bar
          data-lit={n <= @lit && ""}
          class={[
            "block w-[3px] rounded-[1px]",
            n == 1 && "h-1",
            n == 2 && "h-[7px]",
            n == 3 && "h-2.5",
            if(n <= @lit,
              do: "bg-current",
              else: if(@variant == :dark, do: "bg-white/30", else: "bg-line-strong")
            )
          ]}
        />
      </span>
      {@distance |> to_string() |> String.capitalize()}
      <span data-effect class="sr-only">, x{@factor} hours</span>
    </span>
    """
  end
end
