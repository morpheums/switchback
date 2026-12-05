defmodule SwitchbackWeb.CoachLive do
  @moduledoc """
  The coach panel. Rendered sticky from `Layouts.app`, so it keeps its process
  and any running task while the person moves between pages.
  """
  use SwitchbackWeb, :live_view

  @impl true
  def mount(_params, _session, socket) do
    # A sticky LiveView must not render the layout that renders it.
    {:ok, assign(socket, :status, Switchback.Coach.status()), layout: false}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <aside
      id="coach-panel"
      aria-label="AI coach"
      class="sticky top-(--shell-h) h-[calc(100vh-var(--shell-h))] min-h-120 max-[1179px]:static max-[1179px]:h-full"
    >
      <div class="flex h-full flex-col in-data-[coach=folded]:min-[1180px]:hidden">
        <div class="flex items-center gap-2.5 border-b border-coach-line py-3.5 pr-3.5 pl-5">
          <h2 class="flex items-center gap-2 text-[15px] font-semibold">
            <.mark /> AI coach
          </h2>
          <.status status={@status} class="ml-auto" />
          <button
            type="button"
            data-coach-action="fold"
            aria-label="Fold the AI coach to the side"
            class="grid size-8 place-items-center rounded-sm text-ink-2 hover:bg-ink/6 max-[1179px]:hidden"
          >
            <.icon name="hero-chevron-double-right" class="size-4" />
          </button>
          <button
            type="button"
            data-coach-action="drawer-close"
            aria-label="Close the AI coach"
            class="hidden size-8 place-items-center rounded-sm text-ink-2 hover:bg-ink/6 max-[1179px]:grid"
          >
            <.icon name="hero-x-mark" class="size-4" />
          </button>
        </div>
        <div
          id="coach-log"
          role="log"
          aria-live="polite"
          class="flex flex-1 flex-col gap-4 overflow-y-auto px-5 py-4"
        >
          <p :if={@status == :off} id="coach-off" class="text-[13.5px] leading-normal">
            <b class="font-semibold">AI coach is off: ANTHROPIC_API_KEY is not set. Everything else works.</b>
            <span class="text-ink-2">
              Set your minutes and study days from the schedule, and move steps under the same rules.
            </span>
          </p>
          <p :if={@status != :off} class="max-w-[40ch] text-[13.5px] leading-normal">
            <span class="mb-0.5 block text-caption font-semibold text-ink-2">AI coach</span>
            Paste a CV or a job ad here and I will turn it into skills you can check.
          </p>
        </div>
        <div :if={@status == :off} class="border-t border-coach-line p-3">
          <label for="coach-input" class="sr-only">Message the AI coach</label>
          <textarea
            id="coach-input"
            disabled
            rows="2"
            placeholder="The AI coach is off. Everything else on this page works."
            class="block w-full resize-none rounded-lg border border-coach-line bg-page px-3 py-2 text-small disabled:cursor-not-allowed disabled:text-muted"
          />
        </div>
      </div>

      <div
        id="coach-rail"
        class="hidden h-full flex-col items-center gap-3 py-3 in-data-[coach=folded]:min-[1180px]:flex"
      >
        <button
          type="button"
          data-coach-action="unfold"
          aria-label={"Open the AI coach. #{status_word(@status)}."}
          class="grid size-9 place-items-center rounded-md hover:bg-ink/6"
        >
          <.mark />
        </button>
        <.status status={@status} dot_only />
        <span
          aria-hidden="true"
          class="rotate-180 py-1.5 text-caption font-semibold tracking-[0.01em] text-ink-2 [writing-mode:vertical-rl]"
        >
          AI coach
        </span>
      </div>
    </aside>
    """
  end

  defp mark(assigns) do
    ~H"""
    <span
      aria-hidden="true"
      class="grid size-6 flex-none place-items-center rounded-[7px] bg-primary text-white"
    >
      <svg width="14" height="14" viewBox="0 0 14 14" fill="none">
        <path
          d="M2 11h6a2.5 2.5 0 0 0 0-5H5a2.5 2.5 0 0 1 0-5h7"
          stroke="currentColor"
          stroke-width="1.6"
          stroke-linecap="round"
        />
      </svg>
    </span>
    """
  end

  attr :status, :atom, required: true
  attr :class, :any, default: nil
  attr :dot_only, :boolean, default: false

  defp status(assigns) do
    ~H"""
    <span
      id={if(@dot_only, do: "coach-rail-status", else: "coach-status")}
      class={[
        "inline-flex items-center gap-1.75 text-caption font-label",
        if(@status == :ready, do: "text-target-ink", else: "text-muted"),
        @class
      ]}
    >
      <span
        aria-hidden="true"
        class={[
          "size-1.75 rounded-full",
          if(@status == :ready,
            do: "bg-target shadow-[0_0_0_3px_oklch(0.47_0.11_165/0.16)]",
            else: "shadow-[inset_0_0_0_1.5px_var(--color-muted)]"
          )
        ]}
      />
      <span class={@dot_only && "sr-only"}>{status_word(@status)}</span>
    </span>
    """
  end

  defp status_word(:ready), do: "AI on"
  defp status_word(_off), do: "AI off"
end
