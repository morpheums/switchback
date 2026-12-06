defmodule SwitchbackWeb.DistanceBadge do
  @moduledoc "Extension 1: how far the goal stack is from the home stack, and what it costs in hours (UX-38)."
  use Phoenix.Component

  alias Switchback.Tiers

  @words %{close: "Close", medium: "Medium", far: "Far"}
  @segments %{close: 1, medium: 2, far: 3}

  attr :distance, :atom, required: true, values: [:close, :medium, :far]
  attr :effect, :boolean, default: true

  def badge(assigns) do
    assigns =
      assign(assigns,
        word: @words[assigns.distance],
        filled: @segments[assigns.distance],
        factor: Tiers.factor(assigns.distance)
      )

    ~H"""
    <span data-distance={@distance} class="inline-flex items-center gap-x-2 text-small text-muted">
      <span aria-hidden="true" class="flex gap-0.5">
        <span
          :for={n <- 1..3}
          class={[
            "block h-1.5 w-3.5 rounded-[2px]",
            if(n <= @filled, do: "bg-ink-2", else: "bg-line-strong")
          ]}
        />
      </span>
      <b class="font-semibold text-ink">{@word}</b>
      <span :if={@effect} data-effect>· x{@factor} hours</span>
    </span>
    """
  end
end
