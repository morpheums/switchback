defmodule SwitchbackWeb.GoalBand do
  @moduledoc "The goal band and the distance meter (UX-3, UX-4). Pages under the Goal page mount the band."
  use SwitchbackWeb, :html

  alias Switchback.Learners.Goal
  alias Switchback.Learners.Scope
  alias Switchback.Tiers

  @words %{close: "Close", medium: "Medium", far: "Far"}
  @segments %{close: 1, medium: 2, far: 3}

  @doc "Distance from the learner's home stack to the goal's target stack, or nil when it is not a measured stack goal."
  @spec distance(Scope.t(), Goal.t() | nil) :: :close | :medium | :far | nil
  def distance(%Scope{learner: learner}, %Goal{target_stack: stack}) when is_binary(stack) do
    target = String.replace_prefix(stack, "Learn ", "")

    case Tiers.distance(learner.home_stack, target) do
      d when d in [:close, :medium, :far] -> d
      _ -> nil
    end
  end

  def distance(_scope, _goal), do: nil

  attr :scope, :any, required: true
  attr :goal, :any, default: nil, doc: "the learner's `%Goal{}`, or nil"

  def goal_band(assigns) do
    assigns = assign(assigns, distance: distance(assigns.scope, assigns.goal))

    ~H"""
    <section id="goal-band" aria-labelledby="goal-band-title" class="px-(--pad) py-6">
      <%= if @goal do %>
        <p :if={@scope.learner.home_stack} class="text-small text-muted">
          <strong class="font-medium text-ink">{@scope.learner.display_name || "You"}</strong>
          from <strong class="font-medium text-ink">{@scope.learner.home_stack}</strong>
          to
        </p>
        <p id="goal-band-title" class="text-display font-semibold text-ink">{@goal.title}</p>
        <div class="mt-3 flex flex-wrap items-center gap-x-5 gap-y-2 text-small text-muted">
          <.distance_meter :if={@distance} distance={@distance} />
          <.link
            id="change-goal"
            navigate={~p"/goal"}
            class="rounded-btn underline underline-offset-2 hover:text-ink focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ink"
          >
            Change goal
          </.link>
        </div>
      <% else %>
        <p id="goal-band-title" class="text-display font-semibold text-muted">No goal yet</p>
        <.button id="set-goal" navigate={~p"/goal"} variant="primary" class="mt-3">
          Set a goal
        </.button>
      <% end %>
    </section>
    """
  end

  attr :distance, :atom, required: true, values: [:close, :medium, :far]

  def distance_meter(assigns) do
    assigns =
      assign(assigns,
        word: @words[assigns.distance],
        filled: @segments[assigns.distance],
        extra: round((Tiers.factor(assigns.distance) - 1) * 100)
      )

    ~H"""
    <span
      data-distance={@distance}
      class="inline-flex flex-wrap items-center gap-x-2 text-small text-muted"
    >
      <span aria-hidden="true" class="flex gap-0.5">
        <span
          :for={n <- 1..3}
          class={["block h-1.5 w-4 rounded-hair", if(n <= @filled, do: "bg-ink-2", else: "bg-line")]}
        />
      </span>
      <span class="font-semibold text-ink">{@word}</span>
      <span :if={@extra > 0}>
        Expect about {@extra}% more time than for a stack you already know.
      </span>
    </span>
    """
  end
end
