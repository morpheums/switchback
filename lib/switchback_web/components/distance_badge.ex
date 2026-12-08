defmodule SwitchbackWeb.DistanceBadge do
  @moduledoc "Extension 1: how far the goal stack is from the home stack, as one outlined pill in its traffic-light colour with signal bars; the hours multiplier stays as screen-reader text (UX-38)."
  use Phoenix.Component

  alias Switchback.Tiers

  @lit %{close: 1, medium: 2, far: 3}

  @on_page %{
    close: "border-distance-close text-distance-close",
    medium: "border-distance-medium text-distance-medium",
    far: "border-distance-far text-distance-far"
  }

  @on_shell %{
    close: "border-distance-close-on-dark text-distance-close-on-dark",
    medium: "border-distance-medium-on-dark text-distance-medium-on-dark",
    far: "border-distance-far-on-dark text-distance-far-on-dark"
  }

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
        tone:
          if(assigns.variant == :dark,
            do: @on_shell[assigns.distance],
            else: [@on_page[assigns.distance], "bg-page"]
          ),
        factor: Tiers.factor(assigns.distance)
      )

    ~H"""
    <span
      data-distance={@distance}
      data-variant={@variant}
      class={[
        "inline-flex items-center gap-1.5 rounded-full border-[1.5px] py-0.5 pr-2.5 pl-2 align-middle text-caption leading-[1.2] font-bold tracking-[0.04em] whitespace-nowrap uppercase",
        @tone,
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
